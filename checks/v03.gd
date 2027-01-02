extends SceneTree
const Visits=preload("res://systems/visits.gd")
var errors:=0
var game
var tour

func _initialize():
    call_deferred("_run")

func check(ok:bool, msg:String):
    if not ok:
        errors+=1
        push_error(msg)

func _key(code:Key,pressed:bool):
    var ev:=InputEventKey.new()
    ev.physical_keycode=code
    ev.keycode=code
    ev.pressed=pressed
    Input.parse_input_event(ev)
    await process_frame

func _tap(code:Key):
    await _key(code,true)
    await _key(code,false)

func _run():
    game=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(game)
    tour=game.get_node("Tour")
    var city=game.city
    var id:="user://qa-v03-%s.json"%Time.get_ticks_usec()
    tour.journal=Visits.new(city.config.id,id)
    var panel=tour.hud.map_panel
    panel.journal=tour.journal
    for i in range(24):await physics_frame
    check(city.sites.size()>=3 and city.views.size()>=15,"Missing landmarks or views")
    for i in range(city.views.size()):
        await _tap(KEY_0 if i in city.tour_views else KEY_1+i)
        check(tour.view_index==i and game.cam.position.is_equal_approx(city.views[i][0]),"Missing view %d"%i)
        check(not city.inside_facade(game.cam.position),"Camera inside a landmark at view %d"%i)
    check(tour.journal.visited.is_empty(),"Camera selection should not count as arrival")
    await _tap(KEY_6)
    await _tap(KEY_M)
    check(panel.visible and panel.selected==1,"Map did not open at the selected site")
    await _tap(KEY_N)
    check(panel.selected==city.entry_index.wanlimiao and tour.view_index==city.tour_views[0],"New destination missing")
    await _tap(KEY_N)
    check(panel.selected==0 and tour.view_index==0,"Route cycling failed")
    await _tap(KEY_N)
    await _tap(KEY_F)
    check(tour.walking and tour.body.position.distance_to(city.sites[1].spawn)<.5,"Local spawn failed")
    var route:Array=city.config.walk_link.duplicate()
    var space:PhysicsDirectSpaceState3D=game.cam.get_world_3d().direct_space_state
    for site in city.sites:
        var tr:Transform3D=site.transform
        var line:=PhysicsRayQueryParameters3D.create(site.entry+Vector3.UP,tr.origin+Vector3.UP,1)
        if site.id=="xinbai":line.to=tr*Vector3(-24,1,-11)
        if site.id=="wanlimiao":
            line.to=tr*Vector3(0,1,9)
            var passage:=PhysicsRayQueryParameters3D.create(tr*Vector3(-10,1,4.5),tr*Vector3(10,1,4.5),1)
            check(space.intersect_ray(passage).is_empty(),"Arch blocks pedestrians")
        if site.data.get("profile",{}).has("arcade"):
            check(space.intersect_ray(line).is_empty(),"Main doors are blocked")
            for s in [-1,1]:
                var pane:=PhysicsRayQueryParameters3D.create(tr*Vector3(4*s,1,4),tr*Vector3(4*s,1,-2),1)
                check(not space.intersect_ray(pane).is_empty(),"Fixed entrance glass has no collision")
        else:
            check(not space.intersect_ray(line).is_empty(),"Missing entrance collision: "+site.id)
        if site.data.has("quarter_circle"):
            var rear:Vector3=tr*Vector3(0,1,-site.data.quarter_circle.back)
            var wall:=space.intersect_ray(PhysicsRayQueryParameters3D.create(rear+Vector3.FORWARD*2,rear+Vector3.BACK*2,1))
            check(not wall.is_empty() and wall.position.distance_to(rear)<.1,"Missing extended north wall")
        for tower in site.data.get("towers",[]):
            var top:Vector3=tr*Vector3(tower.center[0],tower.height,tower.center[1])
            var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(top+Vector3.UP*2,top-Vector3.UP*2,1))
            check(not hit.is_empty() and hit.position.distance_to(top)<.1,"Roof collision at wrong height")
            check(city.inside_facade(top-Vector3.UP*3) and not city.inside_facade(top+Vector3.UP*3),"Tower orbit clearance")
    if DisplayServer.get_name()!="headless":
        tour.meter.hide()
        tour.help.hide()
        for i in range(30):await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(OS.get_environment("TMPDIR").path_join("walkmap-v03.png"))
    # Exercise the walk and the sidewalk crossings using normal character motion.
    var can_move:=true
    route.reverse()
    for row in route:
        var goal:=Vector2(row[0],row[1])
        var start:Vector3=tour.body.position
        var metres:=Vector2(start.x,start.z).distance_to(goal)
        var limit:=ceili((metres*1.15/tour.motor.WALK_SPEED+2.)*Engine.physics_ticks_per_second)
        var frames:=0
        await _key(KEY_W,true)
        while frames<limit:
            var p:Vector3=tour.body.position
            var offset:=goal-Vector2(p.x,p.z)
            if offset.length()<.32:break
            tour.yaw=atan2(-offset.x,-offset.y)
            await physics_frame
            frames+=1
        await _key(KEY_W,false)
        for i in range(10):await physics_frame
        print("Waypoint ",goal,"   actual ",tour.body.position,"   steps ",frames)
        if frames>=limit:
            can_move=false
            break
    check(can_move,"Walking route is obstructed")
    check(tour.journal.visited.size()==2,"Did not reach both entrances")
    var restored=Visits.new(city.config.id,id)
    check(restored.visited.size()==2 and not restored.record("mixc"),"Visit record did not survive reload")
    var temp:=FileAccess.open(id,FileAccess.WRITE)
    temp.store_string("{invalid")
    temp.close()
    var broken=Visits.new(city.config.id,id)
    check(not broken.notice.is_empty() and broken.path.is_empty(),"Invalid progress file was not protected")
    DirAccess.remove_absolute(id)
    var clone:Dictionary=city.sites[0].data.duplicate(true)
    clone.id="integration-test"
    clone.origin=[200,0,300]
    clone.yaw=90
    check(city.add_site(clone) and not city.add_site(clone),"Site registration and duplicate ID")
    check(city.arrival(city.sites.back().entry)==city.sites.size()-1,"Transformed arrival test")
    print("V0.3 failures ",errors)
    quit(errors)
