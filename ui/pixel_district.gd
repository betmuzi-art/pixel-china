extends RefCounted
## One source pixel per metre. Draw equivalent day and dusk atlases once.
## +X points east, +Z south. The in-game junction is the geographic anchor.
const OFFSET:=Vector2i(310,344)
const EXTENT:=Vector2i(1610,824)
const DISTRICT=preload("res://assets/district.json")
const Map=preload("res://world/city_map.gd")
var page:Image
var color:Dictionary
var night:bool
var transport:Dictionary
var street:Dictionary
var rng:=RandomNumberGenerator.new()
const DAY={
    "grass":"8bc374","lawn":"a6d780","light":"c3e38a","deep":"509f65","edge":"366c5b",
    "path":"e7d8b8","rim":"fff1c8","seam":"c6c4a9","shade":"b1af99",
    "road":"586e85","asphalt":"647b94","paint":"e8eee1","lane":"afc1c3","mid":"efbe6a",
    "ink":"34485a","blue":"5985a0","glass":"77b8cc","shine":"d1eff0","pearl":"fff1ca",
    "roof":"e5d7ba","brick":"d87f62","coral":"ff9970","red":"a94145","navy":"355269",
    "ochre":"c79059","sand":"f5be74","orange":"f38b41","warm":"fff3bf","leaf":"66ad53",
    "shadow":"617e70","trunk":"794f3b","roofside":"a49386","slate":"748c9a","window":"c0e1df"
}
const DUSK={
    "grass":"33776d","lawn":"4a9081","light":"75b68b","deep":"26565c","edge":"193947",
    "path":"847d88","rim":"b5a1a1","seam":"66677c","shade":"57576f",
    "road":"314461","asphalt":"3c516c","paint":"a6bace","lane":"667e9c","mid":"ce9757",
    "ink":"182e48","blue":"305281","glass":"4982ae","shine":"a5cfe3","pearl":"dec9b6",
    "roof":"a7939d","brick":"b35054","coral":"f38a67","red":"912d54","navy":"1b3450",
    "ochre":"aa6953","sand":"f0a865","orange":"ff9257","warm":"ffdf87","leaf":"38836a",
    "shadow":"253750","trunk":"433749","roofside":"605974","slate":"3d5677","window":"ffc579"
}

func bake(city,evening:bool) -> ImageTexture:
    night=evening
    rng.seed=139
    color={}
    var palette:=DUSK if evening else DAY
    for key in palette:color[key]=Color(palette[key])
    page=Image.create(EXTENT.x,EXTENT.y,false,Image.FORMAT_RGBA8)
    page.fill(color.path)
    transport=city.transport
    street=city.config.street
    _neighbourhood()
    _avenues()
    for site in city.sites:
        if site.data.has("plots"):_promenade(site)
        else:_mall(site)
    _plantings()
    _furniture()
    var result:=ImageTexture.create_from_image(page)
    page=null
    return result

func _r(x:int,z:int,w:int,h:int,key:String):
    if w<=0 or h<=0:return
    var region:=Rect2i(x+OFFSET.x,z+OFFSET.y,w,h).intersection(Rect2i(Vector2i.ZERO,EXTENT))
    if region.has_area():page.fill_rect(region,color[key])

func _pixel(x:int,z:int,key:String):
    var p:=Vector2i(x,z)+OFFSET
    if p.x>=0 and p.x<EXTENT.x and p.y>=0 and p.y<EXTENT.y:page.set_pixelv(p,color[key])

func _block(x:int,y:int,w:int,h:int,wall:String,roof:String,lip:String):
    # Flat roof, stone coping, south-facing wall and cast shadow.
    _r(x+2,y+3,w,h,"shade")
    _r(x,y,w,h,"ink")
    _r(x+1,y+1,w-2,h-2,wall)
    _r(x+1,y+1,w-2,h-5,roof)
    _r(x+1,y+1,w-2,1,lip)
    _r(x+1,y+1,1,h-5,lip)
    _r(x+1,y+h-5,w-2,1,"ink")
    for i in range(x+2,x+w-2,3):
        _r(i,y+h-4,1,2,"window" if night and i%4 or not night else "glass")
    if w>12 and h>11:
        _r(x+3,y+3,5,3,wall)
        _r(x+3,y+3,4,2,lip)
        _r(x+w-6,y+4,3,2,wall)

