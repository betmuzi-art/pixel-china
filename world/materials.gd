extends RefCounted
## Keep the role names stable across the offline mesh exporter and shader.
const STEAM=preload("res://shaders/steam.gdshader")
const FACADE=preload("res://shaders/facade.gdshader")
const GLASS_RAIL=preload("res://shaders/balustrade.gdshader")
const VEHICLE_GLASS=preload("res://shaders/vehicle_glass.gdshader")
const ROAD=preload("res://shaders/road.gdshader")
const PEOPLE=preload("res://shaders/people.gdshader")
const MARKET=preload("res://shaders/market.gdshader")
const KINDS=["Solid","Ceramic","Glass","Shop","Tower","Diamond","Letter","Light","Rim","LED","Road","Windows","Leaf","Far","SignalEW","SignalNS","WalkEW","WalkNS","Kit","Poster","Stripe","Bronze","Tread","Balustrade","Ribbon","ArchLight","Arcade","Skyshow","Fountain","Person","Hero","VehicleGlass","Steam"]
var cache:={}
var night:=0.

func get_paint(key:String) -> ShaderMaterial:
    if not cache.has(key):
        var mat:=ShaderMaterial.new()
        mat.shader=ROAD if key=="Road" else FACADE
        if key in ["Arcade","Skyshow","Fountain"]:mat.shader=MARKET
        if not KINDS.has(key): push_warning("Unknown material role "+key)
        if key=="Steam":mat.shader=STEAM
        elif key in ["Person","Hero"]:
            mat.shader=PEOPLE
            mat.set_shader_parameter("hero",key=="Hero")
        elif key=="Balustrade":mat.shader=GLASS_RAIL
        elif key=="VehicleGlass":mat.shader=VEHICLE_GLASS
        elif key!="Road":mat.set_shader_parameter("kind",maxi(0,KINDS.find(key)))
        mat.set_shader_parameter("evening",night)
        cache[key]=mat
    return cache[key]

func apply(node:Node) -> void:
    if node is MeshInstance3D:
        var key:String=node.name.get_slice("__",1)
        var section:String=node.name.get_slice("__",0)
        node.material_override=get_paint(key)
        if key=="Steam":
            node.extra_cull_margin=1.4
            node.visibility_range_end=29.
            node.visibility_range_end_margin=3.
        elif section.begins_with("Close"):
            node.visibility_range_end=54.
            node.visibility_range_end_margin=6.
        elif section.begins_with("ArcadeWindow"):
            node.visibility_range_end=119.
            node.visibility_range_end_margin=9.
        elif section.begins_with("Type") or section.begins_with("Walkway"):
            node.visibility_range_end=143.
            node.visibility_range_end_margin=13.
        elif section.begins_with("Bazaar") or section.begins_with("StreetBay"):
            node.visibility_range_end=335.
            node.visibility_range_end_margin=19.
        node.layers=7
        if key in ["Road","Steam"] or section in ["ZhongshanRoad","Forecourt"]: node.layers=1
        elif key in ["Glass","Shop","Tower"] and section not in ["MetroA","BusStop"]: node.layers=5
        if key in ["Steam","LED","Light","Diamond","Rim","Road","Windows","Far","Poster","Stripe","Balustrade","Ribbon","ArchLight","Arcade","Skyshow","Fountain"] or section in ["Haze","Skyline"]:
            node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for child in node.get_children():apply(child)

func set_night(value:float) -> void:
    night=value
    for mat in cache.values():mat.set_shader_parameter("evening",night)
