extends Node3D
## One physical crossroad. Distances are measured from the centre along each lane.
## Positive travel always runs from -LENGTH/2 to LENGTH/2.
const CENTER := Vector3(-59.,0,24.)
const LENGTH := 336.
const GREEN := 18.
const AMBER := 2.5
const HALF := 26.
const STOP := -20.8
const PALETTE := ["f1eee3","98bfc9","d14930","f9f3e6","2b445d","459f99","f0d89c","3a587b"]
const PEOPLE := ["db5036","fac15d","207b80","396c9c","edd3a6","983f60","f0e9dd","708d4f"]
var clock := 5.0
var lanes := []
var walkers := []
var plaza
var district
var counters := {}
var avatar: MultiMesh
var contact := MultiMesh.new()
var beams := ShaderMaterial.new()
var engine_count := 0
var collider_pool := []
var vehicle_near := 0
var phase_ew := 2
var phase_ns := 0
var moving := true

func setup(host) -> void:
    plaza = host
    district = host.district
    for id in ["Sedan","Van","Taxi","Bus","Walker","Courier","Shopper"]:
        district.batch(id,96)
        counters[id]=0
    avatar = district.batch("Walker",1,"Kit","Player")
    var shade := MultiMeshInstance3D.new()
    shade.name="CarLightPools"
    contact.transform_format=MultiMesh.TRANSFORM_3D
    contact.use_custom_data=true
    var patch:=PlaneMesh.new()
    patch.size=Vector2.ONE
    contact.mesh=patch
    contact.instance_count=84
    shade.multimesh=contact
    beams.shader=preload("res://shaders/contact.gdshader")
    shade.material_override=beams
    shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(shade)
    avatar.visible_instance_count=0
    for axis in [0,1]:
        for direction in [1.,-1.]:
            for index in range(3):
                var lane := {"axis":axis, "dir":direction,"offset":(2.+4.*index)*direction,
                    "speed":10.6-index*.98,"cars":[]}
                var n := lanes.size()
                for j in range(7):
                    var type := "Sedan"
                    if (j+2*n)%5==1: type="Van"
                    if (j+3*n)%6==0: type="Taxi"
                    if index==2 and (j==(3 if axis==0 else 1) or j==6): type="Bus"
                    var half_length:= 5.14 if type=="Bus" else 2.33
                    var q := -154.0+float(j)*48.+float((n*13)%26)
                    if axis==1 and j in [1,2,3]:
                        q=STOP-half_length-(3-j)*10.
                    if axis==0 and j==3: q=-8.+(n%3)*12.+(4. if direction<0 else 0.)
                    var car := {"id":type, "q":q, "v":0. if axis==1 and q<0 else lane.speed,
                        "half":half_length,"coat":Color(PALETTE[(n+j*3)%8]).srgb_to_linear(),
                        "dwell":0., "visited":false,"brake":false}
                    lane.cars.append(car)
                lanes.append(lane)
    _routes()
    for i in range(20):
        var block := StaticBody3D.new()
        block.name="TrafficProxy%d"%i
        block.collision_layer=2
        var shape:=CollisionShape3D.new()
        shape.shape=BoxShape3D.new()
        block.add_child(shape)
        add_child(block)
        block.position.y=-50
        collider_pool.append(block)
    advance(.0)

func _route(a:Vector3,b:Vector3,n:int,axis:int=-1) -> void:
    for i in range(n):
        var id:=walkers.size()
        var style:String=["Walker","Courier","Shopper","Walker","Shopper"][id%5]
        var pace:=1.58+.12*(id%4)
        var crossing := axis>=0
        var progress := (i+.42)/n
        if crossing: progress = 0.
        var rev := i%2==1
        if rev and not crossing: progress=1.-progress
        var side:=Vector3.ZERO
        if crossing:
            side = (Vector3.RIGHT if axis==1 else Vector3.BACK)*((i%5)-2)*.59
        if not crossing and n>1:
            side=Vector3.UP.cross((b-a).normalized())*(.37 if rev else -.37)
        var start:Vector3=(b if rev else a)+side
        var finish:Vector3=(a if rev else b)+side
        walkers.append({"id":style,"a":start,"b":finish,"t":progress,"axis":axis,
            "pace":pace,"wait":float(i)*.46 if crossing else 0.,"step":float(i),
            "moving":not crossing,"tint":Color(PEOPLE[(id*3+1)%8]).srgb_to_linear(),
            "size":.84+float((id*11)%9)*.027,"face":0.,"line":i})
    if axis==0:
        for j in range(n):
            var w=walkers[walkers.size()-n+j]
            w.t=maxf(0.,clock-w.wait)*w.pace/w.a.distance_to(w.b)
            w.wait=0.
            w.moving=true

