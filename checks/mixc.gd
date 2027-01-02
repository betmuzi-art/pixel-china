extends SceneTree
## Verify the virtual tour, landmark-relative cameras and the recessed east wall.
var failures:=0

func _initialize() -> void:
    call_deferred("_run")

func check(ok:bool, message:String) -> void:
    if not ok:
        failures+=1
        push_error(message)

func tap(code:Key) -> void:
    for down in [true,false]:
        var event:=InputEventKey.new()
        event.keycode=code
        event.physical_keycode=code
        event.pressed=down
        Input.parse_input_event(event)
        await process_frame

func _run() -> void:
    var game=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(game)
    var tour=game.get_node("Tour")
    var city=game.city
    var site:Dictionary=city.sites[city.entry_index.mixc]
    var shots:Array=city.exteriors
    var visual:="--visual" in OS.get_cmdline_user_args()
    check(tour.journal.path.is_empty(),"Expected an isolated visit record")
    check(shots.size()>=7,"Missing MixC elevations")
    game.cycle=false
    if visual and DisplayServer.get_name()=="headless":
        push_error("Exterior images require a visible window")
        quit(1)
        return
    if visual:tour.hud.hide()
    for i in range(18):await physics_frame
    for i in range(shots.size()):
        await tap(KEY_9)
        var shot:Dictionary=shots[i]
        var eye:Vector3=shot.lens[0]
        check(tour.exterior_index==i and game.cam.position.distance_to(eye)<.01,"Wrong exterior camera")
        check(not city.inside_facade(eye),"Lens inside a wall: "+shot.id)
        check(tour.hud.map_panel.selected==shot.site,"Wrong map selection")
        check(not tour.walking and tour.journal.visited.is_empty(),"Unintended street visit")
        if visual:
            for f in range(24):await RenderingServer.frame_post_draw
            var image:=root.get_texture().get_image()
            var folder:=OS.get_environment("TMPDIR")
            check(image.save_jpg(folder.path_join(shot.id+".jpg"),.95)==OK,"Could not save preview")
    await tap(KEY_9)
    check(tour.exterior_index==0,"Exterior cycle did not wrap")
    await tap(KEY_F)
    for i in range(14):await physics_frame
    check(tour.walking and tour.body.position.distance_to(site.spawn)<.5,"Exterior spawned player out of bounds")
    await tap(KEY_ESCAPE)
    check(tour.exterior_index==0 and not tour.walking,"Lost return view")
    await tap(KEY_8)
    check(tour.exterior_index==-1 and tour.view_index==7 and city.metadata[7].site==-1,"Overview was renumbered")
    await tap(KEY_6)
    for i in range(18):await physics_frame
    var space:PhysicsDirectSpaceState3D=game.cam.get_world_3d().direct_space_state
    for u in [-35.5,-8.5,8.5,22.5,40.5,125.5]:
        var p:Dictionary=site.data.profile
        var back:float=p.back-absf(u-p.rear_corner)
        var inset:float=0.
        if u==-8.5:inset=9.5
        if u==8.5:inset=18.
        if u==22.5:inset=18.*2.5/7.
        var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(
            site.transform*Vector3(u,4,-back-4),site.transform*Vector3(u,4,-back+inset+4),1))
        var target:Vector3=site.transform*Vector3(u,4,-back+inset)
        check(not hit.is_empty() and target.distance_to(hit.position)<.06,"Incorrect rear wall at "+str(u))
    check(tour.journal.visited.is_empty(),"Camera cycle saved a visit")
    print("MixC: ",shots.size()," exterior shots and 6 wall samples. Failures ",failures)
    check(await preload("res://checks/scene_ready.gd").wait_for_loads(game),"Loading queue did not drain")
    quit(failures)
