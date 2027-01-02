extends Control
## Always-on north-up radar with an expanded neighbourhood view.
## Only the cached image region and moving symbols change during a walk.
signal destination_chosen(index:int)
const Atlas=preload("res://ui/pixel_district.gd")
const INK=Color("13263a")
const EDGE=Color("0a1827")
const CREAM=Color("fff2ce")
const PAPER=Color("fff9e6")
const SLATE=Color("91adc0")
const GOLD=Color("ffcb51")
const MINT=Color("79e6b9")
const RED=Color("ff654c")
const BLUE=Color("54efff")
const MINI=Vector2(252,210)
const BIG=Vector2(540,534)
const PIN=["...#####...","..#wwwww#..",".#wrrraaw#.","#wrrwwrraw#","#wrw##wrra#","#wrw##wrrd#","#wrrwwrrrd#",".#wrrrrrd#.","..#wrrrd#..","...#wrd#...","....#d#....",".....#....."]
const DONE=["..#####..",".#wwwww#.","#wgggggw#","#wgggg#w#","#w#gg##w#","#wg###gw#","#wgg#ggw#",".#wwwww#.","..#####.."]
const NORTH=["....w....","....w....","...wrw...","...wrw...","..wwrrw..","..wwrrw..",".wwwrrrw.",".ww..rrw.","w......rw"]
const RAIL=["..wwwww..",".wwwwwww.",".wbbgbbw.",".wbbgbbw.",".wwwwwww.",".wbwwwbw.",".wwwwwww.","..w...w..",".wwwwwww."]
const COACH=[".wwwwwww.","wwwwwwwww","wbbbbbbbw","wbbbbbbbw","wwwwwwwww","wbywwwybw","wwwwwwwww",".ww...ww."]
const SPAWN=["...######...","..#hhhhhh#..","..#hhhhhh#..","..#shshss#..","..#s#ss#s#..","..#ssssss#..","...#ssss#...","..#oooooo#..",".#ooottooo#.",".#soottoos#.",".#soottoos#.","..#bbbbbb#..","..#bb##bb#..","..#ww##ww#..","..####.####."]
const COMPASS=["w...w","ww..w","w.w.w","w..ww","w...w","w...w"]
var city
var journal
var font:Font
var heavy:Font
var position_3d:=Vector3.ZERO
var facing:=Vector2.UP
var walking:=false
var selected:=0:
    set(value):
        selected=value
        queue_redraw()
var expanded:=false:
    set(value):
        expanded=value
        _arrange()
var timer:=0.
var origin:=Vector2.ZERO
var zoom:=2.
var area:=Rect2()
var dark:=false
var day_map:Texture2D
var dusk_map:Texture2D
var traffic
var sprites:={}
var arrows:Array[Texture2D]=[]
var climate:Callable
var palette:={"#":INK,"w":PAPER,"r":RED,"a":Color("ff9774"),"d":Color("c64341"),"g":MINT,"b":Color("32669b"),"h":Color("482f39"),"s":Color("ffc089"),"o":Color("f06a36"),"t":Color("ffbe59"),"y":GOLD}
var start_override:Dictionary={}
var active_points:=PackedVector2Array()
var network:RefCounted
var compact_padding:=24.
var label_hits:Dictionary={}
var city_center:=Vector2.ZERO
var overview_center:=Vector2.ZERO

func setup(map_data,records,typeface:Font) -> void:
    city=map_data
    journal=records
    font=typeface
    heavy=font.duplicate()
    heavy.font_weight=730
    mouse_filter=Control.MOUSE_FILTER_STOP
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    var atlas:=Atlas.new()
    day_map=atlas.bake(city,false)
    dusk_map=atlas.bake(city,true)
    var c:Array=city.transport.center
    city_center=Vector2(c[0],c[1])
    var bounds:Array=city.config.get("walk_areas",[city.config.walk_bounds])[0]
    overview_center=Vector2((bounds[0]+bounds[2])*.5,(bounds[1]+bounds[3])*.5)
    network=preload("res://world/walk_routes.gd").new(city.config)
    for pair in city.config.walk_link:active_points.append(Vector2(pair[0],pair[1]))
    var art:={"pin":PIN,"check":DONE,"north":NORTH,"n":COMPASS,"spawn":SPAWN,"metro":RAIL,"bus":COACH}
    for key in art:sprites[key]=_sprite(art[key])
    for i in range(32):arrows.append(_arrow(i*TAU/32.))
    get_viewport().size_changed.connect(_arrange)
    _arrange()
    show()

