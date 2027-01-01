extends Node
## Scene inspection and an on-foot route from the crossing to the entrance.

const EYE_HEIGHT := 1.68
const START := Vector3(-41.25, .13, 34.7)
const START_TARGET := Vector3(-24.8, 12, -6)
const WALK_MIN := Vector3(-86, .0, -70)
const WALK_MAX := Vector3(57, .0, 54)
const HINTS := "拖动环视    ·    滚轮变焦    ·    1–5  机位    ·    F  步行    ·    T  昼夜    ·    R  下雨    ·    H  更多"
const WALK_HINTS := "WASD  移动    ·    Shift  跑步    ·    空格  跳跃    ·    V  视角    ·    Esc  返回    ·    H  更多"
const GUIDE := "F  步行 / 观赏        V  第一 / 第三人称        B  走路晃动        [  ]  鼠标灵敏度\nT  日景 / 傍晚        Y  时间流逝        R  降雨        Q  画质        P  帧率        H  收起"
var third_person := false
var sensitivity := 1.
var bob_enabled := false
var gait := 0.
var stride := 0.
var running := 0.
var base_fov := 68.
var ground_shift := -.15
var follow_length := 4.25
var cam_sphere := SphereShape3D.new()
var info := Label.new()
var info_fade: Tween
var guide_open := false
var avatar_heading := 0.
var plaza: Node3D
var camera: Camera3D
var body := CharacterBody3D.new()
var walking := false
var dragging := false
var view_index := 0
var pivot: Vector3
var arm: Vector3
var yaw := 0.
var pitch := 0.
var help: PanelContainer
var label: Label
var fade: Tween
var meter := Label.new()
var sample_start_us := 0
var frame_count := 0

func setup(scene: Node3D, lens: Camera3D) -> void:
    plaza = scene
    camera = lens
    _collisions()
    _build_hint()
    bookmark(0)
    _hint()

func _box_collider(target: StaticBody3D, pos: Vector3, size: Vector3) -> void:
    var cube := BoxShape3D.new()
    cube.size = size
    var hit := CollisionShape3D.new()
    hit.shape = cube
    hit.position = pos
    target.add_child(hit)

func _collisions() -> void:
    var bulk := StaticBody3D.new()
    bulk.name = "StreetAndBuilding"
    plaza.add_child(bulk)
    _box_collider(bulk,Vector3(-10,-.45,-10),Vector3(200,1,180))
    _box_collider(bulk,Vector3(0,16,-45),Vector3(72,32,50))
    _box_collider(bulk,Vector3(10,16,-10),Vector3(52,32,20))
    _box_collider(bulk,Vector3(40,16,-3.6),Vector3(8.4,32,8.9))
    for i in range(20):
        var depth := sqrt(400.0-pow(i+.5,2))
        _box_collider(bulk,Vector3(-16.5-i,16,-20+depth*.5),Vector3(1,32,depth))
    # A coarse shape per obstacle. Never make a collider for painted arrows,
    # crown geometry, letters or any mesh that is shared by moving traffic.
    for entry in plaza.district.trees:
        var planted:bool=entry[3]==1
        var pt:=Vector3(entry[0],0,entry[1])
        if planted: _box_collider(bulk,pt+Vector3.UP*.33,Vector3(2.69,.66,2.69))
        _box_collider(bulk,pt+Vector3.UP*1.9,Vector3(.52,3.8,.52))
    for entry in plaza.district.lamps:
        _box_collider(bulk,Vector3(entry[0],2.,entry[1]),Vector3(.38,4,.38))
    for p in [[-44.4,9],[-74,39],[-74,9],[-44,39],[-36.3,9.1],[-44.25,-1]]:
        _box_collider(bulk,Vector3(p[0],1.65,p[1]),Vector3(.26,3.3,.26))
    for i in range(-23,24):
        var d:=i*2.
        if absf(d+46.)<4.: continue
        _box_collider(bulk,Vector3(6+d,.32,9.95),Vector3(.22,.68,.22))
        _box_collider(bulk,Vector3(-45.1,.32,-34.-d),Vector3(.22,.68,.22))
    for side in [-1.,1.]:
        _box_collider(bulk,Vector3(-59+side*50.9,.4,24),Vector3(59.85,.9,.18))
        _box_collider(bulk,Vector3(-59,.4,24+side*50.9),Vector3(.18,.9,59.85))
    for p in [[-15,5],[-6,5],[2,5],[31,5]]:
        _box_collider(bulk,Vector3(p[0]+.7,.47,p[1]),Vector3(3.82,.94,.68))
    for z in [-16.,-28.]:
        _box_collider(bulk,Vector3(-41,.47,z+.7),Vector3(.7,.94,3.82))
    _box_collider(bulk,Vector3(-32.9,1.55,4),Vector3(8.,3.1,3.6))
    _box_collider(bulk,Vector3(-21.6,.48,7.1),Vector3(7.4,.96,1.68))
    _box_collider(bulk,Vector3(-42,.48,-10.82),Vector3(1.76,.96,4.34))
    _box_collider(bulk,Vector3(15,1.5,40.7),Vector3(7.,3.,.22))
    _box_collider(bulk,Vector3(15,.24,40.1),Vector3(4.3,.48,.72))
    _box_collider(bulk,Vector3(15,2.92,40),Vector3(7.8,.23,2.16))
    _box_collider(bulk,Vector3(12,1.95,.25),Vector3(46.,3.9,.54))
    _box_collider(bulk,Vector3(-36.18,1.95,-46.),Vector3(.55,3.9,42.))
    cam_sphere.radius=.19
    body.collision_mask=3
    body.name = "Observer"
    plaza.add_child(body)
    var capsule := CapsuleShape3D.new()
    capsule.height = 1.81
    capsule.radius = .29
    var shape := CollisionShape3D.new()
    shape.shape = capsule
    shape.position.y = .91
    body.add_child(shape)
    body.position = START
    body.floor_snap_length = .24

