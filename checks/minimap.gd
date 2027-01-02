extends SceneTree
## Map interaction tests use the regular input dispatch and an isolated journal.
var errors:=0
var panel
var tour
var game
func _initialize():call_deferred("_run")
func check(ok:bool,msg:String):
    if not ok:
        errors+=1
        push_error(msg)
func _tap(code:Key):
    for pressed in [true,false]:
        var e:=InputEventKey.new()
        e.keycode=code
        e.physical_keycode=code
        e.pressed=pressed
        Input.parse_input_event(e)
        await process_frame

func _click(at:Vector2):
    for pressed in [true,false]:
        var e:=InputEventMouseButton.new()
        e.position=at
        e.global_position=at
        e.button_index=MOUSE_BUTTON_LEFT
        e.pressed=pressed
        root.push_input(e,true)
        await process_frame

func _run():
    game=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(game)
    tour=game.get_node("Tour")
    tour.journal.path=""
    tour.journal.visited.clear()
    panel=tour.hud.map_panel
    for i in range(30):await physics_frame
    check(panel.visible and not panel.expanded and panel.position.y>500,"Mini map must start at bottom left")
    check(panel.day_map.get_size()==Vector2(panel.Atlas.EXTENT) and panel.dusk_map.get_size()==panel.day_map.get_size(),"Both maps should be cached")
    check(panel.arrows.size()==32,"Missing compass headings")
    var target=panel.selected
    await _tap(KEY_N)
    check(panel.visible and not panel.expanded and target!=panel.selected,"Cycling a target forced expanded mode")
    await _tap(KEY_M)
    check(panel.visible and panel.expanded,"M should expand")
    await _tap(KEY_M)
    check(panel.visible and not panel.expanded,"M should restore the mini map")
    if DisplayServer.get_name()!="headless":
        await _click(panel.position+Vector2(70,100))
        for i in range(5):await RenderingServer.frame_post_draw
        check(panel.expanded and panel.label_hits.size()==game.city.sites.size(),"Mouse expansion or labels missing")
        if panel.label_hits.has(1):
            await _click(panel.position+panel.label_hits[1].get_center())
            check(tour.view_index==5 and panel.selected==1,"Site label selection")
        if panel.expanded:await _tap(KEY_M)
    await _tap(KEY_6)
    await _tap(KEY_F)
    for i in range(12):await physics_frame
    check(panel.visible and panel.walking,"Map hidden on foot")
    var me:=Vector2(tour.body.position.x,tour.body.position.z)
    panel.origin=panel._world_center()
    check(panel._point(me).distance_to(panel.area.get_center())<1.5,"Player not centered")
    await _tap(KEY_M)
    var query:int=panel.selected
    await _tap(KEY_N)
    check(panel.expanded and panel.selected!=query and tour.walking,"Destination should not interrupt walking")
    await _tap(KEY_ESCAPE)
    check(not panel.expanded and tour.walking and panel.visible,"Escape should shrink the map first")
    await _tap(KEY_T)
    for i in range(6):await physics_frame
    check(panel.dark,"Dusk palette")
    await _tap(KEY_T)
    for i in range(6):await physics_frame
    check(not panel.dark,"Day palette")
    await _tap(KEY_ESCAPE)
    check(not tour.walking and panel.visible,"Returning to preview should keep map visible")
    check(tour.journal.visited.is_empty(),"Viewing the map must not register a visit")
    var bounds:Array=game.city.config.walk_bounds
    for expanded in [false,true]:
        panel.expanded=expanded
        for x in [bounds[0],bounds[2]]:
            for z in [bounds[1],bounds[3]]:
                panel.update_location(Vector3(x,0,z),Vector3.RIGHT,true,.2)
                panel.origin=panel._world_center()
                check(panel.area.has_point(panel._point(Vector2(x,z))),"Map loses player at boundary")
                var src:=Rect2(panel.origin+Vector2(panel.Atlas.OFFSET)-panel.area.size/(2.*panel.zoom),panel.area.size/panel.zoom)
                check(Rect2(Vector2.ZERO,panel.day_map.get_size()).encloses(src),"Map outside cached extent")
                if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
    for i in range(32): await physics_frame
    print("Minimap checks: ",errors," failures")
    quit(errors)
