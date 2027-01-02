extends RefCounted
## First/third person movement, collision and chase camera, independent of landmarks.
const EYE_HEIGHT := 1.68
const WALK_SPEED := 1.8
const RUN_SPEED := 4.5
const SWITCH_TIME := .20
const MAX_START_PITCH := 4.0
var carry:=preload("res://player/carry.gd").new()
var steps:=preload("res://player/footsteps.gd").new()
var first_view:=preload("res://player/first_person.gd").new()
var view_mix:=0.
var landing_time:=0.
var body:=CharacterBody3D.new()
var camera:Camera3D
var avatar:MultiMesh
var city
var yaw:=0.
var pitch:=0.
var third_person := false
var bob_enabled := true
var gait := 0.
var stride := 0.
var running := 0.
var airborne := 0.
var base_fov := 68.
var ground_shift := -.15
var follow_length := 4.25
var cam_sphere := SphereShape3D.new()
var avatar_heading:=0.

func setup(root:Node3D,map_data,lens:Camera3D,district) -> void:
    camera=lens
    city=map_data
    avatar=district.batches.Player
    first_view.setup(lens,district)
    carry.setup(root,lens,district,first_view)
    cam_sphere.radius=.19
    body.collision_mask=1|2|4 # street, vehicles and nearby people; chase camera excludes people
    body.name = "Observer"
    root.add_child(body)
    steps.setup(body)
    var capsule := CapsuleShape3D.new()
    capsule.height = 1.81
    capsule.radius = .29
    var shape := CollisionShape3D.new()
    shape.shape = capsule
    shape.position.y = .91
    body.add_child(shape)
    body.position = city.sites[0].spawn
    body.floor_snap_length = .24

func hide_visuals() -> void:
    avatar.visible_instance_count=0
    first_view.hide_body()
    carry.hide()
    steps.stop()

func spawn(site:Dictionary) -> void:
    ground_shift=city.curb_height(site.spawn)
    base_fov=68.
    follow_length=4.25
    running=0.
    stride=0.
    gait=0.
    airborne=0.
    landing_time=0.
    view_mix=1. if third_person else 0.
    body.position=site.spawn
    body.velocity=Vector3.ZERO
    camera.position=body.position+Vector3.UP*EYE_HEIGHT
    camera.look_at(site.look)
    camera.fov = 68.
    yaw = camera.rotation.y
    pitch = camera.rotation.x if third_person else minf(camera.rotation.x,deg_to_rad(MAX_START_PITCH))
    camera.rotation.x=pitch
    avatar_heading=yaw+PI
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func jump(wetness:float) -> void:
    if not body.is_on_floor():return
    var floor_kind:=steps.surface(body.get_platform_velocity(),city.curb_height(body.position),wetness)
    steps.contact("jump",floor_kind,running)
    body.velocity.y=5.1

func tick(delta:float,wetness:=0.) -> void:
    var dir := Vector3(
        float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
        0,
        float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name()!="headless":
        dir=Vector3.ZERO
    var sprint:=Input.is_key_pressed(KEY_SHIFT) and not dir.is_zero_approx()
    var speed:=RUN_SPEED if sprint else WALK_SPEED
    dir=dir.normalized().rotated(Vector3.UP,yaw)*speed
    # Bound acceleration as a vector so diagonal starts and turns feel alike.
    var horizontal:=Vector2(body.velocity.x,body.velocity.z)
    var desired:=Vector2(dir.x,dir.z)
    var grounded:=body.is_on_floor()
    var acceleration:=14. if sprint else 12.
    if not grounded:
        acceleration=5.
    elif desired.is_zero_approx():
        acceleration=19.
    elif horizontal.dot(desired)<0.:
        acceleration=23.
    elif horizontal.length_squared()>desired.length_squared():
        acceleration=17.
    horizontal=horizontal.move_toward(desired,acceleration*delta)
    body.velocity.x=horizontal.x
    body.velocity.z=horizontal.y
    body.velocity.y=maxf(body.velocity.y-14.*delta,-26)
    var impact_speed:=-body.velocity.y
    var previous:=body.position
    body.move_and_slide()
    landing_time=maxf(0.,landing_time-delta)
    var landed:=body.is_on_floor() and not grounded and impact_speed>2.5
    if landed:landing_time=.24
    body.position=city.constrain_walk(body.position)
    var movement:=body.position-previous
    movement.y=0.
    # Belt motion carries a resting rider without advancing their gait.
    var platform:=body.get_platform_velocity()
    movement-=Vector3(platform.x,0.,platform.z)*delta
    var distance:=movement.length() if not horizontal.is_zero_approx() else 0.
    var speed_now:=distance/delta
    if speed_now>.08:
        avatar_heading=lerp_angle(avatar_heading,atan2(movement.x,movement.z),1.-exp(-14.*delta))
    var previous_phase:=gait
    if body.is_on_floor():
        gait=fposmod(gait+distance*PI/lerpf(.80,1.43,running),TAU)
    airborne=move_toward(airborne,0. if body.is_on_floor() else 1.,delta*9.)
    stride=move_toward(stride,smoothstep(.04,1.35,speed_now) if body.is_on_floor() else 0.,delta*9.)
    running=move_toward(running,smoothstep(WALK_SPEED,RUN_SPEED,speed_now),delta*4.5)
    var target:float=city.curb_height(body.position)
    steps.update(delta,previous_phase,gait,running,body.is_on_floor(),landed,
        steps.surface(platform,target,wetness))
    ground_shift=move_toward(ground_shift,lerpf(ground_shift,target,1.-exp(-18.*delta)),delta*.96)
    var feet=body.position+Vector3.UP*(ground_shift-.042)
    var eye:Vector3=feet+Vector3.UP*EYE_HEIGHT
    var pose:=Color(gait,stride,running,airborne)
    var landing:=sin(PI*landing_time/.24)
    var first_basis:=Basis.from_euler(Vector3(pitch,yaw,0.))
    var first_eye:=eye
    if bob_enabled:
        first_eye.y+=sin(gait*2.)*lerpf(.009,.016,running)*stride-.028*landing
        first_eye+=first_basis.x*sin(gait)*stride*lerpf(.006,.011,running)
    camera.fov=lerpf(camera.fov,base_fov+running*4.,1.-exp(-12.*delta))
    view_mix=move_toward(view_mix,1. if third_person else 0.,delta/SWITCH_TIME)
    var blend:=smoothstep(0.,1.,view_mix)
    first_view.show_body(feet,yaw,pitch,pose,blend)
    var actor:=Transform3D(Basis(Vector3.UP,avatar_heading),feet)
    avatar.visible_instance_count=0
    if blend<=0.:
        camera.transform=Transform3D(first_basis,first_eye)
        carry.update(delta,pose,landing,blend,actor,false)
        return
    # Constrain the entire transition to a clear segment behind the player.
    var focus:=eye+Vector3.UP*.13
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
    var behind:=focus+back*follow_length
    var chase:=Basis.looking_at(focus-Vector3.UP*.43-behind)
    camera.transform=Transform3D(first_basis.slerp(chase,blend),first_eye.lerp(behind,blend))
    if follow_length*blend>=.68:
        avatar.set_instance_transform(0,actor)
        avatar.set_instance_custom_data(0,pose)
        avatar.visible_instance_count=1
    carry.update(delta,pose,landing,blend,actor,avatar.visible_instance_count==1)

func look(motion:Vector2) -> void:
    yaw-=motion.x*.0025
    pitch=clampf(pitch-motion.y*.0025,-1.45,1.45)
    if view_mix<=0.: camera.rotation=Vector3(pitch,yaw,0.)