func _sprite(rows:Array) -> Texture2D:
    var img:=Image.create(rows[0].length(),rows.size(),false,Image.FORMAT_RGBA8)
    img.fill(Color.TRANSPARENT)
    for y in range(rows.size()):
        for x in range(rows[y].length()):
            var v:String=rows[y][x]
            if palette.has(v):img.set_pixel(x,y,palette[v])
    return ImageTexture.create_from_image(img)

func _arrow(angle:float) -> Texture2D:
    var im:=Image.create(19,19,false,Image.FORMAT_RGBA8)
    im.fill(Color.TRANSPARENT)
    var form:=PackedVector2Array([Vector2(0,-7.6),Vector2(5.8,5.6),Vector2(0,3.2),Vector2(-5.8,5.6)])
    for y in range(19):
        for x in range(19):
            var v:=(Vector2(x,y)-Vector2(9,9)).rotated(-angle)
            var d:=100.
            for i in range(4):
                d=minf(d,v.distance_to(Geometry2D.get_closest_point_to_segment(v,form[i],form[(i+1)%4])))
            if Geometry2D.is_point_in_polygon(v,form):
                im.set_pixel(x,y,PAPER if d<1.36 else (BLUE if v.x<=0. else Color("17b6e1")))
            elif d<=1.1: im.set_pixel(x,y,EDGE)
    return ImageTexture.create_from_image(im)

func _arrange() -> void:
    if not is_inside_tree():return
    var vp:=get_viewport_rect().size
    if expanded:
        area=Rect2(Vector2(8,64),BIG)
        size=Vector2(BIG.x+16,BIG.y+151)
        position=Vector2(compact_padding,roundf((vp.y-size.y)*.47))
        var bounds:Array=city.config.get("walk_areas",[city.config.walk_bounds])[0]
        zoom=minf(3.,minf((BIG.x-42.)/(bounds[2]-bounds[0]),(BIG.y-42.)/(bounds[3]-bounds[1])))
    else:
        area=Rect2(Vector2(6,6),MINI)
        size=Vector2(MINI.x+12,MINI.y+51)
        position=Vector2(compact_padding,vp.y-size.y-compact_padding)
        zoom=1.75 if walking else 1.35
    queue_redraw()

func _gui_input(event:InputEvent) -> void:
    if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:return
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:return
    accept_event()
    if expanded:
        for index in label_hits:
            if label_hits[index].has_point(event.position):
                destination_chosen.emit(index)
                return
    toggle()

func toggle() -> void:
    expanded=not expanded
    show()

func update_location(eye:Vector3,dir:Vector3,on_foot:bool,dt:float) -> void:
    timer-=dt
    if timer>0: return
    timer=.033
    if on_foot!=walking and not expanded: zoom=1.75 if on_foot else 1.35
    walking=on_foot
    position_3d=eye
    var next:=Vector2(dir.x,dir.z)
    if next.length_squared()>.001:facing=next.normalized()
    if climate.is_valid():
        var t:float=climate.call()
        dark=t>(.48 if dark else .56)
    queue_redraw()

func _world_center() -> Vector2:
    var spot:Vector3=start_override.get("spawn",city.sites[selected].spawn)
    var focus:Vector2=Vector2(position_3d.x,position_3d.z) if walking else Vector2(spot.x,spot.z)
    if expanded:
        var half:=area.size/(zoom*2.)
        var max_x:float=Atlas.EXTENT.x-Atlas.OFFSET.x-half.x-1.
        return Vector2(clampf(focus.x-100.,overview_center.x,max_x),overview_center.y).round()
    if not walking and (city.sites[selected].data.has("plots") or not start_override.is_empty()):
        return focus.round()
    if walking: return (Vector2(position_3d.x,position_3d.z)*zoom).round()/zoom
    # Show the whole crossing and both destinations in an architectural view.
    return ((active_points[0]+active_points[-1])*.5).round() if active_points.size()>1 else city_center

