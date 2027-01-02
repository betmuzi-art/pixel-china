extends CanvasLayer
## Screen-space controls, performance meter and route overlay.
const HINTS := "1–8  机位   ·   9  万象城   ·   0  湾里庙   ·   M  地图   ·   F  步行   ·   T  昼夜   ·   R  下雨   ·   H  更多"
const FIRST_HINTS := "WASD 移动  ·  E 物品  ·  G 使用  ·  X 收起  ·  H 更多"
const WALK_HINTS := "WASD  移动    ·    Shift  跑步    ·    空格  跳跃    ·    V  视角    ·    E  物品    ·    G  使用    ·    X  收起    ·    H  更多"
const GUIDE := "WASD  移动    Shift  跑步    空格  跳跃    E  切换物品    G  使用    X  收起    J  脚步声\n0  湾里庙    9  万象城    拖动环视    滚轮变焦\nM  大地图    N  目的地    F  步行 / 观赏        V  第一 / 第三人称        B  走路晃动        [  ]  鼠标灵敏度\nT  日景 / 傍晚        Y  时间流逝        R  降雨        Q  画质        P  帧率        H  收起"
var info := Label.new()
var info_fade: Tween
var guide_open := false
var dock: CenterContainer
var help: PanelContainer
var label: Label
var fade: Tween
var meter := Label.new()
var sample_start_us := 0
var frame_count := 0

var map_panel:=preload("res://ui/walk_map.gd").new()
var typeface:Font

func setup(city,journal) -> void:
    _build_hint()
    add_child(map_panel)
    map_panel.setup(city,journal,typeface)

func _build_hint() -> void:
    var layer := self
    dock=CenterContainer.new()
    layer.add_child(dock)
    dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    dock.grow_vertical=Control.GROW_DIRECTION_BEGIN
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
    typeface=font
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

func walk_hint(first_person:bool) -> void:
    if not guide_open: label.text=FIRST_HINTS if first_person else WALK_HINTS

func hint(walking:bool,auto_hide := true) -> void:
    if fade: fade.kill()
    dock.offset_top=-195 if guide_open else -95
    help.visible = true
    help.modulate.a = 1.
    label.text = GUIDE if guide_open else (WALK_HINTS if walking else HINTS)
    if auto_hide:
        fade = create_tween()
        fade.tween_interval(7.)
        fade.tween_property(help,"modulate:a",0.,.55)
        fade.tween_callback(help.hide)

func notify(text:String) -> void:
    info.text=text
    info.show()
    info.modulate.a=1.
    if info_fade: info_fade.kill()
    info_fade=create_tween()
    info_fade.tween_interval(1.4)
    info_fade.tween_property(info,"modulate:a",0.,.24)
    info_fade.tween_callback(info.hide)

func toggle_meter() -> void:
    meter.visible=not meter.visible
    reset_meter()

func reset_meter() -> void:
    sample_start_us=0
    frame_count=0
    meter.text="… FPS"

func toggle_help(on_foot:bool) -> void:
    guide_open=not guide_open
    if guide_open: hint(on_foot,false)
    else:help.hide()
