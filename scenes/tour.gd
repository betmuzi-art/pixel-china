extends Node
## Coordinates inputs and the two mutually exclusive camera modes.
const BACKGROUND_FPS := 15
var _foreground_fps := -1
var plaza:Node3D
var camera:Camera3D
var walking:=false
var dragging:=false
var view_index:=0
var exterior_index:=-1
var orbit_limit:=PI
var pivot:Vector3
var arm:Vector3
var orbit_yaw:=0.
var orbit_pitch:=0.
var sensitivity:=1.
var motor:=preload("res://player/motor.gd").new()
var hud:=preload("res://ui/overlay.gd").new()
var journal
var last_site:=-1
var body: CharacterBody3D:
    get: return motor.body
var meter: Label:
    get: return hud.meter
var help: PanelContainer:
    get: return hud.help
var yaw: float:
    get: return motor.yaw
    set(value): motor.yaw=value
var third_person: bool:
    get: return motor.third_person
    set(value): motor.third_person=value
var bob_enabled: bool:
    get: return motor.bob_enabled
    set(value): motor.bob_enabled=value

func setup(scene:Node3D,lens:Camera3D) -> void:
    plaza=scene
    camera=lens
    var interactive:=DisplayServer.get_name()!="headless" and not "--script" in OS.get_cmdline_args()
    journal=preload("res://systems/visits.gd").new(plaza.city.config.id,"user://visits-v1.json" if interactive else "")
    motor.setup(scene,plaza.city,lens,plaza.district)
    add_child(hud)
    hud.setup(plaza.city,journal)
    hud.map_panel.traffic=plaza.streets.model
    hud.map_panel.destination_chosen.connect(_choose_destination)
    hud.map_panel.climate=func(): return plaza.night_blend
    bookmark(plaza.city.start_view)
    hud.hint(false)
    if not journal.notice.is_empty(): hud.notify(journal.notice)

func bookmark(index: int, exterior: int = -1) -> void:
    hud.guide_open=false
    motor.hide_visuals()
    plaza.weather.set_umbrella(false)
    if walking:
        walking = false
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        hud.hint(false)
    dragging = false
    view_index = index
    exterior_index = exterior
    var info:Dictionary=plaza.city.exteriors[exterior] if exterior>=0 else plaza.city.metadata[index]
    var lens:Array=info.lens if exterior>=0 else plaza.VIEWS[index]
    var site:int=info.site
    if site>=0:hud.map_panel.selected=site
    hud.map_panel.start_override=info.get("start",{})
    plaza.set_lens(lens)
    orbit_limit=info.limit
    pivot=lens[1]
    pivot += (pivot-camera.position).normalized()*float(info.orbit)
    arm = camera.position-pivot
    orbit_pitch = 0.
    orbit_yaw = 0.

func _rotate(delta: Vector2) -> void:
    var limit:=orbit_limit
    orbit_yaw = clampf(orbit_yaw-delta.x*.004,-limit,limit) if limit<PI else wrapf(orbit_yaw-delta.x*.004,-PI,PI)
    var base_angle := asin(arm.y/arm.length())
    var floor_angle := asin((1.9-pivot.y)/arm.length())
    orbit_pitch = clampf(orbit_pitch+delta.y*.0035, floor_angle-base_angle,1.28-base_angle)
    var dir := arm.rotated(Vector3.UP,orbit_yaw)
    var axis := Vector3.UP.cross(dir).normalized()
    var pos := pivot + dir.rotated(axis,-orbit_pitch)
    # Refuse an obstructed orbit sample rather than snapping above a rooftop.
    if plaza.city.inside_facade(pos): return
    camera.position=pos
    camera.look_at(pivot)

func enter_street() -> void:
    walking=true
    plaza.weather.set_umbrella(motor.carry.opened)
    hud.guide_open=false
    dragging=false
    last_site=-1
    var start:Dictionary=hud.map_panel.start_override
    motor.spawn(plaza.city.sites[hud.map_panel.selected] if start.is_empty() else start)
    plaza.landmarks.update_physics(body.position)
    hud.hint(true)
    hud.walk_hint(not third_person)

func _next_destination() -> void:
    _choose_destination((hud.map_panel.selected+1)%plaza.city.sites.size())

func _choose_destination(index:int) -> void:
    hud.map_panel.selected=index
    if not walking: bookmark(plaza.city.sites[index].first_view)
    else: hud.notify("目的地 · "+plaza.city.sites[index].name)

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        dragging = false
        if walking:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        # Only limit rendering. Preserve custom caps, including zero (unlimited).
        if _foreground_fps < 0 and Engine.get_write_movie_path().is_empty() \
                and (Engine.max_fps == 0 or Engine.max_fps > BACKGROUND_FPS):
            _foreground_fps = Engine.max_fps
            Engine.max_fps = BACKGROUND_FPS
    elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_EXIT_TREE:
        if _foreground_fps >= 0:
            Engine.max_fps = _foreground_fps
            _foreground_fps = -1
            if what == NOTIFICATION_APPLICATION_FOCUS_IN:
                hud.reset_meter()