func _point(p:Vector2) -> Vector2:
    return (area.get_center()+(p-origin)*zoom).round()

func _tile_rect(at:Vector2,extent:Vector2,col:Color,cut:=4.0) -> void:
    var p:=at.round()
    var s:=extent.round()
    var r:=minf(cut,minf(s.x,s.y)*.45)
    if r<1.:
        draw_rect(Rect2(p,s),col)
        return
    draw_rect(Rect2(p+Vector2(0,r),s-Vector2(0,r*2)),col)
    for i in range(2):
        var inset:=r if i==0 else floorf(r*.5)
        var dy:=i*r*.5
        draw_rect(Rect2(p+Vector2(inset,dy),Vector2(s.x-2*inset,r*.5)),col)
        draw_rect(Rect2(p+Vector2(inset,s.y-dy-r*.5),Vector2(s.x-2*inset,r*.5)),col)

func _stroke(a:Vector2,b:Vector2,width:float,tint:Color) -> void:
    draw_line(a.round(),b.round(),tint,width,false)

func _text(text:String,at:Vector2,px:int,col:Color,strong:=false) -> void:
    draw_string(heavy if strong else font,at.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _width(text:String,px:int,bold:=false) -> float:
    return ceilf((heavy if bold else font).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)

func _icon(id:String,at:Vector2,s:float=2.) -> void:
    var spr:Texture2D=sprites[id]
    draw_texture_rect(spr,Rect2(at.round(),spr.get_size()*s),false)

func _keycap(t:String,x:float,y:float) -> void:
    _tile_rect(Vector2(x,y),Vector2(24,22),Color("7196a4"),3.)
    _tile_rect(Vector2(x+1,y+1),Vector2(22,19),Color("2b4558"),2.)
    _text(t,Vector2(x+12-_width(t,13,true)/2,y+15),13,PAPER,true)

func _draw() -> void:
    if not city or day_map==null or city.sites.is_empty():return
    origin=_world_center()
    label_hits.clear()
    var item:Dictionary=city.sites[selected]
    # The outline is stepped like an inventory slot. Single-pixel edge highlights
    # separate the map from asphalt at night without a large blurred shadow.
    _tile_rect(Vector2(2,5),size,Color("09182aa8"),10.)
    _tile_rect(Vector2.ZERO,size,EDGE,10.)
    _tile_rect(Vector2(2,2),size-Vector2(4,5),Color("5b7984"),8.)
    _tile_rect(Vector2(4,4),size-Vector2(8,10),INK,6.)
    _tile_rect(area.position-Vector2(2,2),area.size+Vector2(4,4),EDGE,5.)
    var source:=Rect2(origin+Vector2(Atlas.OFFSET)-area.size/(zoom*2.),area.size/zoom)
    draw_texture_rect_region(dusk_map if dark else day_map,area,source)
    _vehicles()
    _route()
    var extent:=area.size/zoom
    var nearby:Dictionary=city.grid.query(Rect2(origin-extent*.5,extent))
    if expanded:_street_labels(nearby)
    nearby[selected]=true # Keep the off-screen arrow for the chosen destination.
    _pins(nearby)
    _compass()
    if not walking:
        var spawn:Vector3=start_override.get("spawn",item.spawn)
        var start:=_point(Vector2(spawn.x,spawn.z))
        if area.grow(-18).has_point(start):
            _icon("spawn",start-Vector2(9,17),1.5)
    if walking:
        var where:=_point(Vector2(position_3d.x,position_3d.z))
        var facing_index:=posmod(roundi(Vector2.UP.angle_to(facing)*32./TAU),32)
        var k:=2. if expanded else 1.80
        var side:=roundf(19.*k)
        draw_texture_rect(arrows[facing_index],Rect2((where-Vector2.ONE*side*.5).round(),Vector2.ONE*side),false)
    _caption(item)

func _vehicles() -> void:
    if not is_instance_valid(traffic):return
    var inner:=area.grow(-8)
    for lane in traffic.lanes:
        for vehicle in lane.cars:
            if vehicle.id!="Bus" and (vehicle.uid%3!=0 or not expanded):continue
            var pos:Vector3=traffic.location(lane,vehicle.q)
            var pt:=_point(Vector2(pos.x,pos.z))
            if not inner.has_point(pt):continue
            var bus:bool=vehicle.id=="Bus"
            var body:=Vector2(11,5) if bus else Vector2(7,4)
            if lane.axis==1:body=Vector2(body.y,body.x)
            var p:=(pt-body*.5).round()
            var tint:=Color("89e0d6") if bus else (GOLD if vehicle.id=="Taxi" else Color("bbc8d2"))
            draw_rect(Rect2(p-Vector2.ONE,body+Vector2(2,2)),Color("324657"))
            draw_rect(Rect2(p,body),tint)
            draw_rect(Rect2(p+Vector2.ONE,body-Vector2(2,2)),Color("316877") if bus else Color("7e9db1"))

func _route() -> void:
    var site:Dictionary=city.sites[selected]
    var goal:=Vector2(site.entry.x,site.entry.z)
    # Unselected paths show the rest of the promenade and the full mall circuit.
    for line in network.lines:
        var previous:=_point(line[0])
        for i in range(1,line.size()):
            var current:=_point(line[i])
            var clipped:=_clip_segment(previous,current,area.grow(-3.))
            if clipped.size()==2:
                _stroke(clipped[0],clipped[1],4.,Color("215965"))
                _stroke(clipped[0],clipped[1],2.,MINT)
            previous=current
    var feet:=Vector2(position_3d.x,position_3d.z)
    var start:=feet
    if not walking:
        start=active_points[-1] if goal.distance_to(active_points[0])<3 or site.data.has("plots") else active_points[0]
    var waypoints:PackedVector2Array=network.to_destination(start,goal)
    var path:=PackedVector2Array()
    for point in waypoints:path.append(_point(point))
    if path.size()<2:return
    var frame:=area.grow(-3)
    for width in [8.,5.]:
        var tint:=Color("392e32") if width>5 else GOLD
        for j in range(path.size()-1):
            var a:=path[j]
            var b:=path[j+1]
            if a==b:continue
            if not frame.has_point(a) or not frame.has_point(b):
                var clipped:=_clip_segment(a,b,frame)
                if clipped.size()!=2:continue
                a=clipped[0]
                b=clipped[1]
            _stroke(a,b,width,tint)
            var radius:Vector2=Vector2.ONE*width*.5
            for p in [a,b]:draw_rect(Rect2((p-radius).round(),Vector2.ONE*width),tint)
    for i in range(1,path.size()):
        var run:Vector2=path[i]-path[i-1]
        if run.length()<31.:continue
        var along:=run.normalized()
        for j in range(1,1+int(run.length()/32.)):
            var p:Vector2=path[i-1]+run*float(j)/float(1+int(run.length()/32.))
            if not area.grow(-8).has_point(p):continue
            var cross:=along.orthogonal()
            for side in [-1.,1.]:
                _stroke(p+along*3.,p-along*2.+cross*3.*side,2.,INK)

func _clip_segment(start:Vector2,end:Vector2,frame:Rect2) -> PackedVector2Array:
    var a:=0.
    var b:=1.
    var d:=end-start
    for axis in [0,1]:
        if absf(d[axis])<.001:
            if start[axis]<frame.position[axis] or start[axis]>frame.end[axis]:return []
        else:
            var lo:float=(frame.position[axis]-start[axis])/d[axis]
            var hi:float=(frame.end[axis]-start[axis])/d[axis]
            a=maxf(a,minf(lo,hi))
            b=minf(b,maxf(lo,hi))
    if a>b:return []
    return [start+d*a,start+d*b]

func _pins(nearby:Dictionary) -> void:
    for i in nearby:
        var site:Dictionary=city.sites[i]
        var pt:=_point(Vector2(site.entry.x,site.entry.z))
        var visited:bool=journal.visited.has(site.id)
        var focus:bool=i==selected
        if not area.grow(-14).has_point(pt):
            if focus:_edge_marker(pt)
            continue
        var delta:=pt-_point(Vector2(position_3d.x,position_3d.z))
        var crowded:=walking and delta.length()<35.
        if focus:
            var tip:=pt
            if crowded:
                var player:=_point(Vector2(position_3d.x,position_3d.z))
                tip.x=player.x+(32. if delta.x>=0. else -32.)
                tip.y=player.y+clampf(delta.y,-18.,24.)
            tip.y=maxf(tip.y,area.position.y+24.)
            tip.x=clampf(tip.x,area.position.x+12.,area.end.x-12.)
            if not tip.is_equal_approx(pt):_stroke(pt,tip,2.,INK)
            _icon("pin",tip-Vector2(11,23))
        elif visited:
            _icon("check",pt-Vector2(9,9))
        else:
            _tile_rect(pt-Vector2(6,6),Vector2(12,12),INK,4.)
            _tile_rect(pt-Vector2(4,4),Vector2(8,8),CREAM,2.)
        if expanded:
            var name_width:=_width(site.name,18,true)
            var label_at:=pt+Vector2(68, -68 if pt.y<area.get_center().y else 9)
            var visited_text:="已到访" if visited else "未到访"
            var w:=maxf(name_width,53.)+22.
            label_at.x=clampf(label_at.x,area.position.x+3,area.end.x-w-4.)
            label_at.y=clampf(label_at.y,area.position.y+5.,area.end.y-56.)
            var player:=_point(Vector2(position_3d.x,position_3d.z))
            if walking and Rect2(label_at,Vector2(w,52)).grow(20).has_point(player):
                label_at.y=clampf(label_at.y+(-60. if pt.y<area.get_center().y else 60.),area.position.y+4.,area.end.y-56.)
            label_hits[i]=Rect2(label_at,Vector2(w,52))
            _tile_rect(label_at+Vector2(2,3),Vector2(w,52),Color("0a152356"),6.)
            _tile_rect(label_at,Vector2(w,52),INK,6.)
            _text(site.name,label_at+Vector2(11,22),18,PAPER,true)
            _text(visited_text,label_at+Vector2(11,42),14,MINT if visited else SLATE)
            if focus:_stroke(label_at+Vector2(0,7),label_at+Vector2(0,45),3.,GOLD)

func _edge_marker(to:Vector2) -> void:
    var c:=area.get_center()
    var d:=to-c
    var margin:=area.size*.5-Vector2(13,13)
    var amount:=minf(margin.x/maxf(.01,absf(d.x)),margin.y/maxf(.01,absf(d.y)))
    var pt:=(c+d*amount).round()
    if pt.x<area.position.x+44. and pt.y<area.position.y+55.:
        if absf(d.x)>absf(d.y):pt.y=area.position.y+56.
        else:pt.x=area.position.x+45.
    var dir:=d.normalized()
    var side:=dir.orthogonal()
    for r in [11.,8.]:
        var tip:Vector2=(pt+dir*r).round()
        var base:Vector2=pt-dir*r*.67
        draw_colored_polygon([tip,(base+side*r*.74).round(),(base-side*r*.74).round()],INK if r>10. else GOLD)

func _compass():
    var p:=area.position+Vector2(7,7)
    _tile_rect(p,Vector2(26,36),Color("13263ae8"),6.)
    _icon("n",p+Vector2(8,4))
    _icon("north",p+Vector2(4,16))

func _label(at:Vector2,text:String,tint:Color) -> void:
    var w:=_width(text,14,true)+14
    var top:=(at-Vector2(w*.5,11)).round()
    var bounds:=Rect2(top,Vector2(w,22))
    if not area.grow(-4).encloses(bounds):return
    if walking and bounds.grow(16).has_point(_point(Vector2(position_3d.x,position_3d.z))):return
    _tile_rect(top,bounds.size,tint,4.)
    _text(text,top+Vector2(7,16),14,PAPER,true)

func _street_labels(nearby:Dictionary) -> void:
    var road_color:=Color("2a4159f0")
    var place_color:=Color("1e5868")
    var axis:=_point(city_center)
    _label(Vector2(area.end.x-96,axis.y),"中 山 西 路",road_color)
    if axis.x>area.position.x+14 and axis.x<area.end.x-14:
        var n:=Vector2(axis.x-12,area.position.y+27)
        _tile_rect(n,Vector2(24,86),road_color,4.)
        for j in range(4):_text("中华大街"[j],n+Vector2(4,19+j*19),16,PAPER,true)
    var streets:Dictionary=city.config.street
    _label(_point(Vector2(streets.perimeter.liming[0],215)),"黎明街",road_color)
    _label(_point(Vector2(65,streets.perimeter.ziqiang[0])),"自 强 路",road_color)
    for index in nearby:
        var site:Dictionary=city.sites[index]
        if site.data.has("court"):
            var cp:Array=site.data.court.center
            var loc:Vector3=site.transform*Vector3(cp[0],0,cp[1])
            _label(_point(Vector2(loc.x,loc.z))+Vector2(-59,20),"下沉广场 B1",place_color)
        if site.data.has("plots"):
            for row in site.data.street.squares:
                if row[0]==0:continue
                var loc:Vector3=site.transform*Vector3(row[0],0,0)
                _label(_point(Vector2(loc.x,loc.z))+Vector2(0,32),row[1],place_color)
            var south:Vector3=site.transform*Vector3(site.data.street.water,0,site.data.street.south_gate)
            _label(_point(Vector2(south.x,south.z))+Vector2(42,0),"南门",place_color)
    for pair in [[streets.subway,"地铁 A 口","M"],[city.transport.bus_stop.position,"公交站","B"]]:
        var here:=_point(Vector2(pair[0][0],pair[0][1]))
        var tile:=Color("176393") if pair[2]=="M" else Color("19665a")
        var base:=here+Vector2(9,3 if pair[2]=="B" else -10)
        var width:=_width(pair[1],14,true)+35.
        var player:=_point(Vector2(position_3d.x,position_3d.z))
        if walking and Rect2(base,Vector2(width,22)).grow(19).has_point(player):continue
        if not area.grow(-4).encloses(Rect2(base,Vector2(width,22))):continue
        _tile_rect(base-Vector2.ONE,Vector2(width+2,24),INK,4.)
        _tile_rect(base,Vector2(width,22),tile,4.)
        _icon("metro" if pair[2]=="M" else "bus",base+Vector2(5,4),1.52)
        _text(pair[1],base+Vector2(25,16),14,PAPER,true)

func _caption(site:Dictionary) -> void:
    var straight:=Vector2(position_3d.x-site.entry.x,position_3d.z-site.entry.z).length()
    var done:bool=journal.visited.has(site.id)
    var y:=area.end.y
    if expanded:
        _text("中山西路 · 民族路",Vector2(22,41),23,PAPER,true)
        var count:=0
        for loc in city.sites:
            if journal.visited.has(loc.id):count+=1
        var stats:="到访  %d / %d"%[count,city.sites.size()]
        _text(stats,Vector2(size.x-_width(stats,17,true)-24,40),17,MINT,true)
        _icon("check" if done else "pin",Vector2(21,y+9))
        _text(site.data.get("map_name",site.name),Vector2(53,y+29),20,PAPER,true)
        var status:="直线 %d 米"%roundi(straight) if walking else "按 F 从这里步行"
        _text(status,Vector2(size.x-23-_width(status,17),y+28),17,CREAM)
        _keycap("N",21,y+44)
        _text("切换目的地",Vector2(54,y+61),15,SLATE)
        _keycap("M",size.x-100,y+44)
        _text("收起",Vector2(size.x-65,y+61),15,SLATE)
    else:
        _icon("check" if done else "pin",Vector2(12,y+9),1.5)
        var caption:String=site.data.get("map_name",site.name)
        if walking and position_3d.y < -1.:caption="下沉广场 B1"
        _text(caption,Vector2(37,y+27),16 if caption.length()>4 else 18,PAPER,true)
        var tail:="直线 %.1f 公里"%(straight/1000.) if straight>=1000 else "直线 %d 米"%maxi(0,roundi(straight))
        if not walking:tail=("民族路" if site.data.has("plots") else "中山西路")
        var tail_size:=13 if _width(tail,15,true)>80 else 15
        _text(tail,Vector2(size.x-47-_width(tail,tail_size,true),y+26),tail_size,GOLD if walking else SLATE,true)
        _keycap("M",size.x-37,y+8)
