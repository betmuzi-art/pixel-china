extends RefCounted
## Each landmark owns its local footprint. Street furniture uses the same
## coordinates as the Python baker. No display mesh is used for physics.
const Map=preload("res://world/city_map.gd")
var bulk:StaticBody3D
var props := {}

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

func setup(scene:Node3D,city:Map) -> void:
    var street:Dictionary=city.config.street
    bulk=StaticBody3D.new()
    bulk.name="StreetAndBuilding"
    scene.add_child(bulk)
    _ground(city,street.ground)
    var district:Dictionary=preload("res://assets/district.json").data
    for row in district.get("blockers",[]):from_row(row)
    var edge:Dictionary=street.perimeter
    var east_curb:float=edge.liming[0]-edge.liming[1]
    var south_curb:float=edge.ziqiang[0]-edge.ziqiang[1]
    var west:float=city.transport.center[0]+city.transport.road_half_width
    box(Vector3(east_curb-2.6,.55,192.98),Vector3(1.94,1.1,13.04))
    box(Vector3(east_curb-1.7,2,south_curb-4),Vector3(.2,4,.2))
    box(Vector3(west+9,2,south_curb-1.5),Vector3(.2,4,.2))
    box(Vector3((west+9+east_curb-12)*.5,.45,edge.ziqiang[0]),Vector3(east_curb-12-west-9,.9,.19))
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

func update_props(scene:Node3D,district:Node3D,point:Vector2) -> void:
    var nearby:Dictionary = district.nearby_tiles(point,96.)
    for key in props.keys():
        if not nearby.has(key):
            props[key].queue_free()
            props.erase(key)
    for key in nearby:
        if props.has(key): continue
        var tile:Dictionary = nearby[key]
        if tile.trees.is_empty() and tile.lamps.is_empty(): continue
        bulk=StaticBody3D.new()
        for i in tile.trees:
            var t:Array=district.trees[i]
            var p:=Vector3(t[0],0,t[1])
            if t[3]==1: box(p+Vector3.UP*.33,Vector3(2.69,.66,2.69))
            box(p+Vector3.UP*1.9,Vector3(.52,3.8,.52))
        for i in tile.lamps:
            var lamp:Array=district.lamps[i]
            box(Vector3(lamp[0],2,lamp[1]),Vector3(.38,4,.38))
        scene.add_child(bulk)
        props[key]=bulk

func _ground(city:Map,row:Array) -> void:
    var rects:Array[Rect2]=[Rect2(row[0]-row[3]/2,row[2]-row[5]/2,row[3],row[5])]
    for site in city.sites:
        if not site.data.has("court"):continue
        var c:Dictionary=site.data.court
        var middle:Vector3=site.transform*Vector3(c.center[0],0,c.center[1])
        var basis:Basis=site.transform.basis
        var span:Vector3=basis.x.abs()*float(c.size[0])+basis.z.abs()*float(c.size[1])
        var size:=Vector2(span.x,span.z)
        var hole:=Rect2(Vector2(middle.x,middle.z)-size*.5,size)
        var remaining:Array[Rect2]=[]
        for r in rects:
            if not r.intersects(hole):
                remaining.append(r)
                continue
            var cut:=r.intersection(hole)
            remaining.append(Rect2(r.position,Vector2(cut.position.x-r.position.x,r.size.y)))
            remaining.append(Rect2(cut.end.x,r.position.y,r.end.x-cut.end.x,r.size.y))
            remaining.append(Rect2(cut.position.x,r.position.y,cut.size.x,cut.position.y-r.position.y))
            remaining.append(Rect2(cut.position.x,cut.end.y,cut.size.x,r.end.y-cut.end.y))
        rects=remaining
    for r in rects:
        if r.has_area():box(Vector3(r.get_center().x,row[1],r.get_center().y),Vector3(r.size.x,row[4],r.size.y))

