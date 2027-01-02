extends Node3D

const SKY = preload("res://shaders/sky.gdshader")
const Paints=preload("res://world/materials.gd")
const KINDS=Paints.KINDS
var city:=preload("res://world/city_map.gd").new()
var materials:=Paints.new()
var VIEWS:Array:
    get: return city.views
@onready var cam: Camera3D = $Camera
var env := Environment.new()
var sky_material := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var paints:Dictionary:
    get: return materials.cache
var district := preload("res://scenes/district.gd").new()
var landmarks := preload("res://scenes/landmarks.gd").new()
var streets := preload("res://scenes/streets.gd").new()
var weather := preload("res://scenes/weather.gd").new()
var day_time := 0.0
var cycle := true
var night_blend := 0.
var hour_tick := 0.
var lit_intensity := -1.
var lit_wetness := -1.
var quality := false
const DAY_LENGTH := 360.
var evening := false
var lights: Array[OmniLight3D] = []

func _ready() -> void:
    var args := OS.get_cmdline_user_args()
    var centre:Array=city.transport.center
    paint("Road").set_shader_parameter("junction",Vector2(centre[0],centre[1]))
    paint("Road").set_shader_parameter("half_width",city.transport.road_half_width)
    for item in get_children():
        if item is Node3D:
            _paint(item)
    get_window().size_changed.connect(_fit_samples)
    # The project starts at 4x. Render once at that setting to warm the actual
    # window's MSAA buffers and pipelines before switching to balanced mode.
    if DisplayServer.get_name()=="headless" or "--stills" in args or not Engine.get_write_movie_path().is_empty():
        _fit_samples()
    else:
        RenderingServer.frame_post_draw.connect(_fit_samples, CONNECT_ONE_SHOT)
    _environment()
    _practicals()
    _view(city.start_view)
    district.name="District"
    add_child(district)
    district.setup(cam,materials)
    landmarks.name="Landmarks"
    add_child(landmarks)
    landmarks.setup(self)
    streets.name="Streets"
    add_child(streets)
    streets.setup(district,cam,materials,city.transport)
    weather.name="Weather"
    add_child(weather)
    weather.setup(self)
    _set_hour(false)
    cycle=true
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

func paint(key:String) -> ShaderMaterial:
    return materials.get_paint(key)

func _paint(node:Node) -> void:
    materials.apply(node)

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
    env.fog_depth_begin = 125.0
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

func _lamp(at: Vector3, color: Color, power: float, radius: float, indoor := false) -> OmniLight3D:
    var lamp := OmniLight3D.new()
    lamp.name = "LGT_Practical_%02d" % lights.size()
    lamp.light_color = color
    lamp.set_meta("base",power)
    lamp.set_meta("minimum", .77 if indoor else 0.)
    lamp.distance_fade_enabled=true
    lamp.distance_fade_begin=270.0
    lamp.distance_fade_length=70.0
    lamp.omni_range = radius
    lamp.omni_attenuation = 1.25
    lamp.light_specular = 0.0 if indoor or radius < 6.0 else .18
    lamp.position = at
    add_child(lamp)
    lights.append(lamp)
    _set_lamp(lamp,smoothstep(.28,.85,night_blend))
    return lamp

func _set_lamp(lamp:OmniLight3D,glow:float) -> void:
    var level:=maxf(lamp.get_meta("minimum"),glow)
    lamp.visible=level>.001 or weather.intensity>.5
    lamp.light_energy=float(lamp.get_meta("base"))*maxf(level,weather.intensity*.35)

func _practicals() -> void:
    var street:Dictionary=city.config.street
    for row in preload("res://assets/district.json").data.lamps:
        var p:=Vector3(row[0],9.4,row[1])
        if p.distance_to(Vector3(-28,0,10))>80.:continue
        _lamp(p+Vector3(0,0,2.72).rotated(Vector3.UP,deg_to_rad(row[2])),Color("ffcf88"),11.,17.)
    for l in street.lights: _lamp(city.point(l),Color(l[3]),l[4],l[5])
    var stop:Array=city.transport.bus_stop.position
    _lamp(Vector3(stop[0],2.6,stop[1]-.65),Color("ffcd86"),4.1,7.5)

func _set_hour(on: bool) -> void:
    day_time=.5 if on else 0.
    _light(1. if on else 0.)

func _light(t:float) -> void:
    night_blend=t
    lit_intensity=weather.intensity
    lit_wetness=weather.wetness
    streets.lighting(t,weather.wetness)
    evening=t>.5
    materials.set_night(t)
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
    env.fog_depth_end=442.-78.*weather.intensity
    env.glow_intensity=lerpf(.05,.135,t)
    env.tonemap_exposure=lerpf(.80,.91,t)
    env.adjustment_enabled=true
    env.adjustment_saturation=lerpf(1.065,1.13,t)
    var glow:=smoothstep(.28,.85,t)
    for lamp in lights:
        _set_lamp(lamp,glow)

func _process(dt:float) -> void:
    if cycle: day_time=fposmod(day_time+dt/DAY_LENGTH,1.)
    hour_tick+=dt
    if hour_tick<.10: return
    hour_tick=0.
    var v:=smoothstep(.09,.41,.5-absf(.5-day_time))
    if absf(v-night_blend)>.0004 or lit_intensity!=weather.intensity or lit_wetness!=weather.wetness:
        _light(v)

func _view(index: int) -> void:
    set_lens(VIEWS[index])

func set_lens(lens:Array) -> void:
    cam.position = lens[0]
    cam.look_at(lens[1])
    cam.fov = lens[2]

func _stills(args: PackedStringArray) -> void:
    print("Paint groups ",paints.keys())
    var shots:=[["day",0,false],["dusk",0,true],["gate",1,false],["front",2,false],["above",3,false],["evening",4,true],["rain",0,true],["mixc",5,false],["mixc_dusk",5,true],["mixc_gate",6,false],["mixc_gate_dusk",6,true],["both",7,false],["both_dusk",7,true],["mixc_rain",5,true]]
    for extra in city.exteriors:
        shots.append([extra.id,extra.lens,false])
    for index in city.tour_views:
        var key:String=city.metadata[index].id
        shots.append([key,index,false])
        shots.append([key+"_dusk",index,true])
    for still in shots:
        if "--tour-only" in args and (not still[1] is int or still[1] not in city.tour_views):continue
        if "--quick" in args and still[0] not in ["day","mixc","mixc_dusk","both"]:
            continue
        if still[1] is Array:set_lens(still[1])
        else:_view(still[1])
        _set_hour(still[2])
        weather.wet(still[0].ends_with("rain"),true)
        for f in range(26):
            await RenderingServer.frame_post_draw
        var image := get_viewport().get_texture().get_image()
        var path := ProjectSettings.globalize_path("res://views/" + still[0] + ".png")
        print(path,"  ",image.get_size()," saved ",image.save_png(path))
    get_tree().quit()