func _build_hint() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var dock := CenterContainer.new()
    layer.add_child(dock)
    dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    dock.offset_top = -95
    dock.offset_bottom = -31
    dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
    help = PanelContainer.new()
    help.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var back := StyleBoxFlat.new()
    back.bg_color = Color(.034,.07,.117,.86)
    back.set_corner_radius_all(8)
    back.content_margin_left = 22
    back.content_margin_right = 22
    back.content_margin_top = 11
    back.content_margin_bottom = 11
    help.add_theme_stylebox_override("panel",back)
    dock.add_child(help)
    label = Label.new()
    var font := SystemFont.new()
    font.font_names = PackedStringArray(["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","Heiti SC"])
    font.font_weight = 520
    label.add_theme_font_override("font",font)
    label.add_theme_font_size_override("font_size",18)
    label.add_theme_color_override("font_color",Color("fff8e4"))
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    help.add_child(label)
    # This readout counts rendered frames, not physics ticks or the FPS limit.
    layer.add_child(meter)
    layer.add_child(info)
    info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    info.grow_horizontal=Control.GROW_DIRECTION_BOTH
    info.offset_top=26
    info.add_theme_stylebox_override("normal",back)
    info.add_theme_font_override("font",font)
    info.add_theme_font_size_override("font_size",19)
    info.add_theme_color_override("font_color",Color("fff2d1"))
    info.hide()
    label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    meter.name = "FrameMeter"
    meter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    meter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    meter.offset_top = 18
    meter.offset_right = -20
    meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var badge := back.duplicate() as StyleBoxFlat
    badge.content_margin_left = 12
    badge.content_margin_right = 12
    badge.content_margin_top = 7
    badge.content_margin_bottom = 7
    meter.add_theme_stylebox_override("normal",badge)
    meter.add_theme_font_size_override("font_size",16)
    meter.add_theme_color_override("font_color",Color("e2ffed"))
    meter.text = "… FPS"
    RenderingServer.frame_post_draw.connect(_measure_frame)

func _measure_frame() -> void:
    if not meter.visible:
        return
    var now := Time.get_ticks_usec()
    if sample_start_us == 0:
        sample_start_us = now
        return
    frame_count += 1
    var elapsed := now - sample_start_us
    if elapsed < 1000000:
        return
    var size := get_window().size
    meter.text = "%.1f FPS   ·   %.1f ms   ·   %d × %d" % [
        frame_count * 1000000.0 / elapsed, elapsed * .001 / frame_count, size.x, size.y]
    frame_count = 0
    sample_start_us = now

func _hint(auto_hide := true) -> void:
    if fade: fade.kill()
    help.visible = true
    help.modulate.a = 1.
    label.text = GUIDE if guide_open else (WALK_HINTS if walking else HINTS)
    if auto_hide:
        fade = create_tween()
        fade.tween_interval(7.)
        fade.tween_property(help,"modulate:a",0.,.55)
        fade.tween_callback(help.hide)