func _court(c:Dictionary) -> void:
    var base:=bulk
    bulk=StaticBody3D.new()
    bulk.name="SunkenCourt"
    base.add_child(bulk)
    bulk.position=Vector3(c.center[0],0,c.center[1])
    var w:float=c.size[0]*.5
    var d:float=c.size[1]*.5
    var apron:=w+d+.5
    var drop:float=c.drop
    for seat in c.benches:
        box(Map.point(seat)+Vector3.UP*.44,Vector3(3.76,.88,1.42))
    for light in c.lamps:
        box(Vector3(light[0],2.5,light[1]),Vector3(.43,5.,.43))
    for post in c.markers:
        box(Map.point(post)+Vector3.UP*1.16,Vector3(1.36,2.32,.28))
    var lane:float=c.lane_width
    var start:float=c.lane_x[0]-lane*.5
    var end:float=c.lane_x[-1]+lane*.5
    box(Vector3(0,-drop-.15,0),Vector3(2*w,.40,2*d))
    box(Vector3(-5,-drop+2.4,0),Vector3(4.4,5.,4.4))
    box(Vector3(-5,-drop+.24,0),Vector3(7.5,.49,7.5))
    for side in [-1,1]:
        box(Vector3(0,-.45,side*(apron+d)*.5),Vector3(2*apron,1.,apron-d))
        box(Vector3(side*(w+apron)*.5,-.45,0),Vector3(apron-w,1.,2*d))
        box(Vector3(side*w,.6,0),Vector3(.2,1.2,2*d))
        box(Vector3(side*(w-.55),-drop*.5,0),Vector3(1.13,drop,2*d))
    box(Vector3(0,-drop*.5,-d+.52),Vector3(2*w,drop-.12,1.07))
    box(Vector3((start-w)*.5,-drop*.5,d-.52),Vector3(start+w,drop-.12,1.07))
    box(Vector3((end+w)*.5,-drop*.5,d-.52),Vector3(w-end,drop-.12,1.07))
    box(Vector3((start+end)*.5,-drop*.5,d+.12),Vector3(end-start,drop-.2,.21))
    box(Vector3(0,.6,-d),Vector3(2*w,1.2,.21))
    box(Vector3((start-w)*.5,.6,d),Vector3(start+w,1.2,.21))
    box(Vector3((end+w)*.5,.6,d),Vector3(w-end,1.2,.21))
    var run:float=c.run
    var slope:=Basis(Vector3.RIGHT,-atan2(drop,run))
    var length:=Vector2(run,drop).length()
    var midpoint:=Vector3(0,-drop*.5,d-run*.5)
    for x in [start,start+lane,end]:
        box(midpoint+Vector3(x,.28,0),Vector3(.23,1.24,length))
        var flank:=bulk.get_child(-1) as CollisionShape3D
        flank.basis=slope
        for door in [Vector3(x,.46,d+.53),Vector3(x,.46-drop,d-run-.53)]:
            box(door,Vector3(.23,.95,1.09))
    for i in range(c.lane_x.size()):
        var belt:=StaticBody3D.new()
        belt.name="Down" if i==0 else "Up"
        bulk.add_child(belt)
        belt.position=midpoint+Vector3(c.lane_x[i],.05,0)-slope.y*.12
        var deck:=CollisionShape3D.new()
        deck.shape=BoxShape3D.new()
        deck.shape.size=Vector3(lane-.12,.24,length)
        deck.basis=slope
        belt.add_child(deck)
        var velocity:=Vector3(0,drop/run,1)*float(c.speed)*(-1. if i==0 else 1.)
        belt.constant_linear_velocity=bulk.global_basis*velocity
    bulk=base

func landmark(scene:Node3D,site:Dictionary) -> StaticBody3D:
    bulk=StaticBody3D.new()
    bulk.name=site.id+"_footprint"
    bulk.transform=site.transform
    scene.add_child(bulk)
    if site.data.has("court"): _court(site.data.court)
    for shape in site.data.get("boxes",[]): from_row(shape)
    if site.data.has("frontage"):
        var frontage:=load(site.data.frontage) as JSON
        for row in frontage.data:
            box(Map.point(row),Vector3(row[3],row[4],row[5]),deg_to_rad(row[6]))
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
        var arcade:Dictionary=p.get("arcade",{})
        for j in range(int(p.start),int(p.end),int(p.step)):
            var u:float=j+p.step*.5
            var depths:=Map.profile_depths(p,u)
            var front := -depths.x + .44
            if not arcade.is_empty() and absf(u)<arcade.half_width:
                var depth:float=arcade.depth
                var lintel:float=arcade.ceiling
                # Leave the walkable volume hollow from the door to the back wall.
                box(Vector3(u,(p.height+lintel)*.5,(front-depth)*.5),Vector3(p.step,p.height-lintel,depth+front))
                front=-depth
            box(Vector3(u,p.height*.5,(front-depths.y)*.5),Vector3(p.step,p.height,depths.y+front))
        if not arcade.is_empty():
            var half:float=arcade.half_width
            var door:float=arcade.door_width*.5
            var top:float=arcade.ceiling
            for s in [-1,1]:
                box(Vector3(s*(half+door)*.5,top*.5,-.56),Vector3(half-door,top,1.98))
                box(Vector3(s*(door + 0.867),2.15,.794),Vector3(1.734,4.3,.912))
            box(Vector3(0,(top+arcade.door_height)*.5,-.38),Vector3(door*2,top-arcade.door_height,1.68))
        for tower in site.data.get("towers",[]):
            var frame:=Map.tower_transform(tower,p.height)
            var height:float=tower.height-p.height
            box(frame*Vector3(0,height/2,0),Vector3(tower.size[0],height,tower.size[1]),frame.basis.get_euler().y)
        for side in [-1,1]:
            box(Vector3(5.8*side,2.33,3.4),Vector3(.36,4.66,.36))
    return bulk
