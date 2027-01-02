extends Node3D
## Only wet streets render a second, low-resolution view of the junction.
const RAIN_SHADER=preload("res://shaders/rain.gdshader")
var plaza
var mirror:=SubViewport.new()
var lens:=Camera3D.new()
var drops:=MultiMeshInstance3D.new()
var falling:=ShaderMaterial.new()
var raining:=false
var wetness:=0.
var intensity:=0.
var probe:=ReflectionProbe.new()
var reflected_phase:=-1
var ready_frames:=0
var road:ShaderMaterial
var roof_eye:=Vector3.INF
var mirror_suspended:=false

func setup(scene) -> void:
    plaza=scene
    road=plaza.paint("Road")
    # The probe sees layer 2 (the city beyond the glass), not the facade itself.
    probe.name="StreetPanorama"
    probe.size=Vector3(235,100,250)
    probe.position=Vector3(-10,12,39)
    probe.origin_offset=Vector3(-6,0,3)
    probe.cull_mask=2
    probe.intensity=1.03
    probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
    probe.box_projection=true
    probe.max_distance=285.
    probe.enable_shadows=false
    add_child(probe)
    mirror.name="WetStreet"
    mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
    mirror.msaa_3d=Viewport.MSAA_DISABLED
    mirror.positional_shadow_atlas_size=0
    add_child(mirror)
    mirror.world_3d=get_viewport().world_3d
    mirror.add_child(lens)
    lens.cull_mask=4
    lens.far=320.
    lens.current=true
    # Skip costly main-view effects in the reflected image.
    var env:Environment=plaza.env.duplicate(false)
    env.ssao_enabled=false
    env.glow_enabled=false
    lens.environment=env
    road.set_shader_parameter("mirror",mirror.get_texture())
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_custom_data=true
    var streak:=BoxMesh.new()
    streak.size=Vector3(.012,.27,.012)
    mm.mesh=streak
    mm.instance_count=2150
    var rng:=RandomNumberGenerator.new()
    rng.seed=139
    for i in range(mm.instance_count):
        var p:=Vector3(rng.randf_range(-22.,22.),0.,rng.randf_range(-22.,22.))
        mm.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,.134),p))
        mm.set_instance_custom_data(i,Color(rng.randf(),0.,0.,1.))
    drops.multimesh=mm
    drops.extra_cull_margin=20.
    drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    falling.shader=RAIN_SHADER
    drops.material_override=falling
    drops.visible=false
    add_child(drops)

func _update_roofs() -> void:
    # The rain cloud extends 22 m each way and is offset by 7 m in front of
    # the camera. Changes farther than its reach need no shader update.
    var eye:Vector3=plaza.cam.global_position
    if eye.distance_squared_to(roof_eye)<16.:return
    roof_eye=eye
    var rects:=PackedVector4Array()
    var axes:=PackedVector4Array()
    var area:=Rect2(Vector2(eye.x,eye.z),Vector2.ZERO).grow(44.)
    for index in plaza.city.grid.query(area):
        var site:Dictionary=plaza.city.sites[index]
        var local:Vector3=site.inverse*eye
        var axis:Vector3=site.transform.basis.x
        for room:AABB in site.rooms:
            if not room.grow(44.).has_point(local):continue
            var centre:Vector3=site.transform*room.get_center()
            rects.append(Vector4(centre.x,centre.z,room.size.x*.5,room.size.z*.5))
            axes.append(Vector4(axis.x,axis.z,centre.y+room.size.y*.5,0))
    var count:=mini(rects.size(),8)
    rects.resize(8)
    axes.resize(8)
    falling.set_shader_parameter("roof_rect",rects)
    falling.set_shader_parameter("roof_basis",axes)
    falling.set_shader_parameter("roof_count",count)

func _sync_mirror() -> void:
    var cam:Camera3D=plaza.cam
    var tr:=cam.global_transform
    tr.origin.y=-.30-tr.origin.y
    tr.basis.x.y*=-1.
    tr.basis.z.y*=-1.
    tr.basis.y.x*=-1.
    tr.basis.y.z*=-1.
    lens.transform=tr
    lens.fov=cam.fov
    var size:=get_window().size
    var height:=maxi(160,roundi(640.*size.y/maxi(1,size.x)))
    if mirror.size!=Vector2i(640,height): mirror.size=Vector2i(640,height)
    var env:Environment=lens.environment
    env.ambient_light_color=plaza.env.ambient_light_color
    env.ambient_light_energy=plaza.env.ambient_light_energy
    env.fog_light_color=plaza.env.fog_light_color
    env.fog_light_energy=plaza.env.fog_light_energy

func set_umbrella(opened:bool) -> void:
    falling.set_shader_parameter("sheltered",opened)

func wet(on:bool, immediate:=false) -> void:
    raining=on
    if on:
        mirror_suspended=plaza.landmarks.enclosed
        if not mirror_suspended:_sync_mirror()
        mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED if mirror_suspended else SubViewport.UPDATE_ALWAYS
    if immediate:
        wetness=1. if on else 0.
        intensity=wetness
    _apply()

func _apply() -> void:
    for key in ["Road","Glass","Shop","Tower","Leaf"]:
        plaza.paint(key).set_shader_parameter("rain",wetness)
    plaza.sky_material.set_shader_parameter("rain",intensity)
    falling.set_shader_parameter("amount",intensity)
    drops.visible=intensity>.005 and not mirror_suspended
    if wetness==0. and not raining:
        mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _process(dt:float) -> void:
    ready_frames+=1
    if ready_frames>15 and reflected_phase!=int(plaza.evening):
        reflected_phase=int(plaza.evening)
        # Moving a once-updated probe requests a fresh capture at a time boundary.
        probe.position.x=-10.+reflected_phase*.04
    if wetness>0. or raining:
        if mirror_suspended!=plaza.landmarks.enclosed:
            mirror_suspended=plaza.landmarks.enclosed
            mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED if mirror_suspended else SubViewport.UPDATE_ALWAYS
            drops.visible=intensity>.005 and not mirror_suspended
        if not mirror_suspended:
            _sync_mirror()
            _update_roofs()
            drops.position=plaza.cam.position-plaza.cam.basis.z*7.+Vector3.UP*2.
    var target:=1. if raining else 0.
    if wetness!=target or intensity!=target:
        intensity=move_toward(intensity,target,dt*1.05)
        wetness=move_toward(wetness,target,dt*(.45 if raining else .17))
        _apply()
