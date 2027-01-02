extends RefCounted
## One selection, with a camera-space grip and a matching world-space pose.
enum Item { EMPTY, PHONE, TEA, UMBRELLA }
const MODELS=["","Phone","MilkTea","UmbrellaClosed"]
const LABELS=["空手","手机  ·  G 地图","奶茶  ·  G 喝一口","雨伞  ·  G 撑伞"]
var item:=Item.EMPTY
var opened:=false
var sip_left:=0.
var foreground:=MeshInstance3D.new()
var world_prop:=MeshInstance3D.new()
var meshes:Dictionary
var hero:ShaderMaterial
var arm
var grip:=Vector2.ZERO

func setup(scene:Node3D,lens:Camera3D,district,first_arm) -> void:
    meshes=district.meshes
    arm=first_arm
    hero=district.materials.get_paint("Hero")
    foreground.name="HeldItem"
    foreground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    foreground.extra_cull_margin=2.
    var paint:=ShaderMaterial.new()
    paint.shader=preload("res://shaders/hands.gdshader")
    paint.set_shader_parameter("prop",true)
    foreground.material_override=paint
    lens.add_child(foreground)
    world_prop.name="CarriedItem"
    world_prop.layers=7
    world_prop.material_override=district.materials.get_paint("Solid")
    scene.add_child(world_prop)
    hide()

func hide() -> void:
    foreground.hide()
    world_prop.hide()
    arm.hide()

func select(next:Item) -> String:
    hide()
    item=next
    opened=false
    sip_left=0.
    arm.holding=item!=Item.EMPTY
    if arm.holding:
        _mesh(MODELS[item])
    else:
        hero.set_shader_parameter("grip_angles",Vector2.ZERO)
    return LABELS[item]

func cycle() -> String:
    return select((item+1)%MODELS.size() as Item)

func _mesh(id:String) -> void:
    foreground.mesh=meshes[id]
    world_prop.mesh=meshes[id]

func use_item(map_panel) -> String:
    match item:
        Item.PHONE:
            map_panel.toggle()
            return "手机地图" if map_panel.expanded else "已收起地图"
        Item.TEA:
            if sip_left<=0.:sip_left=1.15
            return "喝一口奶茶"
        Item.UMBRELLA:
            opened=not opened
            _mesh("UmbrellaOpen" if opened else "UmbrellaClosed")
            return "已撑伞  ·  G 收伞" if opened else "已收伞  ·  G 撑伞"
    return "按 E 拿出随身物品"

func update(delta:float,pose:Color,landing:float,blend:float,actor:Transform3D,show_actor:bool) -> void:
    if item==Item.EMPTY:return
    sip_left=maxf(0.,sip_left-delta)
    var sip:=smoothstep(0.,.35,minf(sip_left,1.15-sip_left))
    arm.update_pose(delta,pose,landing,blend,sip)
    foreground.visible=arm.visible
    world_prop.visible=show_actor
    if foreground.visible:
        var palm:Vector3=arm.transform*Vector3(-.315,.73,.01)
        var tilt:=-.15 if item==Item.PHONE else .08*sip
        var rotation:=Basis.from_euler(Vector3(tilt,-.21 if item==Item.PHONE else 0.,.02))
        var lift:=.06 if item==Item.PHONE else (.044 if item==Item.TEA else .0)
        if opened:
            # Keep the near rim over the view while the player looks around.
            rotation=Basis(Vector3.BACK,.20).scaled(Vector3(1.,.87,1.))
        foreground.transform=Transform3D(rotation,palm+Vector3(-.024,lift,-.025))
    # Same shoulder, elbow, wrist and body tilt as people.gdshader.
    grip=Vector2(.54,1.66)
    if item==Item.PHONE:grip=Vector2(.72,2.03)
    if item==Item.UMBRELLA:grip=Vector2(1.13,2.17) if opened else Vector2(.38,1.45)
    grip=grip.lerp(Vector2(1.21,2.65),sip)
    hero.set_shader_parameter("grip_angles",grip)
    if not show_actor:return
    var local:=Vector3(-.315,1.22,0.)
    local+=Vector3(0,-.26,0).rotated(Vector3.RIGHT,-grip.x)
    local+=Vector3(0,-.23,.01).rotated(Vector3.RIGHT,-grip.y)
    var run:=pose.b*pose.g
    var wave:=cos(pose.r)*pose.g
    var bob:=.105*run*smoothstep(.6,1.,absf(wave))-(.065+.028*run)*wave*wave-.026*run*(1.-wave*wave)
    local=(local-Vector3.UP*.76).rotated(Vector3.RIGHT,.045*pose.g+.12*run)+Vector3.UP*(.76+bob)
    var basis:=Basis(Vector3.UP,PI)
    if item==Item.PHONE:
        local.y+=.047
        basis=Basis(Vector3.RIGHT,-.4)*basis
    elif item==Item.TEA:local.y+=.047
    elif opened:basis=Basis(Vector3.BACK,-.18)*Basis(Vector3.RIGHT,-.19)
    world_prop.transform=actor*Transform3D(basis,local)
