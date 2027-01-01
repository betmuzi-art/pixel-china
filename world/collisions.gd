extends RefCounted
## Each landmark owns its local footprint. Street furniture uses the same
## coordinates as the Python baker. No display mesh is used for physics.
const Map=preload("res://world/city_map.gd")
var bulk:StaticBody3D

func box(p:Vector3,size:Vector3,angle:=0.) -> void:
    var cube:=BoxShape3D.new()
    cube.size=size
    var hit:=CollisionShape3D.new()
    hit.shape=cube
    hit.position=p
    hit.rotation.y=angle
    bulk.add_child(hit)

func from_row(data:Array) -> void:
    box(Map.point(data),Vector3(data[3],data[4],data[5]))

func setup(scene:Node3D,city:Map,district:Node3D) -> void:
    var street:Dictionary=city.config.street
    bulk=StaticBody3D.new()
    bulk.name="StreetAndBuilding"
    scene.add_child(bulk)
    from_row(street.ground)
    for t in district.trees:
        var p:=Vector3(t[0],0,t[1])
        if t[3]==1: box(p+Vector3.UP*.33,Vector3(2.69,.66,2.69))
        box(p+Vector3.UP*1.9,Vector3(.52,3.8,.52))
    for lamp in district.lamps:
        box(Vector3(lamp[0],2,lamp[1]),Vector3(.38,4,.38))
    for p in street.poles+street.signs:
        box(Vector3(p[0],1.65,p[1]),Vector3(.26,3.3,.26))
    for base in street.bollards:
        var yaw:=deg_to_rad(base[2])
        for i in range(-21,24):
            var offset:=Vector3(i*2.,0,0).rotated(Vector3.UP,yaw)
            box(Vector3(base[0],.32,base[1])+offset,Vector3(.22,.68,.22))
    var center:Array=city.transport.center
    var rail:Array=street.guardrail
    for side in [-1.,1.]:
        box(Vector3(center[0]+side*rail[0],.4,center[1]),Vector3(rail[1],.9,.18))
        box(Vector3(center[0],.4,center[1]+side*rail[0]),Vector3(.18,.9,rail[1]))
    for p in street.benches:
        var yaw:=deg_to_rad(p[2])
        var base:=Vector3(p[0],.47,p[1])+Vector3(.7,0,0).rotated(Vector3.UP,yaw)
        box(base,Vector3(3.82,.94,.68),yaw)
    box(Vector3(street.subway[0],1.55,street.subway[1]),Vector3(8.,3.1,3.6))
    for shape in street.bikes: from_row(shape)
    var stop:Array=city.transport.bus_stop.position
    var origin:=Vector3(stop[0],0,stop[1])
    box(origin+Vector3(0,1.5,.7),Vector3(7.,3.,.22))
    box(origin+Vector3(0,.24,.1),Vector3(4.3,.48,.72))
    box(origin+Vector3(0,2.92,0),Vector3(7.8,.23,2.16))
    var poles:Dictionary=street.south_lamps
    for idx in range(int(poles.count)):
        for x in poles.sides:
            box(Vector3(x,2.,poles.start+idx*poles.spacing),Vector3(.2,4.,.2))
    var hedge:Dictionary=street.south_hedges
    for idx in range(int(hedge.count)):
        box(Vector3(hedge.x,.44,hedge.start+1.8+idx*hedge.spacing),Vector3(.66,.88,4.3))
    for site in city.sites: _landmark(scene,site)

func _landmark(scene:Node3D,site:Dictionary) -> void:
    bulk=StaticBody3D.new()
    bulk.name=site.id+"_footprint"
    bulk.transform=site.transform
    scene.add_child(bulk)
    for shape in site.data.get("boxes",[]): from_row(shape)
    if site.data.has("quarter_circle"):
        var a:Dictionary=site.data.quarter_circle
        if a.has("back"):
            var left:float=a.x-a.radius
            box(Vector3((left+a.right)/2,a.height/2,(a.z-a.back)/2),
                Vector3(a.right-left,a.height,a.back+a.z))
            box(Vector3((a.x+a.right)/2,a.height/2,a.z+a.radius/2),
                Vector3(a.right-a.x,a.height,a.radius))
        for i in range(int(a.radius)):
            var depth:=sqrt(a.radius*a.radius-pow(i+.5,2))
            box(Vector3(a.x-.5-i,a.height/2,a.z+depth*.5),Vector3(1,a.height,depth))
    if site.data.has("profile"):
        var p:Dictionary=site.data.profile
        for j in range(int(p.start),int(p.end),int(p.step)):
            var u:float=j+p.step*.5
            var depths:=Map.profile_depths(p,u)
            box(Vector3(u,p.height*.5,-(depths.y+depths.x)*.5+.22),Vector3(p.step,p.height,depths.y-depths.x+.44))
        for tower in site.data.get("towers",[]):
            var frame:=Map.tower_transform(tower,p.height)
            var height:float=tower.height-p.height
            box(frame*Vector3(0,height/2,0),Vector3(tower.size[0],height,tower.size[1]),frame.basis.get_euler().y)
        for side in [-1,1]:
            box(Vector3(5.8*side,2.33,3.4),Vector3(.36,4.66,.36))
