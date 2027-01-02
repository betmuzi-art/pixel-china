extends SceneTree
## Continuous input on real physics geometry. No teleport inside any route.
var game
var tour
var city
var errors:=0
var walked:=0.
var visual:=false

func _initialize():call_deferred("_run")

func check(ok:bool,what:String):
    if not ok:
        push_error(what)
        errors+=1

func key(code:Key,down:bool):
    var e:=InputEventKey.new()
    e.keycode=code
    e.physical_keycode=code
    e.pressed=down
    Input.parse_input_event(e)
    await process_frame

func tap(code:Key):
    await key(code,true)
    await key(code,false)

func still(label:String):
    if not visual:return
    for i in range(10):await RenderingServer.frame_post_draw
    var im:=root.get_texture().get_image()
    var path:=OS.get_environment("TMPDIR").path_join("district_"+label+".jpg")
    check(im.save_jpg(path,.95)==OK,"Failed to save "+path)

func follow(points:Array,label:String):
    var start:=walked
    for row in points:
        var goal:=Vector2(row[0],row[1])
        var count:=0
        var before:Vector3=tour.body.position
        var metres:=Vector2(before.x,before.z).distance_to(goal)
        var limit:=ceili((metres*1.15/tour.motor.WALK_SPEED+2.)*Engine.physics_ticks_per_second)
        var remaining:=INF
        await key(KEY_W,true)
        while count<limit:
            var at:Vector3=tour.body.position
            var delta:=goal-Vector2(at.x,at.z)
            remaining=delta.length()
            if remaining<.26:break
            tour.yaw=atan2(-delta.x,-delta.y)
            await physics_frame
            if absf(tour.body.position.y)>.30:
                check(false,label+" lost the pavement at "+str(tour.body.position))
                await key(KEY_W,false)
                return
            count+=1
        await key(KEY_W,false)
        for j in range(9):await physics_frame
        walked+=before.distance_to(tour.body.position)
        if count>=limit:
            check(false,label+" blocked near %s going to %s, %.1f m left"%[tour.body.position,goal,remaining])
            return
    print(label,"  ",snappedf(walked-start,.1)," m, end ",tour.body.position)

func _run():
    visual="--visual" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
    game=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(game)
    tour=game.get_node("Tour")
    city=game.city
    game.cycle=false
    var market:Dictionary=city.sites[city.entry_index.wanlimiao]
    var mix:Dictionary=city.sites[city.entry_index.mixc]
    check(tour.journal.path.is_empty(),"User progress must be isolated")
    for i in range(14):await physics_frame
    for i in range(city.tour_views.size()):
        await tap(KEY_0)
        var index:int=city.tour_views[i]
        check(tour.view_index==index and not city.inside_facade(game.cam.position),"Invalid camera at "+str(index))
        await tap(KEY_V)
        for j in range(13):await physics_frame
        var p:Vector3=city.metadata[index].get("start",market).spawn
        check(tour.body.is_on_floor() and tour.body.position.distance_to(p)<.22,"Bad market start "+str(index))
        if i==0:
            await still("west")
            if visual:
                game._set_hour(true)
                await still("gate_night")
        if i==1:await still("market")
        if i==3:await still("theatre")
        if i==5:await still("east")
        if i==2:
            await tap(KEY_M)
            await still("canopy_map")
            await tap(KEY_M)
        if i==4:await still("water")
        await tap(KEY_ESCAPE)
    await tap(KEY_0)
    check(tour.view_index==market.first_view,"Tour did not wrap")
    game._set_hour(false)
    for shot in city.exteriors:
        await tap(KEY_9)
        await tap(KEY_F)
        for j in range(13):await physics_frame
        check(tour.body.is_on_floor() and tour.body.position.distance_to(shot.get("start",mix).spawn)<.22,"Bad street start "+shot.id)
        if shot.id=="mixc_east":await still("liming")
        if shot.id=="mixc_south":await still("ziqiang")
        await tap(KEY_ESCAPE)
    await tap(KEY_6)
    await tap(KEY_M)
    await still("map")
    await tap(KEY_M)
    check(tour.journal.visited.is_empty(),"Camera or spawn gave a free visit")
    if visual:
        print("Visual checks ",errors)
        quit(errors)
        return
    var file:="user://qa-walk-%s.json"%Time.get_ticks_usec()
    var records=preload("res://systems/visits.gd")
    tour.journal=records.new(city.config.id,file)
    tour.hud.map_panel.journal=tour.journal
    await tap(KEY_F)
    var routes:Dictionary=city.config.walk_routes
    var link:Array=city.config.walk_link.duplicate()
    link.reverse()
    await follow(link.slice(0,5),"MixC to north pavement")
    await follow(routes.mixc_loop,"Full MixC circuit")
    await follow(link.slice(5),"Cross to Xinbai")
    var street:Array=routes.minzu
    await follow(street.slice(1,6),"Xinbai to gateway")
    check(tour.journal.visited.size()==3 and tour.journal.visited.has("wanlimiao"),"Missing one of three arrivals")
    var guide=tour.hud.map_panel.network
    var nav:PackedVector2Array=guide.to_destination(Vector2(1051,-162),Vector2(mix.entry.x,mix.entry.z))
    check(nav.size()>=15 and nav[-1].distance_to(Vector2(mix.entry.x,mix.entry.z))<.1,"No return route")
    await follow(street.slice(6),"West gate to east end")
    var branch:Array=routes.south_gate
    await follow([[856,-162],[850,-150],[837,-148]],"Return around water curtain")
    await follow(branch.slice(1),"South gate")
    var saved=records.new(city.config.id,file)
    check(saved.visited.size()==3 and not saved.record("wanlimiao"),"Three-site reload or duplicate visit")
    DirAccess.remove_absolute(file)
    print("Continuous walk ",snappedf(walked,.1)," m | visits ",tour.journal.visited.keys()," | walkers ",game.streets.walkers.size()," | failures ",errors)
    quit(errors)
