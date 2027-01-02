extends RefCounted
## Loads stable landmark IDs and turns local coordinates into world coordinates once.
const Grid = preload("res://world/spatial_grid.gd")
var grid := Grid.new()
const CITY = preload("res://data/city.json")
const TRAFFIC = preload("res://data/transport.json")
var config: Dictionary
var transport: Dictionary
var sites: Array[Dictionary] = []
var views: Array = []
var metadata: Array = []
var exteriors: Array[Dictionary] = []
var tour_views:Array[int]=[]
var entry_index := {}
var start_view := 0
var walk_areas:Array[Rect2]=[]

static func point(p: Array) -> Vector3:
    return Vector3(p[0],p[1],p[2])

## Depth from the local frontage along -Z. Mirrors tools/mixc.py in metres.
static func profile_depths(q:Dictionary,u:float) -> Vector2:
    var back:float=q.back-absf(u-q.get("rear_corner",u))
    var insets:Array=q.get("rear_insets",[])
    for i in range(1,insets.size()):
        var start:Array=insets[i-1]
        var end:Array=insets[i]
        if u>=start[0] and u<=end[0]:
            back-=lerpf(start[1],end[1],inverse_lerp(start[0],end[0],u))
            break
    if q.has("front_samples"):
        var points:Array=q.front_samples
        var depth:float=points[-1][1]
        for i in range(1,points.size()):
            var a:Array=points[i-1]
            var b:Array=points[i]
            if u<=b[0]:
                depth=lerpf(a[1],b[1],inverse_lerp(a[0],b[0],u))
                break
        return Vector2(roundf(2.*depth)*.5,back)
    var r:=minf(absf(u),q.get("straight_from",INF))
    var front:float=q.curve*r*r+q.flare*maxf(0.,r-q.flare_start)+absf(u)-r
    return Vector2(roundf(2.*front)*.5,back)

static func tower_transform(t:Dictionary,base:float) -> Transform3D:
    return Transform3D(Basis(Vector3.UP,deg_to_rad(t.yaw)),Vector3(t.center[0],base,t.center[1]))

func _init(source:Dictionary=CITY.data, network:Dictionary=TRAFFIC.data) -> void:
    config=source
    transport=network.duplicate(true)
    transport.customers=[]
    for zone in config.get("walk_areas",[config.walk_bounds]):
        walk_areas.append(Rect2(zone[0],zone[1],zone[2]-zone[0],zone[3]-zone[1]))
    var overview:Dictionary=config.get("overview",{})
    var added:=false
    for key in config.landmarks:
        var path:="res://data/landmarks/%s.json"%key
        var res:=load(path) as JSON
        if res==null or not res.data is Dictionary or res.data.get("id")!=key:
            push_error("Invalid landmark configuration "+path)
            continue
        if not add_site(res.data):push_error("Cannot register landmark "+path)
        if overview.get("after","")==key:
            add_view(overview,Transform3D.IDENTITY,-1)
            added=true
    if not overview.is_empty() and not added:
        add_view(overview,Transform3D.IDENTITY,-1)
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
    var extra:Variant=params.get("exterior_views",[])
    if not extra is Array:return false
    for shot in params.views+extra:
        if not shot is Dictionary or not shot.has_all(["eye","target","fov"]): return false
        if not _valid_point(shot.eye) or not _valid_point(shot.target):return false
        if shot.has("walk_start") or shot.has("walk_look"):
            if not _valid_point(shot.get("walk_start")) or not _valid_point(shot.get("walk_look")):return false
        if shot.eye==shot.target or not (shot.fov is float or shot.fov is int) or shot.fov<=1. or shot.fov>=130.: return false
    var ids:={}
    var named:Array=extra.duplicate()
    if params.has("tour_key"):named.append_array(params.views)
    for shot in named:
        if not shot.has_all(["id","name"]) or not shot.id is String or not shot.name is String:return false
        if not shot.id.is_valid_ascii_identifier() or ids.has(shot.id):return false
        ids[shot.id]=true
    if params.has("layout"):
        var layout:=load(params.layout) as JSON
        if layout==null or not layout.data is Dictionary or not layout.data.has_all(["boxes","paths","plots"]):return false
        params=params.duplicate(true)
        params.displays=layout.data.get("displays",[])
        params.rooms=layout.data.get("rooms",[])
        for field in ["boxes","paths","plots"]:
            params[field]=layout.data[field]
    var tr:=Transform3D(Basis(Vector3.UP,deg_to_rad(params.get("yaw",0))),point(params.origin))
    var index:=sites.size()
    entry_index[params.id]=index
    sites.append({"id":params.id,"name":params.name,"subtitle":params.get("subtitle",""),
        "transform":tr,"data":params,"entry":tr*point(params.entry),
        "spawn":tr*point(params.spawn),"look":tr*point(params.look),
        "radius":float(params.get("radius",5.)),"first_view":views.size()})
    index_site(index)
    for shot in params.views:
        if params.get("tour_key","")=="0":tour_views.append(views.size())
        add_view(shot,tr,index)
    for shot in extra:
        exteriors.append({"site":index,"id":params.id+"_"+shot.id,"name":shot.name,
            "lens":[tr*point(shot.eye),tr*point(shot.target),float(shot.fov)],
            "limit":float(shot.get("limit",PI)),"orbit":float(shot.get("orbit",0.))})
        if shot.has("walk_start"):
            exteriors[-1].start={"spawn":tr*point(shot.walk_start),"look":tr*point(shot.walk_look)}
    for visit in params.get("customers",[]):
        transport.customers.append({"start":tr*point(visit.from),"counter":tr*point(visit.counter),
            "style":visit.style,"pause":visit.pause,"offset":visit.offset})
    for path in params.get("paths",[]):
        var a:=tr*Vector3(path[0],path[5],path[1])
        var b:=tr*Vector3(path[2],path[5],path[3])
        transport.sidewalks.append([a.x,a.z,b.x,b.z,path[4],a.y])
    return true

