extends RefCounted
## Simulation only. No scene tree, render resources or camera dependencies.
## q is signed travel along one straight-through lane, measured from the junction.
const Grid = preload("res://world/spatial_grid.gd")
const WALK_RANGE := 320.
const REMOTE_STEP := 0.1
var path_grid := Grid.new()
var active_walkers := []
var crossers := []
var last_focus := Vector2.INF
var elapsed := 0.
var junction_debt := 0.
var center: Vector3
var length: float
var green: float
var amber: float
var half_cycle: float
var stop: float
var min_gap: float
var road_half_width: float
var station: Dictionary
var clock: float
var lanes := []
var walkers := []
var car_count := 0
var shirts: Array
var styles: Array
var waiting_for_clearance := false
var stop_q: float

func _init(config: Dictionary) -> void:
    center=Vector3(config.center[0],0,config.center[1])
    length=config.loop_length
    green=config.signal.green
    amber=config.signal.amber
    half_cycle=green+amber+float(config.signal.clearance)
    clock=config.signal.offset
    stop=-config.stop_distance
    road_half_width=config.road_half_width
    min_gap=config.min_gap
    shirts=config.shirts
    styles=config.pedestrian_styles
    station=config.bus_stop
    var coord:float=station.position[int(station.axis)]
    stop_q=(coord-(center.x if station.axis==0 else center.z))*station.direction
    var quantity:=int(config.vehicles_per_lane)
    for approach in config.approaches:
        var axis:=int(approach.axis)
        var direction:=float(approach.direction)
        for index in range(approach.centers.size()):
            var bearing:float=(PI*.5 if axis==0 else 0.)+(PI if direction<0. else 0.)
            var lane:={"axis":axis,"dir":direction,"offset":float(approach.centers[index])*direction,
                "speed":float(approach.speeds[index]),"cars":[],"bearing":bearing,
                "ahead":Vector3(sin(bearing),0,cos(bearing))}
            var n:=lanes.size()
            for j in range(quantity):
                var type:="Sedan"
                if (j+2*n)%5==1: type="Van"
                if (j+3*n)%6==0: type="Taxi"
                if index==approach.centers.size()-1 and (j==(3 if axis==0 else 1) or j==quantity-1):
                    type="Bus"
                var half_length:=float(config.vehicle_models[type].length)*.5
                var q:float=-length*.5+length*(j+.29+float((n*13)%26)/48.)/quantity
                if quantity==7 and axis==1 and j in [1,2,3]:
                    q=stop-half_length-(3-j)*10.
                if quantity==7 and axis==0 and j==3:
                    q=-8.+(n%3)*12.+(4. if direction<0 else 0.)
                var queued:bool=axis==1 and q<0
                lane.cars.append({"uid":car_count,"id":type,"q":q,"v":0. if queued else lane.speed,
                    "half":half_length,"coat":Color(config.coats[(n+j*3)%config.coats.size()]).srgb_to_linear(),
                    "dwell":0.,"visited":false,"brake":queued})
                car_count+=1
            lanes.append(lane)
    for r in config.crossings:
        _route(Vector3(r[0],0,r[1]),Vector3(r[2],0,r[3]),int(r[4]),int(r[5]))
    for r in config.sidewalks:
        var height:float=r[5] if r.size()>5 else 0.
        _route(Vector3(r[0],height,r[1]),Vector3(r[2],height,r[3]),int(r[4]))
    for stop_at in config.get("customers",[]):
        _route(stop_at.start,stop_at.counter,1,-3)
        var guest:Dictionary=walkers.back()
        guest.visit=stop_at
        guest.id=stop_at.style
        guest.pace=1.08+.08*(guest.uid%4)
        _browse(guest)
    for i in range(int(station.queue)):
        var pt:=Vector3(station.position[0]-2.65+1.21*i,0,station.position[1]-1.17+.12*(i%2))
        _route(pt,pt+Vector3(.01,0,-.01),1)
        walkers.back().axis=-2
        walkers.back().t=0.
        walkers.back().moving=false
    active_walkers=walkers

func _route(a:Vector3,b:Vector3,n:int,axis:int=-1) -> void:
    for i in range(n):
        var id:=walkers.size()
        # Rotate each group so a given outfit can wear every shirt colour.
        var group:=floori(float(id)/styles.size())
        var style:String=styles[(id+group*3)%styles.size()]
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
        var bounds:=Rect2(Grid.planar(start),Vector2.ZERO).expand(Grid.planar(finish))
        path_grid.insert(bounds,id)
        walkers.append({"uid":id,"id":style,"bounds":bounds,"distance":start.distance_to(finish),
            "last_update":0.,"a":start,"b":finish,"t":progress,"axis":axis,
            "pace":pace,"wait":float(i)*.46 if crossing else 0.,"step":float(i),
            "moving":not crossing,"sidestep":Vector3.ZERO,"tint":Color(shirts[(id*3+1)%shirts.size()]).srgb_to_linear(),
            "size":.84+float((id*11)%9)*.027,"face":0.,"line":i})
        if crossing: crossers.append(walkers.back())
    if axis==0:
        for j in range(n):
            var w=walkers[walkers.size()-n+j]
            w.t=maxf(0.,clock-w.wait)*w.pace/w.a.distance_to(w.b)
            w.wait=0.
            w.moving=true