func _input(event:InputEvent) -> void:
    # Dragging into the map should never leave the orbit control latched.
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
        dragging=false

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        var key: Key = event.keycode
        if key==KEY_0 and not plaza.city.tour_views.is_empty():
            var group:Array=plaza.city.tour_views
            var slot:=(group.find(view_index)+1)%group.size()
            bookmark(group[slot])
            hud.notify("%s    %d / %d    ·    0  下一处"%[plaza.city.metadata[view_index].name,slot+1,group.size()])
        elif key==KEY_9 and not plaza.city.exteriors.is_empty():
            var count:int=plaza.city.exteriors.size()
            var step_index:int=(exterior_index+1)%count
            var shot:Dictionary=plaza.city.exteriors[step_index]
            bookmark(plaza.city.sites[shot.site].first_view,step_index)
            hud.notify("%s    %d / %d    ·    9  下一处"%[shot.name,step_index+1,count])
        elif key >= KEY_1 and key <= KEY_9 and key-KEY_1 < plaza.city.views.size():
            bookmark(key-KEY_1)
        elif key==KEY_T:
            plaza._set_hour(not plaza.evening)
            hud.notify("傍晚 · 路灯亮起" if plaza.evening else "白天 · 中山西路")
        elif key==KEY_Q:
            plaza.quality=not plaza.quality
            plaza._fit_samples()
            hud.notify("精细模式 · 4× 抗锯齿" if plaza.quality else "均衡模式 · 自动抗锯齿")
        elif key==KEY_Y:
            plaza.cycle=not plaza.cycle
            hud.notify("时间开始流逝" if plaza.cycle else "已固定当前时刻")
        elif key==KEY_R:
            plaza.weather.wet(not plaza.weather.raining)
            hud.notify("阵雨" if plaza.weather.raining else "雨停 · 路面积水正在消退")
        elif key==KEY_B:
            bob_enabled=not bob_enabled
            hud.notify("步行晃动已开启" if bob_enabled else "步行晃动已关闭")
        elif key==KEY_V:
            if not walking:
                third_person=true
                enter_street()
            else:
                third_person=not third_person
                hud.walk_hint(not third_person)
            hud.notify("第三人称" if third_person else "第一人称")
        elif key in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_MINUS,KEY_EQUAL]:
            sensitivity=clampf(sensitivity+(.1 if key in [KEY_BRACKETRIGHT,KEY_EQUAL] else -.1),.25,2.5)
            hud.notify("鼠标灵敏度  %d%%"%roundi(sensitivity*100.))
        elif walking and key in [KEY_E,KEY_G,KEY_X]:
            if key==KEY_G:
                hud.notify(motor.carry.use_item(hud.map_panel))
            else:
                if motor.carry.item==motor.carry.Item.PHONE and hud.map_panel.expanded:
                    hud.map_panel.toggle()
                var message:String=motor.carry.cycle() if key==KEY_E else motor.carry.select(motor.carry.Item.EMPTY)
                hud.notify(message)
            plaza.weather.set_umbrella(motor.carry.opened)
        elif key==KEY_J:
            motor.steps.muted=not motor.steps.muted
            if motor.steps.muted:motor.steps.stop()
            hud.notify("脚步声已关闭" if motor.steps.muted else "脚步声已开启")
        elif key==KEY_P: hud.toggle_meter()
        elif key==KEY_M: hud.map_panel.toggle()
        elif key==KEY_N: _next_destination()
        elif key==KEY_H: hud.toggle_help(walking)
        elif key==KEY_F or key==KEY_TAB:
            if walking: bookmark(view_index,exterior_index)
            else: enter_street()
        elif key==KEY_ESCAPE:
            if hud.map_panel.expanded: hud.map_panel.toggle()
            elif walking: bookmark(view_index,exterior_index)
            else: bookmark(0)
        elif key==KEY_SPACE and walking and body.is_on_floor():
            motor.jump(_foot_wetness())
        elif key in [KEY_W,KEY_A,KEY_S,KEY_D] and not walking:
            enter_street()
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_LEFT:
            dragging=event.pressed
            if walking and dragging:
                Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
        if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            var delta := -1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.
            if walking: motor.base_fov=clampf(motor.base_fov+maxf(.1,event.factor)*delta*2.,42.,82.)
            else: camera.fov=clampf(camera.fov+maxf(.1,event.factor)*delta*2.,18.,82.)
    if event is InputEventMouseMotion:
        if walking and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
            motor.look(event.relative*sensitivity)
        elif not walking and dragging:
            _rotate(event.relative*sensitivity)

func _foot_wetness() -> float:
    if plaza.weather.wetness>0. and plaza.city.sheltered(body.position):return 0.
    return plaza.weather.wetness

func _physics_process(delta:float) -> void:
    if walking:
        plaza.landmarks.update_physics(body.position)
        motor.tick(delta,_foot_wetness())
        var index:int=plaza.city.arrival(body.position)
        if index>=0 and last_site!=index:
            var site:Dictionary=plaza.city.sites[index]
            if journal.record(site.id):
                hud.notify("已到访 · %s    %d / %d"%[site.name,journal.visited.size(),plaza.city.sites.size()])
                if not journal.notice.is_empty():hud.notify(journal.notice)
                for n in range(plaza.city.sites.size()):
                    if not journal.visited.has(plaza.city.sites[n].id):
                        hud.map_panel.selected=n
                        break
            else:hud.notify("抵达 · "+site.name)
        last_site=index
    hud.map_panel.update_location(body.position,-camera.basis.z,walking,delta)

func observer_position() -> Vector3:
    return body.position if walking else Vector3(0,-500,0)
