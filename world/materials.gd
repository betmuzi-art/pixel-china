extends RefCounted
## Keep the role names stable across the offline mesh exporter and shader.
const FACADE=preload("res://shaders/facade.gdshader")
const GLASS_RAIL=preload("res://shaders/balustrade.gdshader")
const ROAD=preload("res://shaders/road.gdshader")
const KINDS=["Solid","Ceramic","Glass","Shop","Tower","Diamond","Letter","Light","Rim","LED","Road","Windows","Leaf","Far","SignalEW","SignalNS","WalkEW","WalkNS","Kit","Poster","Stripe","Bronze","Tread","Balustrade","Ribbon","ArchLight"]
var cache:={}
var night:=0.

func get_paint(key:String) -> ShaderMaterial:
    if not cache.has(key):
        var mat:=ShaderMaterial.new()
        mat.shader=ROAD if key=="Road" else FACADE
        if not KINDS.has(key): push_warning("Unknown material role "+key)
        if key=="Balustrade":mat.shader=GLASS_RAIL
        elif key!="Road":mat.set_shader_parameter("kind",maxi(0,KINDS.find(key)))
        mat.set_shader_parameter("evening",night)
        cache[key]=mat
    return cache[key]

func apply(node:Node) -> void:
    if node is MeshInstance3D:
        var key:String=node.name.get_slice("__",1)
        var section:String=node.name.get_slice("__",0)
        node.material_override=get_paint(key)
        node.layers=7
        if key=="Road" or section in ["ZhongshanRoad","Forecourt"]: node.layers=1
        elif key in ["Glass","Shop","Tower"] and section not in ["MetroA","BusStop"]: node.layers=5
        if key in ["LED","Light","Diamond","Rim","Road","Windows","Far","Poster","Stripe","Balustrade","Ribbon","ArchLight"] or section in ["Haze","Skyline"]:
            node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for child in node.get_children():apply(child)

func set_night(value:float) -> void:
    night=value
    for mat in cache.values():mat.set_shader_parameter("evening",night)
