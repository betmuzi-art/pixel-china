extends Control
## North-up neighbourhood plan. Scale is in world metres, screen Y follows +Z.
var city
var journal
var font:Font
var position_3d:=Vector3.ZERO
var facing:=Vector2.UP
var walking:=false
var selected:=0
var timer:=0.
const IVORY:=Color("f8f4e8")
const INK:=Color("142739")
const MUTED:=Color("a1b8c7")
const GOLD:=Color("ffcb75")
const MINT:=Color("68e4c0")
const CENTER:=Vector2(159,174)

func setup(map_data,records,typeface:Font) -> void:
    city=map_data
    journal=records
    font=typeface
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    position=Vector2(26,26)
    size=Vector2(362,392)
    hide()

func update_location(eye:Vector3,dir:Vector3,on_foot:bool,dt:float) -> void:
    if not visible:return
    timer-=dt
    if timer>0:return
    timer=.05
    walking=on_foot
    position_3d=eye
    facing=Vector2(dir.x,dir.z).normalized()
    queue_redraw()

func _point(p:Vector2) -> Vector2:
    var c:Array=city.transport.center
    return CENTER+(p-Vector2(c[0]+12,c[1]))*2.58

func _rect(pos:Vector2,s:Vector2,tint:Color,radius:=8.) -> void:
    var panel:=StyleBoxFlat.new()
    panel.bg_color=tint
    panel.set_corner_radius_all(int(radius))
    draw_style_box(panel,Rect2(pos,s))

func _text(txt:String,pt:Vector2,px:int,color:Color) -> void:
    draw_string(font,pt,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw() -> void:
    if not city:return
    _rect(Vector2.ZERO,size,Color("0c1b2df5"),16)
    _text("中山西路",Vector2(19,34),21,IVORY)
    var count:=0
    for site in city.sites:
        if journal.visited.has(site.id):count+=1
    _text("到访  %d / %d"%[count,city.sites.size()],Vector2(246,33),16,MINT)
    _rect(Vector2(16,52),Vector2(330,245),Color("233c4b"))
    var c:Array=city.transport.center
    var axis:=_point(Vector2(c[0],c[1]))
    var w:float=city.transport.road_half_width*2.58
    # Local silhouettes align the two entrance pins with their side of the road.
    _rect(Vector2(191,61),Vector2(144,66),Color("2f5261"),7)
    _rect(Vector2(199,221),Vector2(136,66),Color("2f5261"),7)
    var road:=Color("455c6a")
    draw_rect(Rect2(16,axis.y-w,330,2*w),road)
    draw_rect(Rect2(axis.x-w,52,2*w,245),road)
    draw_dashed_line(Vector2(19,axis.y),Vector2(344,axis.y),Color("96a0a2"),1.1,6.)
    draw_dashed_line(Vector2(axis.x,53),Vector2(axis.x,296),Color("96a0a2"),1.1,6.)
    for row in city.transport.crossings:
        draw_dashed_line(_point(Vector2(row[0],row[1])),_point(Vector2(row[2],row[3])),Color("bac6bf"),9.,3.)
    _text("北",Vector2(32,83),16,MUTED)
    draw_line(Vector2(40,95),Vector2(40,118),IVORY,1.7)
    draw_colored_polygon(PackedVector2Array([Vector2(40,89),Vector2(34,100),Vector2(46,100)]),IVORY)
    _text("中山西路",Vector2(235,167),14,IVORY)
    var route:=PackedVector2Array()
    for pair in city.config.walk_link:route.append(_point(Vector2(pair[0],pair[1])))
    draw_polyline(route,Color("172e39"),6.5,true)
    draw_polyline(route,GOLD,3.,true)
    for i in range(city.sites.size()):
        var site=city.sites[i]
        var pin:=_point(Vector2(site.entry.x,site.entry.z))
        var found:bool=journal.visited.has(site.id)
        var tint:=MINT if found else GOLD
        var pos:=Vector2(242,70 if pin.y<axis.y else 229)
        _rect(pos,Vector2(92,49),INK)
        _text(site.name,pos+Vector2(9,20),16,IVORY)
        _text("已到访" if found else "未到访",pos+Vector2(9,39),13,tint)
        draw_circle(pin,9,INK)
        draw_circle(pin,6,tint)
        if i==selected:draw_arc(pin,11,0,TAU,30,tint,1.5,true)
    if walking:
        var pt:=_point(Vector2(position_3d.x,position_3d.z))
        var border:=Rect2(26,62,310,224)
        pt=pt.clamp(border.position,border.end)
        draw_circle(pt,8,Color("0c253d"))
        draw_circle(pt,5,IVORY)
        var side:=facing.orthogonal()*4.
        draw_colored_polygon(PackedVector2Array([pt+facing*16.,pt+facing*7.+side,pt+facing*7.-side]),IVORY)
    var item=city.sites[selected]
    var dist:=Vector2(position_3d.x-item.entry.x,position_3d.z-item.entry.z).length()
    var suffix:="  ·  直线 %d 米"%roundi(dist) if walking else "  ·  按 F 步行"
    _text(item.name+suffix,Vector2(19,330),18,IVORY)
    _text("N  切换目的地       M  收起地图",Vector2(19,366),15,MUTED)