func location(lane, q:float) -> Vector3:
    var along:float=q*lane.dir
    return center+(Vector3(along,0,lane.offset) if lane.axis==0 else Vector3(-lane.offset,0,along))

func phase(axis:int) -> int:
    var p:=fposmod(clock+axis*half_cycle,2.*half_cycle)
    return 2 if p<green else (1 if p<green+amber else 0)


func _occupied(axis:int) -> bool:
    # A driver can be stopped after passing the line. Hold both directions
    # red until the rear bumper has cleared the opposite pedestrian crossing.
    for lane in lanes:
        if lane.axis!=axis: continue
        for car in lane.cars:
            if car.q+car.half>stop+.001 and car.q-car.half < -stop-.8:
                return true
    for person in crossers:
        if person.axis==axis and person.t>.04 and person.t<.96:
            return true
    return false

## Optional spatial interest. Standalone simulations default to the full population.
func focus(at:Vector3) -> void:
    var point:=Grid.planar(at)
    if last_focus.distance_squared_to(point)<=36.:return
    last_focus=point
    active_walkers=[]
    for i in path_grid.query(Rect2(point,Vector2.ZERO).grow(WALK_RANGE)):
        var person:Dictionary=walkers[i]
        if Grid.distance_sq(person.bounds,point)>WALK_RANGE*WALK_RANGE:continue
        if person.axis==-1 and person.last_update<elapsed:
            _resume_walk(person,elapsed-person.last_update)
        if person.axis==-3:_browse(person)
        active_walkers.append(person)

## Use absolute time for both local play and resuming a distant counter.
## While waiting, a customer faces the counter until the return trip starts.
func _browse(person: Dictionary) -> void:
    var visit: Dictionary = person.visit
    var duration: float = person.distance / person.pace
    var cycle: float = duration*2. + visit.pause + 1.6
    var phase := fposmod(elapsed+visit.offset,cycle)
    var returning: bool = phase >= duration+visit.pause
    var t: float = phase-(duration+visit.pause) if returning else phase
    person.a=visit.counter if returning else visit.start
    person.b=visit.start if returning else visit.counter
    person.moving=t<duration
    person.t=minf(t/duration,1.)
    person.step=fposmod(minf(t,duration)*person.pace*5.45/person.size,TAU)
    person.last_update=elapsed

## Skip whole return trips, including the wait at each end. Crossing clearance
## always uses live pedestrians and never takes this shortcut.
func _resume_walk(person:Dictionary,seconds:float) -> void:
    var duration:float=person.distance/person.pace
    var pause:float=1.8+person.line*.47
    var leg:=duration+pause
    var progress:float=fposmod(seconds+person.t*duration-maxf(0.,person.wait),leg*2.)
    if progress>=leg:
        _reverse(person)
        progress-=leg
    person.t=minf(1.,progress/duration)
    person.wait=0.
    person.moving=progress<duration
    if not person.moving:
        _reverse(person)
        person.t=0.
        person.wait=leg-progress
    person.last_update=elapsed

func _reverse(person:Dictionary) -> void:
    var old:Vector3=person.a
    person.a=person.b
    person.b=old

func advance(dt:float,observer:=Vector3(0,-500,0),remote:=false) -> void:
    elapsed+=dt
    junction_debt+=dt
    if not remote or junction_debt>=REMOTE_STEP-.000001:
        _step_junction(junction_debt,observer)
        junction_debt=0.
    for person in active_walkers:
        if person.axis==-1:
            _walk(person,dt)
            person.last_update=elapsed
        elif person.axis==-3:_browse(person)
        if absf(person.a.y-observer.y)<1.5 or person.sidestep!=Vector3.ZERO:
            _pass_player(person,observer,dt)