func _notify(text:String) -> void:
    info.text=text
    info.show()
    info.modulate.a=1.
    if info_fade: info_fade.kill()
    info_fade=create_tween()
    info_fade.tween_interval(1.4)
    info_fade.tween_property(info,"modulate:a",0.,.24)
    info_fade.tween_callback(info.hide)

func bookmark(index: int) -> void:
    guide_open=false
    plaza.streets.avatar.visible_instance_count=0
    if walking:
        walking = false
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _hint()
    dragging = false
    view_index = index
    plaza._view(index)
    var target: Vector3 = plaza.VIEWS[index][1]
    pivot = target
    if index in [0,3,4]:
        pivot += (target-camera.position).normalized()*16.
    arm = camera.position-pivot
    pitch = 0.
    yaw = 0.

func _rotate(delta: Vector2) -> void:
    var limit := .75 if view_index in [1,2] else PI
    yaw = clampf(yaw-delta.x*.004,-limit,limit) if limit<PI else wrapf(yaw-delta.x*.004,-PI,PI)
    var base_angle := asin(arm.y/arm.length())
    var floor_angle := asin((1.9-pivot.y)/arm.length())
    pitch = clampf(pitch+delta.y*.0035, floor_angle-base_angle,1.28-base_angle)
    var dir := arm.rotated(Vector3.UP,yaw)
    var axis := Vector3.UP.cross(dir).normalized()
    var pos := pivot + dir.rotated(axis,-pitch)
    # A close examination of one side should not put the camera inside the mall.
    if pos.x> -40 and pos.x<48 and pos.z> -74 and pos.z<3.5 and pos.y<41:
        pos.y = 41.
    camera.position = pos
    camera.look_at(pivot)

func enter_street() -> void:
    walking = true
    guide_open=false
    ground_shift=-.15
    base_fov=68.
    follow_length=4.25
    running=0.
    stride=0.
    dragging = false
    body.position = START
    body.velocity = Vector3.ZERO
    camera.position = START+Vector3.UP*EYE_HEIGHT
    camera.look_at(START_TARGET)
    camera.fov = 68.
    yaw = camera.rotation.y
    pitch = camera.rotation.x
    avatar_heading=yaw+PI
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _hint()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        dragging = false
        if walking:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        var key: Key = event.keycode
        if key >= KEY_1 and key <= KEY_5:
            bookmark(key-KEY_1)
        elif key==KEY_T:
            plaza._set_hour(not plaza.evening)
            _notify("傍晚 · 路灯亮起" if plaza.evening else "白天 · 新百广场")
        elif key==KEY_Q:
            plaza.quality=not plaza.quality
            plaza._fit_samples()
            _notify("精细模式 · 4× 抗锯齿" if plaza.quality else "均衡模式 · 自动抗锯齿")
        elif key==KEY_Y:
            plaza.cycle=not plaza.cycle
            _notify("时间开始流逝" if plaza.cycle else "已固定当前时刻")
        elif key==KEY_R:
            plaza.weather.wet(not plaza.weather.raining)
            _notify("阵雨" if plaza.weather.raining else "雨停 · 路面积水正在消退")
        elif key==KEY_B:
            bob_enabled=not bob_enabled
            _notify("步行晃动已开启" if bob_enabled else "步行晃动已关闭")
        elif key==KEY_V:
            if not walking:
                third_person=true
                enter_street()
            else: third_person=not third_person
            _notify("第三人称" if third_person else "第一人称")
        elif key in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_MINUS,KEY_EQUAL]:
            sensitivity=clampf(sensitivity+(.1 if key in [KEY_BRACKETRIGHT,KEY_EQUAL] else -.1),.25,2.5)
            _notify("鼠标灵敏度  %d%%"%roundi(sensitivity*100.))
        elif key==KEY_P:
            meter.visible = not meter.visible
            sample_start_us = 0
            frame_count = 0
            meter.text = "… FPS"
        elif key==KEY_H:
            guide_open=not guide_open
            if guide_open: _hint(false)
            else: help.hide()
        elif key==KEY_F or key==KEY_TAB:
            if walking: bookmark(view_index)
            else: enter_street()
        elif key==KEY_ESCAPE:
            if walking: bookmark(view_index)
            else: bookmark(0)
        elif key==KEY_SPACE and walking and body.is_on_floor():
            body.velocity.y=5.1
        elif key in [KEY_W,KEY_A,KEY_S,KEY_D] and not walking:
            enter_street()
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_LEFT:
            dragging=event.pressed
            if walking and dragging:
                Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
        if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            var delta := -1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.
            if walking: base_fov=clampf(base_fov+maxf(.1,event.factor)*delta*2.,42.,82.)
            else: camera.fov=clampf(camera.fov+maxf(.1,event.factor)*delta*2.,18.,82.)
    if event is InputEventMouseMotion:
        if walking and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
            yaw-=event.relative.x*.0025*sensitivity
            pitch=clampf(pitch-event.relative.y*.0025*sensitivity,-1.45,1.45)
            camera.rotation=Vector3(pitch,yaw,0.)
        elif not walking and dragging:
            _rotate(event.relative*sensitivity)

