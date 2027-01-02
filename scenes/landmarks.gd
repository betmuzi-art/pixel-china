extends Node
## Scene residency is independent of site IDs, saved visits and the player's physics.
const Grid = preload("res://world/spatial_grid.gd")
const DETAIL_IN := 225.0
const DETAIL_OUT := 260.0
const SKYLINE_IN := 900.0
const SKYLINE_OUT := 960.0
const MIRROR := 4
var plaza: Node3D
const City = preload("res://world/city_map.gd")
var city: City
var active := {}
var jobs := []
var loading := {}
var eye: Vector2
var footprints := {}
var physics_eye := Vector2.INF
var enclosed := false
var outdoor_far := 0.
var collisions := preload("res://world/collisions.gd").new()

func setup(scene: Node3D) -> void:
    plaza = scene
    city = plaza.city
    # The main camera must not see the reflection-only version of a nearby mall.
    plaza.cam.set_cull_mask_value(3, false)
    collisions.setup(plaza, city)
    _update_visuals(true)
    update_physics(plaza.cam.position)

func update_physics(at: Vector3) -> void:
    var point := Grid.planar(at)
    if physics_eye.distance_squared_to(point) <= 36.0: return
    physics_eye = point
    collisions.update_props(plaza, plaza.district, point)
    var nearby: Dictionary = city.grid.query(Rect2(point, Vector2.ZERO).grow(DETAIL_IN))
    for i in nearby:
        if footprints.has(i): continue
        var site: Dictionary = city.sites[i]
        if Grid.distance_sq(site.bounds, point) <= DETAIL_IN * DETAIL_IN:
            footprints[i] = collisions.landmark(plaza, site)
    for i in footprints.keys():
        if Grid.distance_sq(city.sites[i].bounds, point) > DETAIL_OUT * DETAIL_OUT:
            footprints[i].queue_free()
            footprints.erase(i)

func _update_visuals(startup := false) -> void:
    eye = Grid.planar(plaza.cam.position)
    jobs.clear()
    var nearby: Dictionary = city.grid.query(Rect2(eye, Vector2.ZERO).grow(SKYLINE_IN))
    for i in active: nearby[i] = true
    for i in nearby:
        var site: Dictionary = city.sites[i]
        var dist := Grid.distance_sq(site.bounds, eye)
        if not active.has(i):
            if dist > SKYLINE_IN * SKYLINE_IN: continue
            active[i] = {"detail": null, "proxy": null, "lights": [], "near": false}
        var slot: Dictionary = active[i]
        if dist > SKYLINE_OUT * SKYLINE_OUT:
            _drop_detail(slot)
            if slot.proxy: slot.proxy.queue_free()
            active.erase(i)
            continue
        var has_proxy: bool = site.has_proxy
        var threshold := DETAIL_OUT if slot.near else DETAIL_IN
        slot.near = not has_proxy or dist <= threshold * threshold
        if has_proxy and not slot.proxy:
            _request(i, "proxy", site.data.lod_model, dist, startup and slot.near)
        if slot.near and not slot.detail:
            _request(i, "detail", site.data.model, dist, startup and dist <= DETAIL_IN*DETAIL_IN)
        elif not slot.near and slot.detail and slot.proxy:
            _drop_detail(slot)
    jobs.sort_custom(func(a,b): return a.distance < b.distance)

func _request(i: int, kind: String, path: String, distance: float, immediate: bool) -> void:
    if not loading.is_empty() and loading.index == i and loading.kind == kind: return
    var job := {"index":i, "kind":kind, "path":path, "distance":distance}
    if immediate:
        _attach(job, load(path))
    else:
        jobs.append(job)

