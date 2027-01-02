extends Node3D
## Batches and nearby collision proxies. Simulation is independent of the camera.
const DETAIL_RANGE := 36.0
const VEHICLE_DETAIL_RANGE := 48.0
const ROAD_Y := -.15
const PERSON_RANGE := 8.0
const PERSON_LAYER := 4
const TrafficModel=preload("res://systems/traffic_model.gd")
var model: TrafficModel
var district
var observer: Callable
var camera: Camera3D
var paints := {}
var counters := {}
var vehicles:Dictionary
var avatar: MultiMesh
var contact := MultiMesh.new()
var foot_shades := MultiMesh.new()
var beams := ShaderMaterial.new()
var engine_count := 0
var collider_pool: Array[StaticBody3D] = []
var active_proxies := {}
var free_proxies: Array[StaticBody3D] = []
var moving := true
var vehicle_near := 0
var pedestrian_proxies:={}
var free_pedestrians:Array[StaticBody3D]=[]
var lanes: Array:
    get: return model.lanes
var walkers: Array:
    get: return model.walkers
var phase_ew: int:
    get: return model.phase(0)
var phase_ns: int:
    get: return model.phase(1)
var LENGTH: float:
    get: return model.length
var STOP: float:
    get: return model.stop

func setup(instances,lens:Camera3D,materials,config:Dictionary) -> void:
    district=instances
    camera=lens
    model=TrafficModel.new(config)
    for kind in ["SignalEW","SignalNS","WalkEW","WalkNS"]: paints[kind]=materials.get_paint(kind)
    vehicles=config.vehicle_models
    for kind in vehicles:
        for id in [kind,kind+"Far",kind+"Glass"]:
            district.batch(id,model.car_count,"VehicleGlass" if id.ends_with("Glass") else "Kit")
            counters[id]=0
        district.get_node(kind+"Glass").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    district.batch("Wheel",model.car_count*4)
    counters.Wheel=0
    # A walker occupies one slot in either batch. Allocate by actual population.
    var counts:={}
    for person in model.walkers: counts[person.id]=counts.get(person.id,0)+1
    for style in counts:
        for id in [style,style+"Far"]:
            district.batch(id,counts[style],"Person")
            counters[id]=0
    avatar=district.batch("Player",1,"Hero")
    var shade := MultiMeshInstance3D.new()
    shade.name="CarLightPools"
    contact.transform_format=MultiMesh.TRANSFORM_3D
    contact.use_custom_data=true
    var patch:=PlaneMesh.new()
    patch.size=Vector2.ONE
    contact.mesh=patch
    contact.instance_count=model.car_count
    shade.multimesh=contact
    beams.shader=preload("res://shaders/contact.gdshader")
    shade.material_override=beams
    shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(shade)
    var footprints:=MultiMeshInstance3D.new()
    footprints.name="FootContact"
    foot_shades.transform_format=MultiMesh.TRANSFORM_3D
    foot_shades.mesh=patch
    foot_shades.instance_count=model.walkers.size()
    footprints.multimesh=foot_shades
    var ink:=ShaderMaterial.new()
    ink.shader=preload("res://shaders/foot_contact.gdshader")
    footprints.material_override=ink
    footprints.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(footprints)
    avatar.visible_instance_count=0

    for i in range(20): _grow_pool()
    advance(0.)

func _grow_pool() -> void:
    var block:=StaticBody3D.new()
    block.name="TrafficProxy%d"%collider_pool.size()
    block.collision_layer=0
    var shape:=CollisionShape3D.new()
    shape.shape=BoxShape3D.new()
    block.add_child(shape)
    add_child(block)
    collider_pool.append(block)
    free_proxies.append(block)

func _phase(axis:int) -> int:
    return model.phase(axis)

func _location(lane,q:float) -> Vector3:
    return model.location(lane,q)

func lighting(evening:float,wetness:float) -> void:
    beams.set_shader_parameter("night",evening)
    beams.set_shader_parameter("wet",wetness)

func _draw(id:String, tr:Transform3D, custom:Color) -> void:
    var slot:int=counters[id]
    var mm:MultiMesh=district.batches[id]
    mm.set_instance_transform(slot,tr)
    mm.set_instance_custom_data(slot,custom)
    counters[id]=slot+1

func _draw_vehicle(id:String,tr:Transform3D,coat:Color,distance_along:float,detail:bool) -> void:
    if not detail:
        _draw(id+"Far",tr,coat)
        return
    _draw(id,tr,coat)
    _draw(id+"Glass",tr,coat)
    # The unit wheel faces +X. Roll about the local axle on both sides.
    # Signed travel keeps the wheel still when the car stops.
    var spec:Dictionary=vehicles[id]
    var radius:float=spec.wheel_radius
    var roll:=Basis(Vector3.RIGHT,distance_along/radius).scaled(Vector3.ONE*radius)
    var other:=roll*Basis(Vector3.UP,PI)
    for axle in spec.axles:
        var center:=Vector3(spec.track*.5,ROAD_Y+radius,axle)
        _draw("Wheel",tr*Transform3D(roll,center),Color.WHITE)
        center.x=-center.x
        _draw("Wheel",tr*Transform3D(other,center),Color.WHITE)