func add_view(shot:Dictionary,tr:Transform3D,index:int) -> void:
    views.append([tr*point(shot.eye),tr*point(shot.target),float(shot.fov)])
    metadata.append({"site":index,"orbit":float(shot.get("orbit",0.)),
        "limit":float(shot.get("limit",PI))})
    if shot.has("id"):
        metadata[-1].id=sites[index].id+"_"+shot.id
        metadata[-1].name=shot.name
    if shot.has("walk_start"):
        metadata[-1].start={"spawn":tr*point(shot.walk_start),"look":tr*point(shot.walk_look)}

## Index the full footprint, not just the door. A site can span several cells.
func index_site(index:int) -> void:
    var site:Dictionary=sites[index]
    var tr:Transform3D=site.transform
    var data:Dictionary=site.data
    var bounds:=Rect2(Grid.planar(site.entry),Vector2.ZERO).grow(site.radius)
    var limits:Array=data.get("local_bounds",data.get("orbit_bounds",[-128,-128,128,128]))
    for x in [limits[0],limits[2]]:
        for z in [limits[1],limits[3]]:
            bounds=bounds.expand(Grid.planar(tr*Vector3(x,0,z)))
    site.bounds=bounds.grow(4.)
    site.has_proxy=data.has("lod_model") and ResourceLoader.exists(data.lod_model)
    if data.has("lod_model") and not site.has_proxy:
        push_warning("Missing distant model for "+site.id)
    site.inverse=tr.affine_inverse()
    site.rooms=[]
    for row in data.get("rooms",[]):
        var size:=Vector3(row[2],row[4],row[3])
        site.rooms.append(AABB(Vector3(row[0],size.y*.5,row[1])-size*.5,size))
    if data.get("profile",{}).has("arcade"):
        var a:Dictionary=data.profile.arcade
        site.rooms.append(AABB(Vector3(-a.half_width,0,-a.depth),Vector3(2*a.half_width,a.ceiling,a.depth)))
    site.tower_inverses=[]
    for tower in data.get("towers",[]):
        site.tower_inverses.append(tower_transform(tower,data.profile.height).affine_inverse())
    grid.insert(site.bounds,index)

static func in_room(site:Dictionary,local:Vector3) -> bool:
    for room:AABB in site.rooms:
        if room.has_point(local):return true
    return false

func sheltered(p:Vector3) -> bool:
    for i in grid.at(p):
        if in_room(sites[i],sites[i].inverse*p):return true
    return false

func arrival(p:Vector3) -> int:
    for i in grid.at(p):
        var e:Vector3=sites[i].entry
        if Vector2(p.x-e.x,p.z-e.z).length()<=sites[i].radius and absf(p.y-e.y)<4.: return i
    return -1

## Project only when outside every walkable strip. Keep the height from physics.
func constrain_walk(p:Vector3) -> Vector3:
    var point:=Vector2(p.x,p.z)
    var nearest:=point
    var best:=INF
    for rect in walk_areas:
        var candidate:=point.clamp(rect.position,rect.end)
        var d:=point.distance_squared_to(candidate)
        if d==0.:return p
        if d<best:
            best=d
            nearest=candidate
    return Vector3(nearest.x,p.y,nearest.y)

func curb_height(p:Vector3) -> float:
    var c:Array=transport.center
    var width:float=transport.road_half_width
    var distance:=minf(absf(p.x-c[0]),absf(p.z-c[1]))
    return lerpf(-.15,0.,smoothstep(width-.32,width+.32,distance))

func inside_facade(pos:Vector3) -> bool:
    for index in grid.at(pos):
        var site:Dictionary=sites[index]
        var p:Vector3=site.inverse*pos
        var bounds:Array=site.data.get("orbit_bounds",[])
        if not bounds.is_empty() and p.x>bounds[0] and p.z>bounds[1] and p.x<bounds[2] and p.z<bounds[3] and p.y<bounds[4]:
            return true
        if site.data.has("layout"):
            for b in site.data.boxes:
                if absf(p.x-b[0])<b[3]*.5+.3 and absf(p.z-b[2])<b[5]*.5+.3 and absf(p.y-b[1])<b[4]*.5+.3:return true
        if site.data.has("profile"):
            var q:Dictionary=site.data.profile
            if p.y<q.height+3 and p.x>q.start-2 and p.x<q.end+2:
                var depths:=profile_depths(q,p.x)
                if -p.z>depths.x-2 and -p.z<depths.y+2:
                    var hall:Dictionary=q.get("arcade",{})
                    var door:bool=not hall.is_empty() and p.z>=-1.6 and absf(p.x)<hall.door_width*.5-.16 and p.y<hall.door_height
                    if not (door or (p.z< -1.6 and in_room(site,p))):return true
            for i in range(site.tower_inverses.size()):
                var t:Dictionary=site.data.towers[i]
                var local:Vector3=site.tower_inverses[i]*p
                if p.y<t.height+1 and absf(local.x)<t.size[0]*.5+1 and absf(local.z)<t.size[1]*.5+1:
                    return true
    return false
