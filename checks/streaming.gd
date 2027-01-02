extends SceneTree
## Check real unload/reload, the two interest positions, and suspended paths.
const City = preload("res://world/city_map.gd")
const Traffic = preload("res://systems/traffic_model.gd")
var failures := 0
var game: Node3D

func _initialize() -> void: call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _traffic() -> void:
    var near := Traffic.new(City.new().transport)
    var remote := Traffic.new(City.new().transport)
    var far := Vector3(1800,0,1800)
    remote.focus(far)
    check(remote.active_walkers.is_empty(), "Far sidewalk instances retained")
    for frame in range(600):
        near.advance(1./60.)
        remote.advance(1./60.,far,true)
    check(absf(remote.clock-near.clock)<.001, "Remote signal clock stopped")
    remote.focus(remote.center)
    near.focus(near.center)
    check(remote.active_walkers.size()==near.active_walkers.size(), "Missing pedestrians after return")
    check(remote.active_walkers.size()<near.walkers.size(), "Distant pedestrian street never culled")
    # Sweep the complete kilometre so the equality check below covers every
    # suspended sidewalk, including those outside either end's update range.
    remote.focus(Vector3(405,0,-162))
    near.focus(Vector3(920,0,-162))
    remote.focus(Vector3(920,0,-162))
    check(near.active_walkers.size()==remote.active_walkers.size() and not remote.active_walkers.is_empty(),"Missing east-end crowds")
    for i in range(near.walkers.size()):
        var a: Dictionary = near.walkers[i]
        var b: Dictionary = remote.walkers[i]
        if a.axis != -1: continue
        var delta: Vector3 = a.a.lerp(a.b,a.t)-b.a.lerp(b.b,b.t)
        check(delta.length()<.15, "Resumed sidewalk out of phase")
    var before: float = remote.clock
    remote.advance(.04,far,true)
    remote.advance(.01)
    check(absf(remote.clock-before-.05)<.001, "Lost a partial remote step")

func _settle() -> void:
    # Let threaded loads complete even on a cold file cache.
    var deadline:=Time.get_ticks_msec()+5000
    for i in range(3):await process_frame
    while Time.get_ticks_msec()<deadline:
        await process_frame
        if game.landmarks.jobs.is_empty() and game.landmarks.loading.is_empty() \
                and game.district.jobs.is_empty() and game.district.in_flight.is_empty():
            return
        if DisplayServer.get_name()=="headless":OS.delay_msec(1)
    check(false,"Loading queue did not drain")

func _run() -> void:
    _traffic()
    game = load("res://scenes/plaza.tscn").instantiate()
    root.add_child(game)
    var manager = game.landmarks
    var camera: Camera3D = game.cam
    var tour = game.get_node("Tour")
    var city = game.city
    var north: int = city.entry_index.xinbai
    var site: Dictionary = city.sites[north]
    var initial := camera.transform
    var initial_lights: int = game.lights.size()
    var initial_bodies: int = manager.footprints.size()
    var near_lamp_count := 0
    for entry in city.sites:
        near_lamp_count += entry.data.get("lights",[]).size()
    await _settle()
    check(manager.active[north].detail != null, "Starting view lacks its full landmark")
    var writes: int = game.district.prop_writes
    game.district._update_range()
    check(game.district.prop_writes==writes, "Unchanged LOD rewrote all trees")
    # Work relative to the building edge, including the 35 m hysteresis band.
    var edge := Vector3(site.bounds.position.x,10,site.entry.z)
    camera.position = edge + Vector3.LEFT*245.
    await _settle()
    check(manager.active[north].detail != null, "Premature downgrade")
    camera.position = edge + Vector3.LEFT*285.
    await _settle()
    var slot: Dictionary = manager.active[north]
    check(slot.detail==null and slot.proxy!=null, "Distant high detail was not freed")
    for mesh in slot.proxy.find_children("*","MeshInstance3D",true,false):
        check((mesh.layers & 1)!=0,"A distant silhouette disappeared")
    camera.position = edge + Vector3.LEFT*240.
    await _settle()
    check(manager.active[north].detail==null, "LOD oscillated in the dead band")
    var far := Vector3(2000,20,2000)
    camera.position = far
    await _settle()
    check(manager.active.is_empty() and manager.footprints.is_empty(), "Distant scene retained buildings")
    check(game.lights.size()==initial_lights-near_lamp_count, "Stale site lights")
    check(game.district.batches.Lamp.visible_instance_count==0,"Far fixtures still submitted")
    check(city.arrival(site.entry)==north,"Unloading removed an entry")
    # Move away while a threaded request is outstanding.
    camera.transform=initial
    await process_frame
    await process_frame
    camera.position=far
    await _settle()
    check(manager.active.is_empty(),"Stale completion resurrected a site")
    game._set_hour(true)
    camera.transform=initial
    await _settle()
    check(game.lights.size()==initial_lights and manager.footprints.size()==initial_bodies,"Reload counts")
    for i in range(city.sites.size()):
        var state: Dictionary = manager.active[i]
        check(state.detail!=null and state.proxy!=null,"Reload missing geometry")
        for lamp in state.lights:
            check(lamp.visible and lamp.light_energy>0.,"Reloaded lamp failed to follow the clock")
        for mesh in state.proxy.find_children("*","MeshInstance3D",true,false):
            check(mesh.layers==4,"Doubled near geometry")
        for mesh in state.detail.find_children("*","MeshInstance3D",true,false):
            check((mesh.layers & 1)!=0 and (mesh.layers & 4)==0,"Invalid near layers")
    # A distant lens must not remove the floor under a walker.
    tour.enter_street()
    camera.position=far
    manager._process(0.)
    check(manager.footprints.has(city.metadata[tour.view_index].site),"Player lost collision during camera jump")
    check(tour.journal.path.is_empty() and tour.journal.visited.is_empty(),"Progress was touched")
    tour.bookmark(city.start_view)
    await _settle()
    print("Streaming and remote simulation failures ",failures)
    quit(failures)