func _attach(job: Dictionary, scene: PackedScene) -> void:
    if not active.has(job.index): return
    var slot: Dictionary = active[job.index]
    if job.kind == "detail" and not slot.near: return
    if not scene:
        push_warning("Failed to load " + job.path)
        return
    var site: Dictionary = city.sites[job.index]
    var model := scene.instantiate() as Node3D
    model.transform = site.transform
    plaza.materials.apply(model)
    if job.kind == "detail":
        model.name = site.id
        if site.data.has("court"):
            for step in model.find_children("*__Tread","MeshInstance3D",true,false):
                step.set_instance_shader_parameter("belt_speed", float(site.data.court.speed))
        for l in site.data.get("lights", []):
            var at := City.point(l)
            slot.lights.append(plaza._lamp(site.transform * at, Color(l[3]), l[4], l[5], City.in_room(site,at)))
    else:
        model.name = site.id + "_far"
        for mesh in model.find_children("*","MeshInstance3D",true,false):
            mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    plaza.add_child(model)
    if job.kind == "detail" and not site.data.get("displays", []).is_empty():
        var displays := preload("res://world/shop_displays.gd").new()
        displays.name = "Displays"
        model.add_child(displays)
        displays.setup(site.data.displays, plaza)
    slot[job.kind] = model
    if slot.proxy and slot.detail:
        if slot.near:
            for mesh in slot.detail.find_children("*","MeshInstance3D",true,false):
                mesh.layers &= ~MIRROR
            for mesh in slot.proxy.find_children("*","MeshInstance3D",true,false):
                mesh.layers = MIRROR
        else:
            _drop_detail(slot)

func _drop_detail(slot: Dictionary) -> void:
    if not slot.detail: return
    if slot.proxy:
        plaza.materials.apply(slot.proxy)
    slot.detail.hide()
    slot.detail.queue_free()
    slot.detail = null
    for lamp in slot.lights:
        plaza.lights.erase(lamp)
        lamp.queue_free()
    slot.lights.clear()

## Cut distant objects only if a whole wall separates the lens from the street.
## The portal test uses the camera, including the chase arm, not the player's feet.
func _arcade_limit() -> float:
    var lens: Camera3D = plaza.cam
    for i in city.grid.at(lens.position):
        var site: Dictionary = city.sites[i]
        var room: Dictionary = site.data.get("profile",{}).get("arcade",{})
        if room.is_empty() or not active.has(i) or not active[i].detail: continue
        var p: Vector3 = site.inverse * lens.position
        if p.z > -1.6 or not City.in_room(site,p): continue
        var centre: Vector3 = site.transform * Vector3(0,room.door_height*.5,0)
        var axis: Vector3 = site.transform.basis.x
        for plane in lens.get_frustum():
            var support: float = (absf(plane.normal.dot(axis))*room.door_width + absf(plane.normal.y)*room.door_height)*.5
            if plane.distance_to(centre)>support+.35:
                return Vector3(2.*room.half_width,room.ceiling,room.depth).length()+2.
    return 0.

func _update_clip() -> void:
    var limit := _arcade_limit()
    if limit>0.:
        if not enclosed: outdoor_far=plaza.cam.far
        if not is_equal_approx(plaza.cam.far,minf(outdoor_far,limit)):
            plaza.cam.far=minf(outdoor_far,limit)
    elif enclosed:
        plaza.cam.far=outdoor_far
    enclosed=limit>0.

func _process(_delta: float) -> void:
    _update_clip()
    if eye.distance_squared_to(Grid.planar(plaza.cam.position)) > 36.0:
        _update_visuals()
    var tour := plaza.get_node_or_null("Tour")
    if not tour or not tour.walking:
        update_physics(plaza.cam.position)
    if not loading.is_empty():
        var status := ResourceLoader.load_threaded_get_status(loading.path)
        if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
        var job := loading
        loading = {}
        if status == ResourceLoader.THREAD_LOAD_LOADED:
            _attach(job, ResourceLoader.load_threaded_get(job.path))
        else:
            push_warning("Landmark request failed: " + job.path)
    if not jobs.is_empty():
        var next: Dictionary = jobs.pop_front()
        if ResourceLoader.load_threaded_request(next.path, "PackedScene") == OK:
            loading = next
        else:
            push_warning("Cannot request " + next.path)