func _physics_process(delta: float) -> void:
    if not walking: return
    var dir := Vector3(
        float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
        0,
        float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name()!="headless":
        dir=Vector3.ZERO
    var sprint:=Input.is_key_pressed(KEY_SHIFT) and not dir.is_zero_approx()
    var speed:=7.8 if sprint else 4.45
    dir=dir.normalized().rotated(Vector3.UP,yaw)*speed
    var acceleration:=38. if body.is_on_floor() else 14.
    body.velocity.x=move_toward(body.velocity.x,dir.x,acceleration*delta)
    body.velocity.z=move_toward(body.velocity.z,dir.z,acceleration*delta)
    body.velocity.y=maxf(body.velocity.y-14.*delta,-26)
    var previous:=body.position
    body.move_and_slide()
    body.position.x=clampf(body.position.x,WALK_MIN.x,WALK_MAX.x)
    body.position.z=clampf(body.position.z,WALK_MIN.z,WALK_MAX.z)
    var movement:=body.position-previous
    movement.y=0.
    var distance:=movement.length()
    if distance>.001:
        avatar_heading=lerp_angle(avatar_heading,atan2(movement.x,movement.z),1.-exp(-17.*delta))
    gait+=distance*3.72
    stride=move_toward(stride,1. if distance>.003 and body.is_on_floor() else 0.,delta*9.)
    running=move_toward(running,1. if sprint and distance>.01 else 0.,delta*3.6)
    var pos:=body.position
    var curb:=minf(absf(pos.x+59.),absf(pos.z-24.))
    # Feather the 15 cm curb over a short distance and damp the eye independently
    # from jump motion. Capping the rate also covers very low display frame rates.
    var target:float=lerpf(-.15,0.,smoothstep(12.68,13.32,curb))
    ground_shift=move_toward(ground_shift,lerpf(ground_shift,target,1.-exp(-18.*delta)),delta*.96)
    var feet=body.position+Vector3.UP*(ground_shift-.042)
    var eye:Vector3=feet+Vector3.UP*EYE_HEIGHT
    var avatar:MultiMesh=plaza.streets.avatar
    var swing:=sin(gait)*stride
    avatar.visible_instance_count=1 if third_person else 0
    camera.fov=lerpf(camera.fov,base_fov+running*4.,1.-exp(-12.*delta))
    if third_person:
        avatar.set_instance_transform(0,Transform3D(Basis(Vector3.UP,avatar_heading),feet+Vector3.UP*absf(swing)*.032))
        avatar.set_instance_custom_data(0,Color(.78,.155,.048,.5+.46*swing))
        var focus:Vector3=eye+Vector3.UP*.13
        var back:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,clampf(pitch-.19,-1.20,.28))*Vector3.BACK
        var query:=PhysicsShapeQueryParameters3D.new()
        query.shape=cam_sphere
        query.transform=Transform3D(Basis.IDENTITY,focus)
        query.motion=back*4.25
        query.exclude=[body.get_rid()]
        query.collision_mask=3
        var safe:=body.get_world_3d().direct_space_state.cast_motion(query)
        var limit:=maxf(.2,safe[0]*4.25-.06)
        follow_length=minf(limit,move_toward(follow_length,limit,delta*6.))
        camera.position=focus+back*follow_length
        camera.look_at(focus-Vector3.UP*.43)
        if follow_length<.68: avatar.visible_instance_count=0
    else:
        camera.rotation=Vector3(pitch,yaw,0.)
        if bob_enabled:
            eye.y+=sin(gait*2.)*.025*stride
            eye+=camera.basis.x*swing*.018
        camera.position=eye

func observer_position() -> Vector3:
    return body.position if walking else Vector3(0,-500,0)