func _neighbourhood():
    for z in range(-329,465,44):
        for x in range(-303,1300,54):
            if x>-129 and x<155 and z>-208 and z<350:continue
            _r(x,z,51,41,"seam")
            _r(x+1,z+1,49,39,"grass")
            _block(x+3,z+3,25,17,"ochre","roof","pearl")
            _block(x+31,z+4,16,32,"blue","slate","glass")
            _block(x+3,z+22,24,14,"roofside","roof","pearl")
    # Muted background lots frame the playable streets, with no destination pins.
    for z in range(-165,194,8):
        for x in range(-200,198,8):
            _r(x,z,7,7,"path")
            if rng.randi_range(0,4)==0:_pixel(x+2,z+1,"seam")
    for z in range(-160,189,36):
        for x in range(-197,197,41):
            if x>-115 and x<136 and z>-154 and z<189: continue
            _r(x,z,38,33,"seam")
            _r(x+1,z+1,36,31,"lawn")
            _block(x+3,z+3,17,16,"blue","slate","glass")
            _block(x+22,z+3,12,18,"roofside","roof","pearl")
            _block(x+3,z+21,25,9,"ochre","sand","pearl")
    for z in range(-112,152,44):
        _r(-139,z,54,42,"grass")
        _r(-139,z,54,2,"rim")
        _r(-139,z+24,55,3,"path")
        _r(-106,z,3,44,"path")
        _block(-135,z+4,26,18,"slate","roof","pearl")
        _block(-101,z+5,14,16,"brick","coral","sand")
        _block(-120,z+29,21,11,"blue","glass","shine")
    # Small planted squares at the western corners.
    for z in [-24,40]:
        _r(-118,z,36,31,"seam")
        _r(-117,z+1,34,29,"grass")
        _r(-116,z+2,32,27,"lawn")
        _r(-112,z+1,3,29,"path")
        _r(-117,z+19,35,3,"path")
        _r(-97,z+2,3,27,"path")
        _r(-115,z+3,29,2,"light")
        _r(-111,z+8,7,8,"deep")
        _r(-110,z+9,5,6,"glass")
        _r(-109,z+10,3,1,"shine")
        _block(-105,z+4,17,13,"slate","roof","pearl")
        for k in range(7): _pixel(-115+k*4,z+26,"warm")
    # A row of warm shopfronts on the western side gives the avenue a silhouette.
    for z in [-75,-57,-39,-21,-4,44,61,78,95,112]:
        _block(-111,z,21,13,"brick" if z%2 else "blue","coral" if z%2 else "slate","pearl")
        _r(-108,z+11,15,2,"red" if z%2 else "blue")
        for a in range(5):_r(-108+3*a,z+11,1,2,"pearl")
        _r(-91,z+3,2,8,"roofside")
    for z in range(-126,162,8):
        _tree(-118,z,2)
        _tree(-87,z,3 if z%3==0 else 2)
    for x in range(128,190,28):
        for z in [-72,-26,50,87,123]:
            if x==128 and z>0:continue
            _block(x,z,24,27,"blue","slate","glass")
            _r(x-1,z+29,25,4,"grass")
    for x in range(-182,171,7):
        if x < -87 or x>135: _tree(x,114,3)
        if x < -44 or x>119: _tree(x,-91,2)