func _routes() -> void:
    _route(Vector3(-42,0,38.7),Vector3(-42,0,9.25),5,1)
    _route(Vector3(-76,0,38.7),Vector3(-76,0,9.25),3,1)
    _route(Vector3(-73.7,0,41.1),Vector3(-44.3,0,41.1),4,0)
    _route(Vector3(-73.7,0,6.85),Vector3(-44.3,0,6.85),4,0)
    for route in [
        [-27,2.55,34,2.55,8],[-26,8.65,38,8.65,7],[-39,-37,-39,1.,5],
        [-43.55,-41,-43.55,4,5],[-34,.1,-25,1.1,3],
        [-33,39,6,39,5],[20,39,43,39,4],[-75.7,-43,-75.7,6,4]]:
        _route(Vector3(route[0],0,route[1]),Vector3(route[2],0,route[3]),route[4])
    # A small queue at the south-side bus stop.
    for i in range(4):
        var pt:=Vector3(12.35+1.21*i,0,38.83+.12*(i%2))
        _route(pt,pt+Vector3(.01,0,-.01),1)
        walkers.back().axis=-2
        walkers.back().t=0.

func _location(lane, q:float) -> Vector3:
    var along:float=q*lane.dir
    return CENTER+(Vector3(along,0,lane.offset) if lane.axis==0 else Vector3(-lane.offset,0,along))

func _phase(axis:int) -> int:
    var p:=fposmod(clock+axis*HALF,2.*HALF)
    return 2 if p<GREEN else (1 if p<GREEN+AMBER else 0)

func _draw(id:String, tr:Transform3D, custom:Color) -> void:
    var slot:int=counters[id]
    var mm:MultiMesh=district.batches[id]
    mm.set_instance_transform(slot,tr)
    mm.set_instance_custom_data(slot,custom)
    counters[id]=slot+1

func _step_lane(lane,dt:float,observer:Vector3) -> void:
    var cars:Array=lane.cars
    var light := _phase(lane.axis)
    var bearing:float=(PI*.5 if lane.axis==0 else 0.)+(PI if lane.dir<0. else 0.)
    var ahead := Vector3(sin(bearing),0,cos(bearing))
    for j in range(cars.size()):
        var car=cars[j]
        var lead=cars[(j+1)%cars.size()]
        var gap:float=fposmod(lead.q-car.q,LENGTH)-car.half-lead.half-1.65
        var stop_dist:float=STOP-car.half-car.q
        var can_brake:bool=stop_dist>car.v*car.v/10.+.3
        if stop_dist>=-.01 and (light==0 or (light==1 and can_brake)):
            gap=minf(gap,stop_dist)
        var pos:=_location(lane,car.q)
        var relative:=observer-pos
        var in_front:=relative.dot(ahead)
        var lateral:=absf(relative.x*ahead.z-relative.z*ahead.x)
        if absf(relative.y)<3.1 and in_front>0. and lateral<1.75:
            gap=minf(gap,in_front-car.half-1.25)
        # Stop and open a boarding interval at the shelter, beyond the junction.
        if car.id=="Bus" and lane.axis==0 and lane.dir>0. and not car.visited:
            var to_stop:float=74.-car.q
            if to_stop>=-.01:
                gap=minf(gap,to_stop)
                if to_stop<.10:
                    car.dwell+=dt
                    if car.dwell>4.: car.visited=true
        var target:=minf(lane.speed,sqrt(7.4*maxf(0.,gap)))
        car.brake=target<car.v-.12 or target<.05
        car.v=move_toward(car.v,target,dt*(4.6 if car.brake else 2.85))
        var step:=minf(maxf(0.,gap),car.v*dt)
        car.q+=step
        if step==0. and dt>0.: car.v=0.
        if car.q>LENGTH*.5:
            car.q-=LENGTH
            car.visited=false
            car.dwell=0.
        pos=_location(lane,car.q)
        if pos.distance_squared_to(plaza.cam.position)>206.*206.: continue
        var tr:=Transform3D(Basis(Vector3.UP,bearing),pos)
        var coat:Color=car.coat
        coat.a=1. if car.brake else 0.
        _draw(car.id,tr,coat)
        if pos.distance_squared_to(plaza.cam.position)<137.*137.:
            var bus_patch:bool=car.id=="Bus"
            var width:=5.7 if bus_patch else 4.8
            var length:=23. if bus_patch else 13.5
            var plane:=Basis(Vector3.UP,bearing).scaled_local(Vector3(width,1.,length))
            contact.set_instance_transform(engine_count,Transform3D(plane,pos+ahead*length*.207-Vector3.UP*.116))
            contact.set_instance_custom_data(engine_count,Color(1. if car.brake else 0.,0.,0.))
            engine_count+=1
        if observer.distance_squared_to(pos)<20.*20. and vehicle_near<collider_pool.size():
            var collider:StaticBody3D=collider_pool[vehicle_near]
            var bus:bool=car.id=="Bus"
            var size:=Vector3(2.56 if bus else 1.9,3.05 if bus else 1.55,car.half*2)
            var shape:BoxShape3D=collider.get_child(0).shape
            if shape.size!=size: shape.size=size
            collider.transform=tr.translated(Vector3.UP*(size.y*.5-.1))
            vehicle_near+=1

