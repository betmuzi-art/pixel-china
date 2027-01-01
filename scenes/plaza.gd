extends Node3D

const MATERIAL = preload("res://shaders/facade.gdshader")
const SKY = preload("res://shaders/sky.gdshader")
const KINDS = ["Solid", "Ceramic", "Glass", "Shop", "Tower", "Diamond", "Letter", "Light", "Rim", "LED", "Road", "Windows", "Leaf", "Far", "SignalEW", "SignalNS", "WalkEW", "WalkNS", "Kit"]
const VIEWS = [
    [Vector3(-76,6.4,66), Vector3(-17.5,13.45,-10), 38.5],
    [Vector3(-36,2.6,28), Vector3(-25,14.1,-5), 62.0],
    [Vector3(1,3.6,39.4), Vector3(15,15.9,0), 53.0],
    [Vector3(-88,42,75), Vector3(-15,10,-12), 39.0],
    [Vector3(-49,11.8,45), Vector3(-14.5,14.7,-8), 49.0],
]
@onready var cam: Camera3D = $Camera
var env := Environment.new()
var sky_material := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var paints := {}
var district := preload("res://scenes/district.gd").new()
var streets := preload("res://scenes/streets.gd").new()
var weather := preload("res://scenes/weather.gd").new()
var day_time := 0.0
var cycle := true
var night_blend := 0.
var hour_tick := 0.
var quality := false
const DAY_LENGTH := 360.
const ROAD_SHADER = preload("res://shaders/road.gdshader")
var evening := false
var lights: Array[OmniLight3D] = []

func _ready() -> void:
    for item in get_children():
        if item is Node3D:
            _paint(item)
    get_window().size_changed.connect(_fit_samples)
    _fit_samples()
    _environment()
    _practicals()
    _view(0)
    district.name="District"
    add_child(district)
    district.setup(self)
    streets.name="Streets"
    add_child(streets)
    streets.setup(self,preload("res://data/transport.json").data)
    weather.name="Weather"
    add_child(weather)
    weather.setup(self)
    _set_hour(false)
    cycle=true
    var args := OS.get_cmdline_user_args()
    if "--stills" in args:
        cycle=false
        _stills(args)
    else:
        var tour = preload("res://scenes/tour.gd").new()
        tour.name = "Tour"
        add_child(tour)
        tour.setup(self,cam)
        streets.observer=tour.observer_position

func _fit_samples() -> void:
    # Keep full pixel resolution; reserve some bandwidth for moving cars and rain.
    var window := get_window()
    var large := window.size.x * window.size.y > 3000000
    var samples := Viewport.MSAA_2X if large and not quality else Viewport.MSAA_4X
    if window.msaa_3d != samples:
        window.msaa_3d = samples

func paint(key: String) -> ShaderMaterial:
    if not paints.has(key):
        var mat := ShaderMaterial.new()
        mat.shader = ROAD_SHADER if key=="Road" else MATERIAL
        if key!="Road": mat.set_shader_parameter("kind", maxi(0, KINDS.find(key)))
        mat.set_shader_parameter("evening",night_blend)
        paints[key] = mat
    return paints[key]

func _paint(node: Node) -> void:
    if node is MeshInstance3D:
        var key: String = node.name.get_slice("__", 1)
        var section: String = node.name.get_slice("__",0)
        node.material_override = paint(key)
        # Camera, glass probe, and wet-pavement reflection have separate masks.
        node.layers=7
        if key=="Road" or section=="ZhongshanRoad" or section=="Forecourt": node.layers=1
        elif key in ["Glass","Shop","Tower"] and section not in ["MetroA","BusStop"]: node.layers=5
        if key in ["LED","Light","Diamond","Rim","Road","Windows","Far"] or section in ["Haze","Skyline"]:
            node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for child in node.get_children():
        _paint(child)

func _environment() -> void:
    var world := WorldEnvironment.new()
    add_child(world)
    world.environment = env
    var sky := Sky.new()
    sky_material.shader = SKY
    sky.radiance_size = Sky.RADIANCE_SIZE_128
    sky.sky_material = sky_material
    env.sky = sky
    env.background_mode = Environment.BG_SKY
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.ambient_light_sky_contribution = 0.0
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_white = 5.0
    env.ssao_enabled = true
    env.ssao_radius = 1.7
    env.ssao_intensity = 2.15
    env.ssao_light_affect = 0.52
    env.ssao_detail = 0.8
    env.ssao_sharpness = .73
    env.glow_enabled = true
    env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
    env.glow_hdr_threshold = 1.26
    env.glow_hdr_scale = .42
    env.fog_enabled = true
    env.fog_mode = Environment.FOG_MODE_DEPTH
    env.fog_depth_begin = 89.0
    env.fog_depth_end = 365.0
    env.fog_depth_curve = 1.6
    env.fog_density = .84
    env.fog_sky_affect = .0
    sun.name = "LGT_Sun"
    add_child(sun)
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    sun.directional_shadow_split_1 = .37
    sun.directional_shadow_max_distance = 150.0
    sun.directional_shadow_blend_splits = true
    sun.shadow_normal_bias = 1.15
    sun.shadow_bias = .045
    sun.light_angular_distance = 0.0
    sun.position = Vector3(-64,65,44)
    sun.look_at(Vector3.ZERO)