func _avenues():
    var cx:=roundi(transport.center[0])
    var cz:=roundi(transport.center[1])
    var w:=roundi(transport.road_half_width)
    if street.has("perimeter"):
        var lane:Array=street.perimeter.liming
        var left:=roundi(lane[0]-lane[1])
        var first:=cz+w
        var south:Array=street.perimeter.ziqiang
        var run:=roundi(south[0]-first)
        var centre:=roundi(south[0])
        var width:=roundi(south[1]*2)
        _r(cx+w,centre-width/2-4,362,width+8,"rim")
        _r(cx+w,centre-width/2,362,width,"road")
        _r(cx+w,centre,362,1,"mid")
        _r(left-4,first,roundi(2*lane[1])+8,run-width/2,"path")
        _r(left,first,roundi(2*lane[1]),run-width/2,"road")
        _r(roundi(lane[0]),first,1,run-width/2,"mid")
    # Continuous stepped curbs and a clear, unmarked box at the junction.
    for band in [[7,"seam"],[6,"path"],[3,"rim"],[2,"shade"],[1,"ink"],[0,"road"]]:
        var s:int=w+band[0]
        _r(cx-s,-320,2*s,759,band[1])
        _r(-310,cz-s,1610,2*s,band[1])
    for side in [-1,1]:
        for t in range(20,449):
            var a:int=cx+side*t
            var b:int=cz+side*t
            for lane in [-10,-6,-2,2,6,10]:
                _pixel(a,cz+lane,"asphalt")
                _pixel(cx+lane,b,"asphalt")
            if t%7<3:
                for lane in [-8,-4,4,8]:
                    _pixel(a,cz+lane,"lane")
                    _pixel(cx+lane,b,"lane")
            if t>20:
                _pixel(a,cz,"mid")
                _pixel(cx,b,"mid")
        _r(cx-w+1,cz+side*20,2*w-2,1,"lane")
        _r(cx+side*20,cz-w+1,1,2*w-2,"lane")
    for row in transport.crossings:
        var v:bool=row[5]==1
        for j in range(-w+1,w-1,3):
            if v: _r(roundi(row[0])-2,cz+j,4,2,"paint")
            else: _r(cx+j,roundi(row[1])-2,2,4,"paint")
    for x in range(-183,166,6):
        for y in [cz-w-5,cz+w+4]:
            _r(x,y,3,1,"seam")
    for z in range(-152,175,6):
        for x in [cx-w-5,cx+w+4]:_r(x,z,1,3,"seam")

func _promenade(site:Dictionary):
    var s:Dictionary=site.data.street
    var x:=roundi(site.transform.origin.x)
    var z:=roundi(site.transform.origin.z)
    var length:=int(s.length)
    var water:=x+int(s.water)
    var theatre:=x+int(s.theatre)
    _r(x-13,z-19,length+19,38,"rim")
    _r(x-13,z-16,length+19,32,"path")
    _r(water-27,z-32,54,65,"rim")
    _r(water-23,z-28,46,61,"path")
    _r(water-16,z+30,32,int(s.south_gate)-18,"path")
    for plot in site.data.plots:
        var w:=roundi(plot[2])
        var h:=roundi(plot[3])
        var u:=x+roundi(plot[0]-w*.5)
        var v:=z+roundi(plot[1]-h*.5)
        if h<8:_r(u,v,w,h,"brick")
        else:_block(u,v,w,h,"ochre" if u%2 else "blue","roofside" if u%3 else "slate","pearl")
    for j in range(0,length,8):
        for side in [-1,1]:
            _r(x+j,z+3*side,5,1,"ochre")
            if j%24==0 and abs(j-s.water)>32:_tree(x+j+4,z+side*14,2)
    _r(x+int(s.canopy[0]),z-12,int(s.canopy[1]-s.canopy[0]),24,"glass")
    for i in range(int(s.canopy[0]),int(s.canopy[1]),8):
        _r(x+i,z-12,1,24,"shine")
    for i in range(s.shops.size()):
        var u:=x+int(s.shops[i])-6
        var v:=z+4 if i%2 else z-12
        _r(u,v,12,8,"navy")
        _r(u+1,v+1,10,6,["brick","orange","deep","blue"][i%4])
        _r(u+1,v+2,10,1,"warm")
        if i<s.get("open_shops",0):
            var door:=u+1 if i%2 else u+9
            _r(door,v if i%2 else v+4,2,5,"path")
            _r(u+2,v+4,8,1,"path")
    _block(theatre-15,z-22,30,11,"brick","coral","warm")
    _r(theatre-8,z-24,16,7,"navy")
    _r(theatre-6,z-21,12,2,"warm")
    for r in range(13,0,-1):
        var key:="blue" if r>11 else ("shine" if r>8 else "glass")
        for j in range(-r,r+1):
            var half:=floori(sqrt(float(r*r-j*j)))
            _r(water-half,z+j,2*half+1,1,key)
    _r(water-1,z-6,3,13,"pearl")
    _r(water-6,z-1,13,3,"pearl")
    for sgn in [-1,1]:
        _r(x-3,z+sgn*9-3,6,6,"navy")
        _r(x-2,z+sgn*9-2,4,4,"warm")
    _r(x-1,z-8,3,17,"blue")
    _r(x,z-8,1,17,"shine")
    _r(water-11,z+int(s.south_gate),22,3,"blue")

