extends RefCounted
## Loads stable landmark IDs and turns local coordinates into world coordinates once.
const CITY = preload("res://data/city.json")
const TRAFFIC = preload("res://data/transport.json")
var config: Dictionary
var transport: Dictionary
var sites: Array[Dictionary] = []
var views: Array = []
var metadata: Array = []
var entry_index := {}
var start_view := 0

static func point(p: Array) -> Vector3:
    return Vector3(p[0],p[1],p[2])

## Depth from the local frontage along -Z. Mirrors tools/mixc.py in metres.
static func profile_depths(q:Dictionary,u:float) -> Vector2:
    if q.has("front_samples"):
        var points:Array=q.front_samples
        var depth:float=points[-1][1]
        for i in range(1,points.size()):
            var a:Array=points[i-1]
            var b:Array=points[i]
            if u<=b[0]:
                depth=lerpf(a[1],b[1],inverse_lerp(a[0],b[0],u))
                break
        return Vector2(roundf(2.*depth)*.5,q.back-absf(u-q.rear_corner))
    var r:=minf(absf(u),q.get("straight_from",INF))
    var front:float=q.curve*r*r+q.flare*maxf(0.,r-q.flare_start)+absf(u)-r
    var back:float=q.back-absf(u-q.get("rear_corner",u))
    return Vector2(roundf(2.*front)*.5,back)

static func tower_transform(t:Dictionary,base:float) -> Transform3D:
    return Transform3D(Basis(Vector3.UP,deg_to_rad(t.yaw)),Vector3(t.center[0],base,t.center[1]))

func _init(source:Dictionary=CITY.data, network:Dictionary=TRAFFIC.data) -> void:
    config=source
    transport=network.duplicate(true)
    for key in config.landmarks:
        var path:="res://data/landmarks/%s.json"%key
        var res:=load(path) as JSON
        if res==null or not res.data is Dictionary or res.data.get("id")!=key:
            push_error("Invalid landmark configuration "+path)
            continue
        if not add_site(res.data):push_error("Cannot register landmark "+path)
    if config.has("overview"):
        add_view(config.overview,Transform3D.IDENTITY,-1)
    start_view=clampi(int(config.get("default_view",1))-1,0,views.size()-1)

func _valid_point(p:Variant) -> bool:
    if not p is Array or p.size()!=3: return false
    for n in p:
        if not (n is float or n is int) or not is_finite(n):return false
    return true

func add_site(params:Dictionary) -> bool:
    if not params.has_all(["id","name","model","entry","origin","spawn","look","views"]): return false
    if not params.id is String or not params.model is String or not params.views is Array: return false
    if entry_index.has(params.id) or not ResourceLoader.exists(params.model) or params.views.is_empty(): return false
    for key in ["origin","spawn","look","entry"]:
        if not _valid_point(params[key]): return false
    for shot in params.views:
        if not shot is Dictionary or not shot.has_all(["eye","target","fov"]): return false
        if not _valid_point(shot.eye) or not _valid_point(shot.target):return false
        if shot.has("walk_start") or shot.has("walk_look"):
            if not _valid_point(shot.get("walk_start")) or not _valid_point(shot.get("walk_look")):return false
        if shot.eye==shot.target or not (shot.fov is float or shot.fov is int) or shot.fov<=1. or shot.fov>=130.: return false
    var tr:=Transform3D(Basis(Vector3.UP,deg_to_rad(params.get("yaw",0))),point(params.origin))
    var index:=sites.size()
    entry_index[params.id]=index
    sites.append({"id":params.id,"name":params.name,"subtitle":params.get("subtitle",""),
        "transform":tr,"data":params,"entry":tr*point(params.entry),
        "spawn":tr*point(params.spawn),"look":tr*point(params.look),
        "radius":float(params.get("radius",5.)),"first_view":views.size()})
    for shot in params.views:
        add_view(shot,tr,index)
    for path in params.get("paths",[]):
        var a:=tr*Vector3(path[0],path[5],path[1])
        var b:=tr*Vector3(path[2],path[5],path[3])
        transport.sidewalks.append([a.x,a.z,b.x,b.z,path[4],a.y])
    return true

func add_view(shot:Dictionary,tr:Transform3D,index:int) -> void:
    views.append([tr*point(shot.eye),tr*point(shot.target),float(shot.fov)])
    metadata.append({"site":index,"orbit":float(shot.get("orbit",0.)),
        "limit":float(shot.get("limit",PI))})
    if shot.has("walk_start"):
        metadata[-1].start={"spawn":tr*point(shot.walk_start),"look":tr*point(shot.walk_look)}

func instantiate_sites(parent:Node3D) -> void:
    for site in sites:
        var model:PackedScene=load(site.data.model)
        var landmark:=model.instantiate() as Node3D
        landmark.name=site.id
        landmark.transform=site.transform
        parent.add_child(landmark)
        if site.data.has("court"):
            var c:Dictionary=site.data.court
            for piece in landmark.find_children("*__Tread","MeshInstance3D",true,false):
                piece.set_instance_shader_parameter("belt_speed",float(c.speed))

func arrival(p:Vector3) -> int:
    for i in range(sites.size()):
        var e:Vector3=sites[i].entry
        if Vector2(p.x-e.x,p.z-e.z).length()<=sites[i].radius and absf(p.y-e.y)<4.: return i
    return -1

func curb_height(p:Vector3) -> float:
    var c:Array=transport.center
    var width:float=transport.road_half_width
    var distance:=minf(absf(p.x-c[0]),absf(p.z-c[1]))
    return lerpf(-.15,0.,smoothstep(width-.32,width+.32,distance))

func inside_facade(pos:Vector3) -> bool:
    for site in sites:
        var p:Vector3=site.transform.affine_inverse()*pos
        var bounds:Array=site.data.get("orbit_bounds",[])
        if not bounds.is_empty() and p.x>bounds[0] and p.z>bounds[1] and p.x<bounds[2] and p.z<bounds[3] and p.y<bounds[4]:
            return true
        if site.data.has("profile"):
            var q:Dictionary=site.data.profile
            var depths:=profile_depths(q,p.x)
            if p.y<q.height+3 and p.x>q.start-2 and p.x<q.end+2 and -p.z>depths.x-2 and -p.z<depths.y+2:
                return true
            for t in site.data.get("towers",[]):
                var local:=tower_transform(t,q.height).affine_inverse()*p
                if p.y<t.height+1 and absf(local.x)<t.size[0]*.5+1 and absf(local.z)<t.size[1]*.5+1:
                    return true
    return false