func _render_lane(lane,player:Vector3,nearby:Dictionary) -> void:
    var bearing:float=lane.bearing
    var ahead:Vector3=lane.ahead
    for car in lane.cars:
        var pos:=model.location(lane,car.q) as Vector3
        if player.distance_squared_to(pos)<400.:
            nearby[car.uid]=[car,Transform3D(Basis(Vector3.UP,bearing),pos)]
        var distance_sq:=pos.distance_squared_to(camera.position)
        if distance_sq>206.*206.: continue
        var tr:=Transform3D(Basis(Vector3.UP,bearing),pos)
        var coat:Color=car.coat
        # The low bit is the brake light. The remaining bits identify the
        # vehicle on both licence plates, independent of batch order.
        coat.a=float(2*car.uid+int(car.brake))
        _draw_vehicle(car.id,tr,coat,car.q,distance_sq<VEHICLE_DETAIL_RANGE*VEHICLE_DETAIL_RANGE)
        if distance_sq<137.*137.:
            var bus_patch:bool=car.id=="Bus"
            var width:=5.7 if bus_patch else 4.8
            var length:=23. if bus_patch else 13.5
            var plane:=Basis(Vector3.UP,bearing).scaled_local(Vector3(width,1.,length))
            contact.set_instance_transform(engine_count,Transform3D(plane,pos+ahead*length*.207-Vector3.UP*.116))
            contact.set_instance_custom_data(engine_count,Color(1. if car.brake else 0.,0.,0.))
            engine_count+=1

func _sync_collisions(nearby:Dictionary) -> void:
    for uid in active_proxies.keys():
        if nearby.has(uid): continue
        var old:StaticBody3D=active_proxies[uid]
        old.collision_layer=0
        active_proxies.erase(uid)
        free_proxies.append(old)
    for uid in nearby:
        var car:Dictionary=nearby[uid][0]
        var tr:Transform3D=nearby[uid][1]
        if not active_proxies.has(uid):
            if free_proxies.is_empty(): _grow_pool()
            active_proxies[uid]=free_proxies.pop_back()
        var collider:StaticBody3D=active_proxies[uid]
        var spec:Dictionary=vehicles[car.id]
        var size:=Vector3(spec.width,spec.height,car.half*2)
        var shape:BoxShape3D=collider.get_child(0).shape
        if shape.size!=size: shape.size=size
        collider.transform=tr.translated(Vector3.UP*(size.y*.5+ROAD_Y))
        collider.collision_layer=2
    vehicle_near=active_proxies.size()

func _person_proxy(uid:int,scale_factor:float) -> StaticBody3D:
    if pedestrian_proxies.has(uid):return pedestrian_proxies[uid]
    var proxy:StaticBody3D
    if free_pedestrians.is_empty():
        proxy=StaticBody3D.new()
        proxy.collision_mask=0
        var hit:=CollisionShape3D.new()
        hit.shape=CapsuleShape3D.new()
        proxy.add_child(hit)
        add_child(proxy)
    else:
        proxy=free_pedestrians.pop_back()
    var capsule:CapsuleShape3D=proxy.get_child(0).shape
    capsule.height=1.80*scale_factor
    capsule.radius=.30*scale_factor
    proxy.collision_layer=PERSON_LAYER
    pedestrian_proxies[uid]=proxy
    return proxy

func _render_people(player:Vector3) -> void:
    var nearby:={}
    var shadows:=0
    for person in model.active_walkers:
        var dist:float=person.distance
        var dir:Vector3=(person.b-person.a).normalized()
        var at:Vector3=person.a.lerp(person.b,person.t)+person.sidestep
        if person.axis>=0:
            var toward_edge:float=minf(person.t,1.-person.t)*dist
            at.y=-.15*smoothstep(1.25,2.,toward_edge)
        if at.distance_squared_to(player)<PERSON_RANGE*PERSON_RANGE:
            var proxy:=_person_proxy(person.uid,person.size)
            proxy.position=at+Vector3.UP*(.90*person.size)
            nearby[person.uid]=true
        var coat:Color=person.tint
        coat.a=person.step if person.moving else -1.
        var id:String=person.id
        if camera.position.distance_squared_to(at)>DETAIL_RANGE*DETAIL_RANGE:
            id+="Far"
        else:
            var patch:=Basis.IDENTITY.scaled(Vector3(.91,1.,.71)*person.size)
            foot_shades.set_instance_transform(shadows,Transform3D(patch,at+Vector3.UP*.047))
            shadows+=1
        _draw(id,Transform3D(Basis(Vector3.UP,atan2(dir.x,dir.z)).scaled(Vector3.ONE*person.size),at),coat)

    foot_shades.visible_instance_count=shadows
    for uid in pedestrian_proxies.keys():
        if nearby.has(uid):continue
        var old:StaticBody3D=pedestrian_proxies[uid]
        old.collision_layer=0
        pedestrian_proxies.erase(uid)
        free_pedestrians.append(old)

func advance(dt:float) -> void:
    var player:Vector3=observer.call() if observer.is_valid() else Vector3(0,-500,0)
    model.focus(camera.position)
    # Beyond the entire lane loop plus drawing range, no vehicle can be seen.
    # The observer is checked separately so collisions never depend on the lens.
    var remote:=camera.position.distance_to(model.center)>model.length*.5+215. \
        and player.distance_to(model.center)>model.length*.5+30.
    model.advance(dt,player,remote)
    for kind in paints:
        var axis:=int(kind.ends_with("NS"))
        var current:=model.phase(axis)
        if kind.begins_with("Walk"):
            current=2 if fposmod(model.clock+axis*model.half_cycle,2.*model.half_cycle)<model.green-1. else 0
        paints[kind].set_shader_parameter("phase",current)
    for key in counters: counters[key]=0
    engine_count=0
    var nearby:={}
    if not remote:
        for lane in lanes: _render_lane(lane,player,nearby)
    _sync_collisions(nearby)
    contact.visible_instance_count=engine_count
    _render_people(player)
    for key in counters: district.batches[key].visible_instance_count=counters[key]

func _physics_process(dt:float) -> void:
    if moving: advance(dt)
