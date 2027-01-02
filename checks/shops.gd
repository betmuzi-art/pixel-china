extends SceneTree
## Check actual capsule movement, display streaming and shelter, without player saves.
var g
var tour
var errors:=0
var frame:Transform3D
var visual:=false

func _initialize():call_deferred("_run")

func check(ok:bool,msg:String):
    if not ok:
        push_error(msg)
        errors+=1

func key(down:bool):
    var e:=InputEventKey.new()
    e.keycode=KEY_W
    e.physical_keycode=KEY_W
    e.pressed=down
    Input.parse_input_event(e)
    await process_frame

func walk(x:float,z:float):
    var goal:=frame*Vector3(x,0,z)
    var distance:float=goal.distance_to(tour.body.position)
    var limit:=ceili((distance/tour.motor.WALK_SPEED+2.5)*Engine.physics_ticks_per_second)
    var delta:Vector3=goal-tour.body.position
    tour.yaw=atan2(-delta.x,-delta.z)
    await key(true)
    for j in range(limit):
        delta=goal-tour.body.position
        if Vector2(delta.x,delta.z).length()<.22:break
        tour.yaw=atan2(-delta.x,-delta.z)
        await physics_frame
    await key(false)
    for j in range(10):await physics_frame
    var at:Vector3=frame.affine_inverse()*tour.body.position
    check(at.distance_to(Vector3(x,0,z))<.41 and tour.body.is_on_floor(),
        "Obstructed on way to (%s,%s) at %s"%[x,z,at])

func shot(label:String,target:Vector3):
    if not visual:return
    var delta:Vector3=frame*target-tour.body.position-Vector3.UP*1.68
    tour.yaw=atan2(-delta.x,-delta.z)
    tour.motor.pitch=atan2(delta.y,Vector2(delta.x,delta.z).length())
    for j in range(18):await RenderingServer.frame_post_draw
    var path:=OS.get_environment("TMPDIR").path_join("shop_"+label+".jpg")
    check(root.get_texture().get_image().save_jpg(path,.96)==OK,"Screenshot failed")

func _run():
    g=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(g)
    visual="--visual" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
    if visual:root.grab_focus()
    tour=g.get_node("Tour")
    check(tour.journal.path.is_empty(),"Must not touch user progress")
    tour.hud.hide()
    g.cycle=false
    g.weather.wet(true,true)
    var mall:Dictionary=g.city.sites[g.city.entry_index.mixc]
    var far:float=g.cam.far
    frame=mall.transform
    tour.bookmark(mall.first_view)
    tour.enter_street()
    for i in range(13):await physics_frame
    check(tour._foot_wetness()==1.,"Dry outside")
    await walk(0,3.7)
    await shot("entrance",Vector3(0,2.37,-7))
    await walk(0,-3.8)
    check(tour._foot_wetness()==0. and tour.motor.steps.last_surface=="stone","Wet floor inside arcade")
    await shot("arcade",Vector3(-.77,2.23,-12))
    await walk(0,-9.76)
    check(not g.city.inside_facade(frame*Vector3(0,1.68,-6)) and
        g.city.inside_facade(frame*Vector3(0,1.68,-23)),"Hall extends past the back wall")
    check(g.landmarks.enclosed and g.cam.far<far and g.weather.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED,
        "Offscreen street is being reflected")
    var facing:float=tour.yaw
    tour.yaw=facing+PI
    for j in range(4):await physics_frame
    check(not g.landmarks.enclosed and is_equal_approx(g.cam.far,far) and
        g.weather.mirror.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"Outside view missing from inside")
    tour.yaw=facing
    await shot("books",Vector3(-7,1.99,-9.76))
    await walk(-5.86,-9.76)
    check(g.city.sheltered(tour.body.position),"Bookshop roof missing")
    await walk(-5.86,-7.35)
    await walk(-5.86,-9.76)
    g._set_hour(true)
    await walk(0,-9.76)
    await shot("coffee",Vector3(8,1.92,-9.76))
    await walk(7.28,-9.76)
    check(g.city.sheltered(tour.body.position),"Coffee shop roof missing")
    await walk(0,-9.76)
    tour.third_person=true
    await walk(0,5.)
    check(tour._foot_wetness()==1. and tour.motor.steps.last_surface=="wet","Rain did not resume outside")
    check(is_equal_approx(g.cam.far,far) and not g.landmarks.enclosed,"Street draw distance was not restored")
    var street:Dictionary=g.city.sites[g.city.entry_index.wanlimiao]
    tour.bookmark(street.first_view+1)
    tour.third_person=false
    tour.enter_street()
    frame=street.transform
    check(await preload("res://checks/scene_ready.gd").wait_for_loads(g),"Loading did not complete")
    for j in range(12):await physics_frame
    var info:Dictionary=street.data.street
    for i in range(info.open_shops):
        var x:float=info.shops[i]
        var s:=1 if i%2 else -1
        var door:=x-s*4.36
        await walk(x-5,0)
        await shot("stall%d"%i,Vector3(x,2.36,s*4.25))
        await walk(door,0)
        await walk(door,s*8.92)
        check(tour._foot_wetness()==0. and tour.motor.steps.last_surface=="stone","Indoor footsteps at stall "+str(i))
        await shot("tables%d"%i,Vector3(x,1.44,s*9.36))
        # Walk through the gap behind the serving wall, not through the chairs.
        await walk(door,s*7.92)
        await walk(x,s*7.92)
        await walk(door,s*7.92)
        await walk(door,0)
        check(tour._foot_wetness()==1.,"Stall exit not on street")
    var displays=g.landmarks.active[g.city.entry_index.wanlimiao].detail.get_node("Displays")
    var count:int=displays.batches.Paving.visible_instance_count
    check(count>0 and count<220 and displays.batches.TrayDrinks.visible_instance_count>0,"Nearby merchandise missing or uncapped")
    check(tour.journal.visited.has("mixc") and tour.journal.visited.size()==1,"Incorrect arrival from a shop")
    tour.bookmark(street.first_view+2)
    for j in range(10):await process_frame
    check(g.city.sheltered(frame*Vector3(410,1.68,0)),"Canopy rain cover missing")
    check(displays.batches.TrayPrints.visible_instance_count>0,"No merchandise near canopy")
    print("Walked into both mall units and %d stalls, dry floors, rain outside, display batches. Failures "%info.open_shops,errors)
    quit(errors)
