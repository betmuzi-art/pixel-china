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

func _run():
    _pedestrians()
    _sweep(OFF_ROAD,0.)
    _sweep(OFF_ROAD,0.,true)
    _sweep(Vector3(-55,.05,26),0.)
    _sweep(Vector3(-42,.05,26),0.)
    _sweep(Vector3(-61,.05,31),26.)
    var g=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(g)
    var streets=g.streets
    streets.moving=false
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
