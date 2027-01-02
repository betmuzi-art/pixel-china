extends SceneTree
## Local smoke test for the playable tour and daylight presets.
var failures := 0
var visual := false

func _initialize() -> void:
    visual = "--visual-check" in OS.get_cmdline_user_args()
    call_deferred("_run")

func check(ok: bool, why: String) -> void:
    if not ok:
        failures += 1
        push_error(why)

func _key(code: Key, down := true) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.physical_keycode = code
    event.pressed = down
    Input.parse_input_event(event)
    await process_frame

func _screen(file: String) -> void:
    if not visual: return
    for i in range(4):
        await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(OS.get_environment("TMPDIR").path_join("plaza_"+file+".png"))

func _check_focus_limit(tour: Node) -> void:
    var saved := Engine.max_fps
    var expected := {60: 15, 0: 15, 10: 10}
    for limit in expected:
        Engine.max_fps = limit
        tour.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
        tour.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
        check(Engine.max_fps == expected[limit], "Background frame limit")
        tour.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
        check(Engine.max_fps == limit, "Foreground frame limit was not restored")
    Engine.max_fps = saved

func _run() -> void:
    var game := load("res://scenes/plaza.tscn").instantiate() as Node3D
    root.add_child(game)
    await process_frame
    var tour := game.get_node("Tour")
    if not visual: _check_focus_limit(tour)
    var camera := game.get_node("Camera") as Camera3D
    var body := game.get_node("Observer") as CharacterBody3D
    check(camera.current and game.paints.size()==game.KINDS.size(), "Missing material group or camera")
    if visual:
        await create_timer(1.35).timeout
        check(tour.meter.text.contains("ms"), "Frame meter did not sample")
    await _screen("help")
    await _key(KEY_P)
    await _key(KEY_P,false)
    check(not tour.meter.visible, "Frame meter should be hidden")
    await _key(KEY_P)
    await _key(KEY_P,false)
    check(tour.meter.visible, "Frame meter should be visible")
    for i in range(5):
        await _key(KEY_1+i)
        check(tour.view_index==i,"Camera hotkey failed")
        check(camera.position.distance_to(game.VIEWS[i][0])<.001,"Unexpected camera position")
        await _key(KEY_1+i,false)
    var before := camera.position
    tour._rotate(Vector2(42,16))
    check(camera.position.distance_to(before)>1., "No orbit")
    await _key(KEY_T)
    check(game.evening and game.lights[0].visible, "Dusk toggle failed")
    await _key(KEY_T,false)
    await _key(KEY_T)
    check(not game.evening and not game.lights[0].visible, "Day toggle failed")
    await _key(KEY_T,false)
    await _key(KEY_F)
    await _key(KEY_F,false)
    for i in range(12): await physics_frame
    check(tour.walking and body.is_on_floor(), "Spawn failed to settle")
    await _screen("walk")
    await _key(KEY_W)
    # Measure horizontal displacement at full speed, including the return to walking.
    for sprint in [false,true,false]:
        await _key(KEY_SHIFT,sprint)
        for i in range(12): await physics_frame
        before=body.position
        var ticks:=roundi(Engine.physics_ticks_per_second*.5)
        for i in range(ticks): await physics_frame
        var travel:=body.position-before
        var speed:=Vector2(travel.x,travel.z).length()*Engine.physics_ticks_per_second/ticks
        var expected:=4.5 if sprint else 1.8
        check(absf(speed-expected)<.02,"Expected %.1f m/s, measured %.3f m/s"%[expected,speed])
        var arms=tour.motor.first_view
        check(arms.visible and arms.left_arm.visible and not arms.holding,"Missing natural arm swing")
    await _key(KEY_W,false)
    await _key(KEY_SPACE)
    await _key(KEY_SPACE,false)
    for i in range(10): await physics_frame
    check(body.position.y > .35,"Jump did not lift the player")
    check(not tour.motor.first_view.holding and not tour.motor.carry.foreground.visible,"Unrequested grip during a jump")
    await _key(KEY_ESCAPE)
    await _key(KEY_ESCAPE,false)
    check(not tour.walking and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE, "Mouse release failed")
    var space:=camera.get_world_3d().direct_space_state
    var north:Transform3D=game.city.sites[game.city.entry_index["xinbai"]].transform
    for segment in [[Vector3(16,1,4),Vector3(16,1,-4)],[Vector3(-40,1,-40),Vector3(-31,1,-40)],[Vector3(-34,1,-2),Vector3(-25,1,-11)]]:
        var query:=PhysicsRayQueryParameters3D.create(north*segment[0],north*segment[1])
        check(not space.intersect_ray(query).is_empty(),"Missing entrance collision")
    print("Tour check: ",failures," failures. ",game.paints.size()," materials, ",game.lights.size()," practical lights.")
    quit(failures)
