extends SceneTree
## Repeatable regression checks. No display or saved user data required.
var failures:=0
func _initialize() -> void: call_deferred("_run")
func check(condition:bool, msg:String) -> void:
    if not condition:
        failures+=1
        push_error(msg)

func _press(key:Key,down:=true) -> void:
    var e:=InputEventKey.new()
    e.keycode=key
    e.physical_keycode=key
    e.pressed=down
    Input.parse_input_event(e)
    await process_frame

func _tap(key:Key) -> void:
    await _press(key)
    await _press(key,false)

func _settle_blocks(game:Node3D) -> void:
    # Fixed-step execution can consume 28 frames before the OS finishes a GLB.
    var deadline:=Time.get_ticks_msec()+5000
    for i in range(3):await process_frame
    while Time.get_ticks_msec()<deadline:
        await process_frame
        if game.district.jobs.is_empty() and game.district.in_flight.is_empty() \
                and game.landmarks.jobs.is_empty() and game.landmarks.loading.is_empty():return
        if DisplayServer.get_name()=="headless":OS.delay_msec(1)
    check(false,"Block loader did not settle")

func _run() -> void:
    var g=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(g)
    var streets=g.streets
    streets.moving=false
    var tour=g.get_node("Tour")
    await _settle_blocks(g)
    var proxies=g.find_children("*","CollisionShape3D",true,false)
    for proxy in proxies:
        check(not proxy.shape is ConcavePolygonShape3D,"Render mesh used by physics")
    var initial=g.district.live_count
    check(initial>0 and initial<g.district.sectors.size(),"Expected a mixture of near and far blocks")
    var saved=g.cam.transform
    g.cam.position=Vector3(800,18,800)
    for i in range(6): await physics_frame
    check(g.district.live_count==0,"Distant blocks not freed")
    g.cam.transform=saved
    await _settle_blocks(g)
    check(g.district.live_count==initial,"Detail blocks were not reloaded")
    print("Blocks loaded ",initial," -> 0 -> ",g.district.live_count,". ",proxies.size()," primitive shapes.")
    var smallest_gap:=1000.
    var bus_stop:=false
    var passing_red:=false
    var conflict:=false
    var pedestrian_conflict:=false
    var phase_flags:=0
    for frame in range(3400):
        streets.advance(.05)
        phase_flags|=1<<streets.phase_ew
        var occupied:=[false,false]
        var crossing:=[false,false]
        for w in streets.walkers:
            if w.axis>=0 and w.t>.06 and w.t<.94: crossing[w.axis]=true
        for lane in streets.lanes:
            for j in range(lane.cars.size()):
                var car=lane.cars[j]
                var lead=lane.cars[(j+1)%lane.cars.size()]
                var gap:float=fposmod(lead.q-car.q,streets.LENGTH)-car.half-lead.half
                smallest_gap=minf(smallest_gap,gap)
                if car.id=="Bus" and car.dwell>3. and car.v<.01: bus_stop=true
                if absf(car.q)<12.+car.half: occupied[lane.axis]=true
                var front:float=car.q+car.half
                if streets._phase(lane.axis)==0 and front>streets.STOP+.02 and front<streets.STOP+.7 and car.v>.2:
                    passing_red=true
        if occupied[0] and occupied[1]: conflict=true
        if (occupied[0] and crossing[1]) or (occupied[1] and crossing[0]): pedestrian_conflict=true
    print("Traffic sweep, 170 s. Minimum lane gap ",snappedf(smallest_gap,.01)," m. Bus stop ",bus_stop)
    check(smallest_gap>1.59 and phase_flags==7 and bus_stop,"Traffic spacing / light cycle / bus stop")
    check(not conflict and not pedestrian_conflict and not passing_red,"Conflicting traffic at crossing")
    await _tap(KEY_F)
    tour.yaw=0.
    tour.body.position=Vector3(-38.60,.12,11.6)
    for i in range(12): await physics_frame
    var before:Vector3=g.cam.position
    await _press(KEY_W)
    var delta_y:=0.
    for i in range(32):
        var prev:Vector3=g.cam.position
        await physics_frame
        delta_y=maxf(delta_y,absf(g.cam.position.y-prev.y))
    await _press(KEY_W,false)
    print("Curb, max vertical step ",snappedf(delta_y,.0001)," m")
    check(delta_y<.024 and g.cam.position.y-before.y>.12,"Curb discontinuity or obstructed path")
    await _tap(KEY_V)
    for i in range(8): await physics_frame
    check(tour.third_person and streets.avatar.visible_instance_count==1,"Missing player model")
    check(g.cam.position.distance_to(tour.body.position)>2.,"Chase camera did not engage")
    await _tap(KEY_BRACKETRIGHT)
    check(tour.sensitivity>1.,"Sensitivity setting")
    await _tap(KEY_B)
    check(tour.bob_enabled,"Head bob toggle")
    await _tap(KEY_V)
    for i in range(4): await physics_frame
    check(streets.avatar.visible_instance_count==0,"Avatar should be hidden in first person")
    await _tap(KEY_ESCAPE)
    await _tap(KEY_Q)
    check(g.quality and root.msaa_3d==Viewport.MSAA_4X,"Quality switch")
    await _tap(KEY_Y)
    check(not g.cycle,"Time pause")
    await _tap(KEY_R)
    g.weather._process(3.0)
    check(g.weather.wetness==1. and g.weather.drops.visible,"Rain failed to start")
    await _tap(KEY_R)
    g.weather._process(7.)
    check(not g.weather.drops.visible and g.weather.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Rain did not clear")
    await _settle_blocks(g)
    print("V0.2 checks: ",failures," failures")
    quit(failures)
