extends RefCounted
## First/third person movement, collision and chase camera, independent of landmarks.
const EYE_HEIGHT := 1.68
var body:=CharacterBody3D.new()
var camera:Camera3D
var avatar:MultiMesh
var city
var yaw:=0.
var pitch:=0.
var third_person := false
var bob_enabled := false
var gait := 0.
var stride := 0.
var running := 0.
var base_fov := 68.
var ground_shift := -.15
var follow_length := 4.25
var cam_sphere := SphereShape3D.new()
var avatar_heading:=0.

func setup(root:Node3D,map_data,lens:Camera3D,visual:MultiMesh) -> void:
    camera=lens
    city=map_data
    avatar=visual
    cam_sphere.radius=.19
    body.collision_mask=3
    body.name = "Observer"
    root.add_child(body)
    var capsule := CapsuleShape3D.new()
    capsule.height = 1.81
    capsule.radius = .29
    var shape := CollisionShape3D.new()
    shape.shape = capsule
    shape.position.y = .91
    body.add_child(shape)
    body.position = city.sites[0].spawn
    body.floor_snap_length = .24

func spawn(site:Dictionary) -> void:
    ground_shift=city.curb_height(site.spawn)
    base_fov=68.
    follow_length=4.25
    running=0.
    stride=0.
    body.position=site.spawn
    body.velocity=Vector3.ZERO
    camera.position=body.position+Vector3.UP*EYE_HEIGHT
    camera.look_at(site.look)
    camera.fov = 68.
    yaw = camera.rotation.y
    pitch = camera.rotation.x
    avatar_heading=yaw+PI
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func tick(delta:float) -> void:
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
    var bounds:Array=city.config.walk_bounds
    body.position.x=clampf(body.position.x,bounds[0],bounds[2])
    body.position.z=clampf(body.position.z,bounds[1],bounds[3])
    var movement:=body.position-previous
    movement.y=0.
    var distance:=movement.length()
    if distance>.001:
        avatar_heading=lerp_angle(avatar_heading,atan2(movement.x,movement.z),1.-exp(-17.*delta))
    gait+=distance*3.72
    stride=move_toward(stride,1. if distance>.003 and body.is_on_floor() else 0.,delta*9.)
    running=move_toward(running,1. if sprint and distance>.01 else 0.,delta*3.6)
    var target:float=city.curb_height(body.position)
    ground_shift=move_toward(ground_shift,lerpf(ground_shift,target,1.-exp(-18.*delta)),delta*.96)
    var feet=body.position+Vector3.UP*(ground_shift-.042)
    var eye:Vector3=feet+Vector3.UP*EYE_HEIGHT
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

func look(motion:Vector2) -> void:
    yaw-=motion.x*.0025
    pitch=clampf(pitch-motion.y*.0025,-1.45,1.45)
    if not third_person: camera.rotation=Vector3(pitch,yaw,0.)