func _mall(site:Dictionary):
    # Draw the profile from the same local dimensions as the walk collider.
    var corners:=PackedVector2Array()
    var data:Dictionary=site.data
    if data.has("quarter_circle"):
        var a:Dictionary=data.quarter_circle
        var start:float=a.x-a.radius
        corners.append_array([Vector2(start,-a.back),Vector2(a.right,-a.back),
            Vector2(a.right,a.z+a.radius),Vector2(a.x,a.z+a.radius)])
        for k in range(1,13):
            var rad:=k*PI/24.
            corners.append(Vector2(a.x-sin(rad)*a.radius,a.z+cos(rad)*a.radius))
    elif data.has("profile"):
        var q:Dictionary=data.profile
        corners.append(Vector2(q.start,-Map.profile_depths(q,q.start).y))
        for x in range(int(q.start),int(q.end)+1,2):
            corners.append(Vector2(x,-Map.profile_depths(q,x).x))
        corners.append(Vector2(q.end,-Map.profile_depths(q,q.end).y))
        var rear_points:Array=[]
        if q.has("rear_corner"):rear_points.append(q.rear_corner)
        for sample in q.get("rear_insets",[]):rear_points.append(sample[0])
        rear_points.sort()
        rear_points.reverse()
        for u in rear_points:
            corners.append(Vector2(u,-Map.profile_depths(q,u).y))
    else:
        for b in data.get("boxes",[]):
            var local:Vector3=site.transform*Vector3(b[0],0,b[2])
            _block(roundi(local.x-b[3]/2),roundi(local.z-b[5]/2),roundi(b[3]),roundi(b[5]),"blue","slate","glass")
        return
    var poly:=PackedVector2Array()
    for v in corners:
        var a:Vector3=site.transform*Vector3(v.x,0,v.y)
        poly.append(Vector2(a.x,a.z))
    var north:bool=site.entry.z<transport.center[1]
    _fill(poly,Vector2i(3,4),"shade")
    _fill(poly,Vector2i.ZERO,"ink")
    _fill(poly,Vector2i(0,-1),"blue" if north else "ochre")
    _fill(poly,Vector2i(0,-3),"glass" if north else "sand")
    _fill(poly,Vector2i(0,-5),"ink")
    _fill(poly,Vector2i(0,-6),"pearl")
    _fill(poly,Vector2i(0,-7),"roof" if north else "sand")
    var x:=roundi(site.entry.x)
    var z:=roundi(site.entry.z)
    if north:
        _block(x+18,z-106,21,33,"blue","glass","shine")
        for j in range(7):
            _r(x+19,z-103+j*4,19,1,"shine")
        for j in range(5):
            _block(x+48,z-103+j*7,8,6,"slate","roof","pearl")
        _block(x+7,z-44,43,29,"blue","glass","shine")
        _block(x+13,z-38,31,14,"blue","slate","shine")
        for i in range(7):
            _r(x+15+i*4,z-36,2,7,"glass")
            _r(x+15+i*4,z-36,2,1,"shine")
        for i in range(6):
            _r(x+9+i*7,z-12,3,1,"roofside")
        _r(x+5,z-8,39,2,"red")
        _r(x+5,z-8,39,1,"coral")
        _r(x+12,z-6,12,4,"blue")
        for i in range(3):_r(x+13+i*4,z-6,2,3,"shine")
        _block(x+47,z-50,13,19,"blue","roof","pearl")
        _block(x+47,z-29,13,13,"blue","roof","pearl")
        _r(x+63,z-54,2,46,"seam")
        _r(x+4,z-65,1,38,"pearl")
        for k in range(7): _pixel(x+3,z-65+k*5,"roofside")
        _r(x+53,z-61,7,4,"shade")
        _r(x+54,z-60,5,2,"pearl")
        _block(x+8,z-60,38,11,"slate","roof","pearl")
        # A staggered diamond curtain and a tiny sunset screen on the corner.
        _r(x+4,z-18,44,10,"pearl")
        for j in range(3):
            for i in range(10):
                var u:=x+8+j%2*2+i*4
                _r(u,z-16+3*j,1,2,"blue")
                _pixel(u+1,z-16+3*j,"glass")
        _r(x+4,z-9,44,1,"navy")
        _r(x+8,z-8,9,6,"blue")
        for k in range(4): _r(x+8+k*2,z-8,1,5,"shine")
        _r(x+2,z-21,12,15,"ink")
        _r(x+3,z-20,10,13,"brick")
        _r(x+3,z-17,10,9,"coral")
        _r(x+7,z-16,5,4,"warm")
        _r(x+8,z-17,3,6,"warm")
        for n in range(10):
            var h:=2+absi(4-n)/2
            _r(x+3+n,z-8-h,1,h,"navy")
        _r(x+3,z-10,8,1,"shine")
        for k in range(3):
            _r(x+30+k*5,z-23,4,3,"red")
            _r(x+30+k*5,z-23,4,1,"coral")
    else:
        # Compress the rooftop inset around the entrance to fit the street atlas.
        # Keep the two residential slabs and the two office footprints distinct.
        for tower in data.get("towers",[]):
            var frame:Transform3D=site.transform*Map.tower_transform(tower,data.profile.height)
            var span:Vector3=frame.basis.x.abs()*float(tower.size[0])+frame.basis.z.abs()*float(tower.size[1])
            var offset:Vector3=frame.origin-site.entry
            var w:=maxi(11,roundi(span.x*.41))
            var d:=maxi(8,roundi(span.z*.19))
            var u:=x+roundi(offset.x*.48-w*.5)+7
            var v:=z+roundi(offset.z*.153-d*.5)+7
            var housing:bool=tower.use=="apartment"
            _r(u+2,v+4,w,d+4,"ochre")
            _r(u,v,w,d+6,"ink")
            _r(u+1,v+1,w-2,d+4,"blue" if housing else "slate")
            _r(u+1,v+1,w-2,d-2,"glass")
            _r(u+1,v+1,w-2,1,"shine")
            _r(u+1,v+1,1,d-2,"shine")
            _r(u+3,v+3,w-6,d-6,"blue")
            _r(u+4,v+4,w-8,3,"slate")
            _r(u+4,v+d-6,w-8,2,"roof")
            for k in range(3):
                _r(u+1,v+d+k*2,w-2,1,"pearl" if housing else "glass")
                if night:_r(u+2+k*2,v+d+k*2,2,1,"warm")
        _r(x+3,z-4,37,3,"navy")
        _r(x+4,z-4,35,1,"warm")
        for k in range(4):_r(x+22+k*4,z-7,3,5,["brick","deep","orange","blue"][k])
        _r(x+6,z-2,10,5,"blue")
        for k in range(5):_r(x+6+2*k,z-2,1,4,"shine")
        _r(x+5,z+2,12,1,"red")
        _r(x+2,z-11,10,7,"navy")
        _r(x+3,z-10,8,5,"blue")
        _r(x+7,z-9,3,3,"warm")
        _r(x+3,z-6,6,1,"shine")
        _r(x-5,z+15,1,23,"pearl")
        for i in range(7):_pixel(x-7,z+17+3*i,"ochre")

    if data.get("profile",{}).has("arcade"):
        var room:Dictionary=data.profile.arcade
        var tr:Transform3D=site.transform
        _local_rect(tr,[-room.half_width,-room.depth,room.half_width,-3,"ink"])
        _local_rect(tr,[-room.half_width+1,-room.depth+1,-3,-4,"deep"])
        _local_rect(tr,[3,-room.depth+1,room.half_width-1,-4,"brick"])
        _local_rect(tr,[-3,-room.depth+1,3,2,"path"])
        _local_rect(tr,[-8,-11,8,-9,"path"])
    if data.has("court"):
        _court(site.transform,data.court)