func _lamp(at: Vector3, color: Color, power: float, radius: float) -> void:
    var lamp := OmniLight3D.new()
    lamp.name = "LGT_Practical_%02d" % lights.size()
    lamp.light_color = color
    lamp.light_energy = power
    lamp.omni_range = radius
    lamp.omni_attenuation = 1.25
    lamp.light_specular = 0.0 if radius < 6.0 else .22
    lamp.position = at
    add_child(lamp)
    lights.append(lamp)

func _practicals() -> void:
    for x in [-24,-9,6,21,36,51]:
        _lamp(Vector3(x,9.4,12.9),Color("ffcb81"),11.0,17.0)
    for z in [-39,-27,-15,-3]:
        _lamp(Vector3(-47,9.4,z),Color("ffca74"),11.0,17.0)
    for x in [-30,-11,8,27]:
        _lamp(Vector3(x,9.4,35.7),Color("ffdd9e"),12.0,17.0)
    for z in [-25,-10,5]:
        _lamp(Vector3(-71.6,9.4,z),Color("ffe197"),10.0,16.0)
    for x in [1.5,12.0,20.0,31.0]:
        _lamp(Vector3(x,3.4,2.1),Color("ffb562"),4.1,8.8)
    for z in [-30,-40,-52,-64]:
        _lamp(Vector3(-37.6,3.2,z),Color("ffb562"),3.6,9.5)
    _lamp(Vector3(-34,3.1,-3.9),Color("ffbe6d"),6.2,10.5)
    _lamp(Vector3(-29,3.1,.25),Color("ffb456"),6.1,10.5)
    _lamp(Vector3(-32.8,2.4,6.5),Color("82deff"),2.4,7.8)
    _lamp(Vector3(-30.3,13,1.7),Color("ff7352"),7.0,13.0)
    _lamp(Vector3(17,29,3.2),Color("ffb264"),.4,13.0)

    _lamp(Vector3(-54,6.7,38.7),Color("ffc882"),6.,12.)
    _lamp(Vector3(-68,6.7,38.7),Color("ffbe81"),5.8,11.)
    _lamp(Vector3(-43.9,6.7,32.1),Color("ffb878"),6.,11.)
    _lamp(Vector3(15,2.6,39.35),Color("ffcd86"),4.1,7.5)

func _set_hour(on: bool) -> void:
    day_time=.5 if on else 0.
    _light(1. if on else 0.)

func _light(t:float) -> void:
    night_blend=t
    streets.lighting(t,weather.wetness)
    evening=t>.5
    for mat in paints.values(): mat.set_shader_parameter("evening", t)
    sky_material.set_shader_parameter("evening", t)
    var dusk:=sin(t*PI)
    sun.light_color=Color("fff0d5").lerp(Color("ffbd8b"),t)
    sun.light_energy=lerpf(1.50,.135,t)*(1.-.54*weather.intensity)
    sun.position=Vector3(-64,65.-42.*t,44.-11.*t)
    sun.look_at(Vector3.ZERO)
    env.ambient_light_color=Color("b6d8fe").lerp(Color("97aaf2"),t)
    env.ambient_light_energy=lerpf(.53,.29,t)+.05*weather.intensity
    env.fog_light_color=Color("9bc7e4").lerp(Color("847997"),t)
    env.fog_light_energy=lerpf(.92,.41,t)+.08*dusk
    env.fog_depth_end=352.-64.*weather.intensity
    env.glow_intensity=lerpf(.05,.135,t)
    env.tonemap_exposure=lerpf(.80,.91,t)
    env.adjustment_enabled=true
    env.adjustment_saturation=lerpf(1.065,1.13,t)
    var glow:=smoothstep(.28,.85,t)
    for lamp in lights:
        if not lamp.has_meta("base"): lamp.set_meta("base",lamp.light_energy)
        lamp.visible=glow>.001 or weather.intensity>.5
        lamp.light_energy=float(lamp.get_meta("base"))*maxf(glow,weather.intensity*.35)

func _process(dt:float) -> void:
    if cycle: day_time=fposmod(day_time+dt/DAY_LENGTH,1.)
    hour_tick+=dt
    if hour_tick<.10: return
    hour_tick=0.
    var v:=smoothstep(.09,.41,.5-absf(.5-day_time))
    if absf(v-night_blend)>.0004 or weather.intensity>0. or sun.has_meta("wet"):
        _light(v)
        if weather.intensity>0.: sun.set_meta("wet",true)
        elif sun.has_meta("wet"): sun.remove_meta("wet")

func _view(index: int) -> void:
    cam.position = VIEWS[index][0]
    cam.look_at(VIEWS[index][1])
    cam.fov = VIEWS[index][2]

func _stills(args: PackedStringArray) -> void:
    print("Paint groups ",paints.keys())
    for still in [["day",0,false],["dusk",0,true],["gate",1,false],["front",2,false],["above",3,false],["evening",4,true],["rain",0,true]]:
        if "--quick" in args and still[0] not in ["day","dusk"]:
            continue
        _view(still[1])
        _set_hour(still[2])
        weather.wet(still[0]=="rain",true)
        for f in range(26):
            await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        var path := ProjectSettings.globalize_path("res://views/" + still[0] + ".png")
        print(path,"  ",image.get_size()," saved ",image.save_png(path))
    get_tree().quit()

