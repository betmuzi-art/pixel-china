extends MeshInstance3D
## Two views of the existing Player mesh. The right wrist also anchors props.
const RIGHT_WRIST := Vector3(-.315,.79,0.)
const SHOULDER_HEIGHT := 1.22
const SHOULDER_OFFSET := .315
var holding:=false
var idle:=0.
var lower:MultiMesh
var left_arm:=MeshInstance3D.new()

func setup(camera:Camera3D,district) -> void:
    lower=district.batch("FirstBody",1,"Hero")
    var body:MultiMeshInstance3D=district.get_node("FirstBody")
    body.layers=1
    body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    lower.visible_instance_count=0
    _setup_arm(self,camera,district.meshes.Player,-1.)
    _setup_arm(left_arm,camera,district.meshes.Player,1.)

func _setup_arm(arm:MeshInstance3D,camera:Camera3D,hero:Mesh,model_side:float) -> void:
    arm.name="RightArm" if model_side<0. else "LeftArm"
    arm.mesh=hero
    var paint:=ShaderMaterial.new()
    paint.shader=preload("res://shaders/hands.gdshader")
    paint.set_shader_parameter("model_side",model_side)
    arm.material_override=paint
    arm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    arm.extra_cull_margin=1.
    arm.layers=1
    arm.hide()
    camera.add_child(arm)

func hide_body() -> void:
    hide()
    left_arm.hide()
    lower.visible_instance_count=0

func show_body(feet:Vector3,yaw:float,pitch:float,pose:Color,blend:float) -> void:
    if blend>=.16:
        hide_body()
        return
    lower.visible_instance_count=1 if pitch<-.42 and blend<.01 else 0
    if lower.visible_instance_count==1:
        var facing:=Basis(Vector3.UP,yaw+PI)
        lower.set_instance_transform(0,Transform3D(facing,feet-facing.z*.39))
        lower.set_instance_custom_data(0,pose)
    var wave:=Vector2.from_angle(pose.r-.14)*pose.g
    _swing(left_arm,-1.,wave,pitch,pose,blend)
    if not holding:_swing(self,1.,wave,pitch,pose,blend)

func _swing(arm:MeshInstance3D,side:float,wave:Vector2,pitch:float,pose:Color,blend:float) -> void:
    # Hips and shoulders remain upright when the eye looks down. At the
    # front of a stride, bend the elbow to bring the hand into peripheral view.
    arm.visible=pose.g>.001 or pitch<-.42
    if not arm.visible:return
    var reach:=wave.x*side
    var down:=smoothstep(.08,1.28,-pitch)
    var run:=pose.b*pose.g
    var lift:=(1.-down)*pose.g
    var swing:=lift*(.68+.32*reach)
    var upper:=.08+.36*reach+.10*pose.a+swing*(.26+.083*run)
    var bend:=.36+.06*pose.g+.12*run+swing*(.70+.108*run)+.06*side*wave.y
    var raised:=Vector3(side*.343,-.273,-.127)
    var shoulder:=Vector3(side*.334,-.46,.365).lerp(raised,lift)
    shoulder.y-=.38*smoothstep(0.,.16,blend)
    var pivot:=Vector3(-side*SHOULDER_OFFSET,SHOULDER_HEIGHT,0.)
    # Ease into body perspective so glancing down a little while running
    # does not pull a hand across the centre of the view.
    var follow:=.52*lift*(1.-smoothstep(.38,.98,-pitch))
    var look:=Basis(Vector3.RIGHT,-pitch*(1.-follow))
    var swing_basis:=look*Basis(Vector3.UP,PI+side*.14*swing)*Basis(Vector3.RIGHT,-upper)
    arm.transform=Transform3D(swing_basis,look*shoulder-swing_basis*pivot)
    var paint:ShaderMaterial=arm.material_override
    paint.set_shader_parameter("elbow",bend)
    paint.set_shader_parameter("body_lens",down)

func update_pose(delta:float,pose:Color,landing:float,blend:float,sip:float) -> void:
    visible=holding and blend<.16
    if not visible:return
    var paint:ShaderMaterial=material_override
    paint.set_shader_parameter("elbow",0.)
    paint.set_shader_parameter("body_lens",0.)
    idle=fposmod(idle+delta*2.4,TAU)
    var reach:=cos(pose.r-.16)*pose.g*.38
    var run:=pose.b*pose.g
    var lift:=.003*sin(idle)*(1.-pose.g)+.026*reach+.02*run+.022*run*reach
    lift+=.035*pose.a-.025*landing-.43*smoothstep(0.,.16,blend)
    var wrist:=Vector3(.355-.022*reach-.014*run,-.252+lift,-.505-.022*reach)
    wrist=wrist.lerp(Vector3(.11,-.255,-.365),sip)
    var rotation_basis:=Basis.from_euler(Vector3(PI*.5+.20+.08*reach+.10*run,.34,.11+.07*reach))
    transform=Transform3D(rotation_basis,wrist-rotation_basis*RIGHT_WRIST)