func _court(tr:Transform3D,c:Dictionary):
    var w:float=c.size[0]*.5
    var d:float=c.size[1]*.5
    var local:=tr.translated_local(Vector3(c.center[0],0,c.center[1]))
    for strip in [[-w,-d,w,d,"ink"],[-w+1,-d+1,w-1,d-1,"shade"],
            [-w+3,-d+3,w-3,d-3,"rim"],[-8,-3,-2,3,"ochre"],[-6,-2,-4,2,"warm"]]:
        _local_rect(local,strip)
    for x in c.lane_x:
        _local_rect(local,[x-1,d-c.run,x+1,d+1,"navy"])
        for i in range(0,int(c.run),3):
            _local_rect(local,[x-.9,d-i,x+.9,d-i+1,"shine"])

func _local_rect(tr:Transform3D,r:Array):
    var corners:=PackedVector2Array()
    for p in [[r[0],r[1]],[r[2],r[1]],[r[2],r[3]],[r[0],r[3]]]:
        var v:=tr*Vector3(p[0],0,p[1])
        corners.append(Vector2(v.x,v.z))
    _fill(corners,Vector2i.ZERO,r[4])

func _fill(poly:PackedVector2Array,delta:Vector2i,key:String):
    var bounds:=Rect2(poly[0],Vector2.ZERO)
    for p in poly:bounds=bounds.expand(p)
    for j in range(floori(bounds.position.y),ceili(bounds.end.y)):
        var cuts: Array[float]=[]
        var y:=j+.5
        for n in range(poly.size()):
            var a:=poly[n]
            var b:=poly[(n+1)%poly.size()]
            if (a.y>y)!=(b.y>y):cuts.append(a.x+(y-a.y)*(b.x-a.x)/(b.y-a.y))
        cuts.sort()
        for n in range(0,cuts.size()-1,2):
            _r(roundi(cuts[n])+delta.x,j+delta.y,roundi(cuts[n+1])-roundi(cuts[n]),1,key)