func _step_people(dt:float) -> void:
    for person in walkers:
        var dist:float=person.a.distance_to(person.b)
        if person.axis==-2:
            person.moving=false
        elif person.wait>0.:
            person.moving=false
            person.wait-=dt
        elif person.axis>=0 and person.t==0. and not person.moving:
            var p:=fposmod(clock+person.axis*HALF,2.*HALF)
            if p>=person.line*.42 and p<4.: person.moving=true
        else: person.moving=true
        var dir:Vector3=(person.b-person.a).normalized()
        if person.moving:
            person.t=minf(1.,person.t+dt*person.pace/dist)
            person.step+=dt*person.pace*5.45
            if person.t>=1.:
                var old:Vector3=person.a
                person.a=person.b
                person.b=old
                person.t=0.
                person.moving=false
                person.wait=1.8+person.line*.47
        var at:Vector3=person.a.lerp(person.b,person.t)
        if person.axis>=0:
            var toward_edge:float=minf(person.t,1.-person.t)*dist
            at.y=-.15*smoothstep(1.25,2.,toward_edge)
        var step:=sin(float(person.step)) if person.moving else 0.
        var coat:Color=person.tint
        coat.a=step*.48+.5
        at.y+=absf(step)*.034
        _draw(person.id,Transform3D(Basis(Vector3.UP,atan2(dir.x,dir.z)).scaled(Vector3.ONE*person.size),at),coat)

func advance(dt:float) -> void:
    clock=fposmod(clock+dt,HALF*2.)
    phase_ew=_phase(0)
    phase_ns=_phase(1)
    for kind in ["SignalEW","SignalNS","WalkEW","WalkNS"]:
        var axis:=int(kind.ends_with("NS"))
        var current:=_phase(axis)
        if kind.begins_with("Walk"):
            current=2 if fposmod(clock+axis*HALF,2.*HALF)<GREEN-1. else 0
        plaza.paint(kind).set_shader_parameter("phase",current)
    for key in counters: counters[key]=0
    var observer:=Vector3(0,-500,0)
    var tour=plaza.get_node_or_null("Tour")
    if tour!=null and tour.walking: observer=tour.body.position
    engine_count=0
    beams.set_shader_parameter("night",plaza.night_blend)
    beams.set_shader_parameter("wet",plaza.weather.wetness)
    vehicle_near=0
    for lane in lanes: _step_lane(lane,dt,observer)
    for i in range(vehicle_near,collider_pool.size()):
        if collider_pool[i].position.y> -40: collider_pool[i].position.y=-50
    contact.visible_instance_count=engine_count
    _step_people(dt)
    for key in counters:
        district.batches[key].visible_instance_count=counters[key]

func _physics_process(dt:float) -> void:
    if moving: advance(dt)
