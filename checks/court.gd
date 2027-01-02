extends SceneTree
## Real walkable court with a continuous upper bypass and two moving flights.
var errors:=0
var tour
var tr:Transform3D

func _initialize() -> void: call_deferred("_run")

func check(value:bool,message:String):
    if not value:
        errors+=1
        push_error(message)

func move(forward:bool) -> void:
    var e:=InputEventKey.new()
    e.physical_keycode=KEY_W
    e.keycode=KEY_W
    e.pressed=forward
    Input.parse_input_event(e)
    await process_frame

func stand(p:Vector3,facing:float) -> void:
    tour.body.position=tr*p
    tour.body.velocity=Vector3.ZERO
    tour.yaw=tr.basis.get_euler().y+facing
    for i in range(14):await physics_frame

func local_position() -> Vector3:
    return tr.affine_inverse()*tour.body.position

func walk_for(metres:float) -> void:
    await move(true)
    for i in range(ceili(metres/tour.motor.WALK_SPEED*Engine.physics_ticks_per_second)):
        await physics_frame
    await move(false)

func _run():
    var game=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(game)
    tour=game.get_node("Tour")
    var site:Dictionary=game.city.sites[game.city.entry_index["mixc"]]
    tr=site.transform
    var c:Dictionary=site.data.court
    tour.bookmark(site.first_view)
    tour.enter_street()
    var top:float=c.center[1]+c.size[1]*.5
    var bottom:float=top-c.run
    var y:float=-c.drop
    var down:float=c.lane_x[0]
    var up:float=c.lane_x[1]
    await stand(Vector3(2,.13,top+1.5),0)
    await walk_for(4.)
    check(local_position().z>top and local_position().y>0,"Upper balustrade missing")
    tour.bookmark(site.first_view+1)
    tour.enter_street()
    for i in range(12):await physics_frame
    check(absf(local_position().x-down)<.1 and local_position().z>top,"Entrance camera must start at B1 down lane")
    await walk_for(local_position().z-top+3.)
    var mid:=local_position()
    var steps=tour.motor.steps
    check(steps.last_surface=="metal","Metal tread foley missing")
    for i in range(25):await physics_frame
    var contacts:int=steps.count
    print("Stepping onto down belt ",mid)
    check(mid.y<-.2 and mid.y>y+.3,"Cannot step onto down belt")
    for i in range(1550):
        await physics_frame
        if local_position().z<=bottom+.08:break
    var ride:=local_position()
    print("Free ride ",ride)
    check(steps.count==contacts,"Resting on a belt must be silent")
    check(ride.z<bottom+.15 and absf(ride.y-y)<.15,"Down belt stalled")
    await walk_for(2.)
    for i in range(15):await physics_frame
    var floor_pos:=local_position()
    print("Lower landing ",floor_pos)
    check(absf(floor_pos.y-y)<.1 and floor_pos.z<bottom-1.,"B1 landing obstructed")
    check(absf(game.cam.position.y-floor_pos.y-1.68)<.06,"Incorrect lower eye height")
    await stand(Vector3(up,y+.13,bottom-2),PI)
    await walk_for(5.)
    mid=local_position()
    check(mid.y>y+.3 and mid.y<-.2,"Cannot step onto up belt")
    for i in range(1550):
        await physics_frame
        if local_position().z>=top-.14:break
    ride=local_position()
    print("Free ride up ",ride)
    check(ride.z>top-.16 and absf(ride.y)<.15,"Up belt stalled")
    await walk_for(2.)
    for i in range(12):await physics_frame
    var end:=local_position()
    print("Upper landing ",end)
    check(end.z>top+1. and absf(end.y)<.1,"Upper landing obstructed")
    check(tour.journal.visited.is_empty(),"The court should not mark the mall entrance visited")
    print("Court failures ",errors)
    quit(errors)