func _tree(x:int,y:int,r:int):
    _r(x-r+2,y-1,r*2,3,"shadow")
    _r(x,y,1,r+2,"trunk")
    for j in range(-r,r+1):
        var k:=r if absi(j)<r else r-1
        _r(x-k,y+j,k*2+1,1,"edge")
        if j<r and k>0:_r(x-k+1,y+j,k*2-1,1,"leaf" if j<=0 else "deep")
    _r(x-r+1,y-1,r,1,"lawn")
    _pixel(x-1,y-r+1,"light")
    if r>2:_pixel(x+1,y+1,"leaf")

func _plantings():
    for t in DISTRICT.data.trees:
        var x:=roundi(t[0])
        var y:=roundi(t[1])
        var r:=clampi(roundi(t[2]*2.2),2,3)
        _tree(x,y,r)
    var hedge:Dictionary=street.south_hedges
    for i in range(int(hedge.count)):
        var z:=roundi(hedge.start+i*hedge.spacing)
        _r(roundi(hedge.x),z,2,5,"deep")
        _r(roundi(hedge.x),z,1,4,"lawn")
    for x in range(1,8):
        _tree(-103+x*3,74,2)

func _furniture():
    for bench in street.benches:
        _r(roundi(bench[0])-1,roundi(bench[1]),3 if bench[2]==0 else 1,3 if bench[2]!=0 else 1,"trunk")
    for item in [street.subway,transport.bus_stop.position]:
        var x:=roundi(item[0])
        var z:=roundi(item[1])
        _r(x-4,z-2,9,5,"navy")
        _r(x-3,z-2,7,3,"glass")
        _r(x-2,z-2,5,1,"shine")
    for post in street.poles:
        _r(roundi(post[0]),roundi(post[1])-1,1,2,"ink")
        _pixel(roundi(post[0]),roundi(post[1])-1,"warm")
    for i in range(0,120,12):
        _r(-39,52+i,4,7,"grass")
        _tree(-37,55+i,2)
    for b in [[-25,8],[-18,8],[-7,8]]:
        _r(b[0],b[1],5,1,"edge")
        for j in [0,2,4]:_pixel(b[0]+j,b[1],"coral" if j==2 else "light")
