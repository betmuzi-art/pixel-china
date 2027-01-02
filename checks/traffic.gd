extends SceneTree
## Fixed-step regression, including obstruction, clearance and recovery.
const Traffic=preload("res://systems/traffic_model.gd")
const DATA=preload("res://data/transport.json")
const OFF_ROAD=Vector3(0,-500,0)
var errors:=0
func _initialize(): call_deferred("_run")
func check(ok:bool, message:String):
    if not ok:
        errors+=1
        push_error(message)

func _sweep(block:Vector3,delay:float,remote:=false) -> void:
    var sim=Traffic.new(DATA.data)
    if remote: sim.focus(Vector3(2000,0,2000))
    var min_space:=100.
    var conflicts:=0
    var used_hold:=false
    var passes:=[0,0]
    var held_at_end:=false
    for frame in range(60*110):
        var seconds:=frame/60.
        var blocked:=seconds>=delay and seconds<delay+36.
        sim.advance(1./60.,block if blocked else OFF_ROAD,remote)
        used_hold=used_hold or sim.waiting_for_clearance
        if seconds>delay+48. and sim.waiting_for_clearance:held_at_end=true
        var inside:=[false,false]
        for lane in sim.lanes:
            for j in range(lane.cars.size()):
                var car=lane.cars[j]
                var lead=lane.cars[(j+1)%lane.cars.size()]
                var gap:float=fposmod(lead.q-car.q,sim.length)-lead.half-car.half
                min_space=minf(min_space,gap)
                if absf(car.q)<sim.road_half_width+car.half:inside[lane.axis]=true
                if seconds>delay+36. and absf(car.q)<2. and car.v>1.:passes[lane.axis]+=1
        if inside[0] and inside[1]:conflicts+=1
    print("Remote " if remote else "Local ", "block ",block," at ",delay," s, conflicts=",conflicts,", min gap=",snappedf(min_space,.01),
        ", clearance held=",used_hold,", moving samples after release=",passes)
    check(conflicts==0 and min_space>=1.6,"Intersection conflict or tailgating")
    check(passes[0]>0 and passes[1]>0 and not held_at_end,"Lane starved after release")

func _customers() -> void:
    var cfg:Dictionary=DATA.data.duplicate(true)
    cfg.customers=[{"start":Vector3(0,0,3),"counter":Vector3(0,0,-3),"style":"Shopper","pause":5.,"offset":0.}]
    var sim=Traffic.new(cfg)
    var guest:Dictionary=sim.walkers.filter(func(p):return p.axis==-3)[0]
    var duration:float=guest.distance/guest.pace
    sim.elapsed=duration+2.
    sim._browse(guest)
    check(not guest.moving and guest.b==cfg.customers[0].counter and guest.t==1.,"Not facing the counter")
    sim.elapsed=1.5*duration+5.
    sim._browse(guest)
    check(guest.moving and absf(guest.t-.5)<.001 and guest.b==cfg.customers[0].start,"No return trip")
    sim.focus(Vector3(800,0,800))
    sim.elapsed=3.*duration+6.6+1.
    sim.focus(Vector3.ZERO)
    check(not guest.moving and guest.b==cfg.customers[0].counter and guest.t==1.,"Lost remote customer phase")

func _pedestrians() -> void:
    var sim=Traffic.new(DATA.data)
    var walker:Dictionary=sim.walkers.filter(func(w):return w.axis==-1)[0]
    var start:Vector3=walker.a.lerp(walker.b,walker.t)
    var dir:Vector3=(walker.b-walker.a).normalized()
    # Pass an oncoming player and return to the same route without changing pace.
    var closest:=INF
    for i in range(86):
        var player:=start+dir*(3.4-4.5*i/60.)
        sim.advance(1./60.,player)
        var at:Vector3=walker.a.lerp(walker.b,walker.t)+walker.sidestep
        closest=minf(closest,at.distance_to(player))
        check(absf((at-start).dot(dir)-walker.pace*(i+1)/60.)<.002,"Sidestep changed progress")
    check(closest>.80 and walker.sidestep==Vector3.ZERO,"Pedestrian pass or return failed")
    print("Pedestrian clearance ",snappedf(closest,.01)," m")
    # Two waiting crossers must leave room at the curb without moving along
    # the crossing before green. A bus queue should still form a real barrier.
    for axis in [0,1]:
        var waiting:Dictionary=sim.crossers.filter(func(w):return w.axis==axis)[0]
        waiting.moving=false
        waiting.t=0.
        var across:Vector3=(waiting.b-waiting.a).normalized()
        for i in range(32):sim._pass_player(waiting,waiting.a-across*.7,1./60.)
        check(waiting.sidestep.length()>.70 and absf(waiting.sidestep.dot(across))<.001,"Curb yielding")
    var queued:Dictionary=sim.walkers.back()
    sim._pass_player(queued,queued.a,1.)
    check(queued.sidestep==Vector3.ZERO,"Bus queue drifted")