# Keep signal timing and longitudinal progress on the configured path.
# Move to one side of the approaching player, then ease back into the lane.
func _pass_player(person:Dictionary,player:Vector3,dt:float) -> void:
    var offset:Vector3=person.sidestep
    var gap:Vector3=person.a.lerp(person.b,person.t)-player
    var target:=Vector3.ZERO
    # Waiting crossers may make space along the curb but cannot advance
    # through a red light. Bus-stop queues stay in their marked spots.
    var can_yield:bool=person.moving or person.axis>=0
    if can_yield and absf(gap.y)<1.5 and gap.length_squared()<12.25:
        var along:Vector3=(person.b-person.a).normalized()
        var lateral:=Vector3.UP.cross(along)
        var side:=gap.dot(lateral)
        var sign_side:=signf(side)
        if absf(side)<.16 and offset.length_squared()>.0025:
            sign_side=signf(offset.dot(lateral))
        if sign_side==0.:sign_side=1.
        var weight:=1.-smoothstep(.65,3.4,absf(gap.dot(along)))
        target=lateral*sign_side*maxf(0.,.92-absf(side))*weight
    offset=offset.move_toward(target,dt*2.65)
    # A late turn or a newly spawned player may be inside the evasion arc.
    # Resolve that contact on the pedestrian side, never push the player uphill.
    if can_yield and absf(gap.y)<1.45:
        var separation:=Vector3(gap.x,0.,gap.z)+offset
        var clearance:float=.30+.30*person.size
        if separation.length_squared()<clearance*clearance:
            var normal:=separation.normalized() if separation.length_squared()>.00001 else Vector3.UP.cross((person.b-person.a).normalized())
            offset+=normal*(clearance-separation.length())
    person.sidestep=offset

func _step_junction(dt:float,observer:Vector3) -> void:
    var outgoing:=int(clock>=half_cycle)
    var next:=fposmod(clock+dt,2.*half_cycle)
    waiting_for_clearance=outgoing!=int(next>=half_cycle) and _occupied(outgoing)
    if not waiting_for_clearance: clock=next
    for lane in lanes: _step_lane(lane,dt,observer)
    for person in crossers: _walk(person,dt)

func _step_lane(lane,dt:float,observer:Vector3) -> void:
    var cars:Array=lane.cars
    var light := phase(lane.axis)
    var ahead:Vector3=lane.ahead
    for j in range(cars.size()):
        var car=cars[j]
        var lead=cars[(j+1)%cars.size()]
        var gap:float=fposmod(lead.q-car.q,length)-car.half-lead.half-min_gap
        var stop_dist:float=stop-car.half-car.q
        var can_brake:bool=stop_dist>car.v*car.v/10.+.3
        if stop_dist>=-.0001 and (light==0 or (light==1 and (can_brake or car.v<1.))):
            gap=minf(gap,stop_dist)
        var pos:=location(lane,car.q)
        var relative:=observer-pos
        var in_front:=relative.dot(ahead)
        var lateral:=absf(relative.x*ahead.z-relative.z*ahead.x)
        var obstructed:=absf(relative.y)<3.1 and in_front>0. and lateral<1.75
        if obstructed:
            gap=minf(gap,in_front-car.half-1.25)
        # Check exit space before entering. A moving leader is accounted for by
        # headway. A stopped queue or player needs a full vehicle beyond the exit.
        if stop_dist>=-.001:
            var required:float=-stop+car.half*2.+min_gap
            var end_of_queue:float=car.q+car.half+gap
            if end_of_queue<required and (lead.v<.5 or obstructed):
                gap=minf(gap,stop_dist)
        # Stop and open a boarding interval at the shelter, beyond the junction.
        if car.id=="Bus" and lane.axis==station.axis and lane.dir==station.direction and not car.visited:
            var to_stop:float=stop_q-car.q
            if to_stop>=-.01:
                gap=minf(gap,to_stop)
                if to_stop<.10:
                    car.dwell+=dt
                    if car.dwell>station.seconds: car.visited=true
        var target:=minf(lane.speed,sqrt(7.4*maxf(0.,gap)))
        var previous_speed:float=car.v
        var hard_brake:bool=target<car.v-.12 or target<.05
        car.v=move_toward(car.v,target,dt*(4.6 if hard_brake else 2.85))
        var step:=minf(maxf(0.,gap),car.v*dt)
        car.q+=step
        if step==0. and dt>0.: car.v=0.
        # The controller alternates between two deceleration rates on approach.
        # Keep the lamps on through both, including the stationary dwell.
        if dt>0.:car.brake=car.v<previous_speed-.0001 or car.v<.05
        if car.q>length*.5:
            car.q-=length
            car.visited=false
            car.dwell=0.

func _walk(person:Dictionary,dt:float) -> void:
    if person.wait>0.:
        person.moving=false
        person.wait-=dt
    elif person.axis>=0 and person.t==0. and not person.moving:
        var p:=fposmod(clock+person.axis*half_cycle,2.*half_cycle)
        if p>=person.line*.42 and p<4.: person.moving=true
    else: person.moving=true
    if person.moving:
        person.t=minf(1.,person.t+dt*person.pace/person.distance)
        person.step=fposmod(person.step+dt*person.pace*5.45/person.size,TAU)
        if person.t>=1.:
            _reverse(person)
            person.t=0.
            person.moving=false
            person.wait=1.8+person.line*.47