func _brake_lights() -> void:
    var sim=Traffic.new(DATA.data)
    var bus:Dictionary
    for lane in sim.lanes:
        if lane.axis!=sim.station.axis or lane.dir!=sim.station.direction:continue
        for car in lane.cars:
            if car.id=="Bus" and car.q<sim.stop_q:bus=car
    var transitions:=0
    var missed:=0
    var parked:=false
    for frame in range(60*14):
        var old:bool=bus.brake
        var speed:float=bus.v
        sim.advance(1./60.)
        if bus.brake!=old:transitions+=1
        if bus.v<speed-.001 and not bus.brake:missed+=1
        if bus.dwell>1. and bus.v==0. and bus.brake:parked=true
    check(parked and missed==0 and transitions==2 and not bus.brake,"Bus brake lamps flickered or failed to release")

func _vehicle_models(streets) -> void:
    # The dummy renderer counts submissions but does not store MultiMesh data.
    var readback:=DisplayServer.get_name()!="headless"
    var saved:Vector3=streets.camera.position
    var lane:Dictionary=streets.lanes[0].duplicate(false)
    var samples:={}
    for source in streets.lanes:
        for car in source.cars: samples[car.id]=car
    for kind in streets.vehicles:
        var car:Dictionary=samples[kind].duplicate()
        var spec:Dictionary=streets.vehicles[kind]
        var radius:float=spec.wheel_radius
        check(is_equal_approx(car.half*2,spec.length),kind+" simulation length")
        lane.cars=[car]
        car.q=0.
        car.brake=true
        var parked:=Transform3D.IDENTITY
        for step in range(4):
            if step==2:
                car.q=radius*PI*.5
                car.brake=false
            var pos:Vector3=streets.model.location(lane,car.q)
            streets.camera.position=pos+Vector3.UP*(streets.VEHICLE_DETAIL_RANGE+1. if step==3 else 5.)
            for key in streets.counters:streets.counters[key]=0
            streets.engine_count=0
            streets._render_lane(lane,OFF_ROAD,{})
            var counts:Dictionary=streets.counters
            check(counts[kind]+counts[kind+"Far"]==1,kind+" lost or doubled")
            check(counts[kind]==int(step!=3) and counts[kind+"Glass"]==counts[kind]
                and counts.Wheel==4*counts[kind],kind+" glass/wheel LOD")
            if step==3 or not readback:continue
            var wheels:MultiMesh=streets.district.batches.Wheel
            var wheel:=wheels.get_instance_transform(0)
            var paint:Color=streets.district.batches[kind].get_instance_custom_data(0)
            check(roundi(paint.a)==car.uid*2+int(car.brake),kind+" brake and plate code")
            check(is_equal_approx(wheel.origin.y-radius,streets.ROAD_Y),kind+" wheel contact")
            if step==0:parked=wheel
            if step==1:check(wheel.is_equal_approx(parked),kind+" parked wheel moved")
            if step==2:
                check(wheel.basis.y.is_equal_approx(parked.basis.z),kind+" incorrect wheel travel")
    streets.camera.position=saved
    streets.advance(0.)
    print("Vehicle detail batches checked. Wheel and light readback: ",readback)

func _run():
    _pedestrians()
    _customers()
    _brake_lights()
    _sweep(OFF_ROAD,0.)
    _sweep(OFF_ROAD,0.,true)
    _sweep(Vector3(-55,.05,26),0.)
    _sweep(Vector3(-42,.05,26),0.)
    _sweep(Vector3(-61,.05,31),26.)
    var g=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(g)
    var streets=g.streets
    streets.moving=false
    _vehicle_models(streets)
    var crowd:={}
    for i in range(26):
        crowd[i]=[{"id":"Sedan","half":2.33},Transform3D(Basis.IDENTITY,Vector3(i,0,50))]
    streets._sync_collisions(crowd)
    check(streets.vehicle_near==26 and streets.collider_pool.size()>=26,"Pool failed to expand")
    var stable=streets.active_proxies[18]
    for i in range(13): crowd.erase(i)
    streets._sync_collisions(crowd)
    check(streets.active_proxies[18]==stable,"Unrelated car stole an active proxy")
    streets._sync_collisions({})
    check(streets.free_proxies.size()==streets.collider_pool.size(),"Pool leak")
    for p in streets.collider_pool: check(p.collision_layer==0,"Stale proxy")
    print("26-car collision assignment and reuse. Failures ",errors)
    for i in range(18): await physics_frame
    check(await preload("res://checks/scene_ready.gd").wait_for_loads(g),"Loading queue did not drain")
    quit(errors)
