extends Node3D
## Instance library and hysteretic streaming of the blocks around the junction.
const MANIFEST = preload("res://assets/district.json")
const RANGE_IN := 185.
const RANGE_OUT := 205.
var camera: Camera3D
var materials
var meshes := {}
var batches := {}
var sectors := []
var trees := []
var lamps := []
var last_eye := Vector3(900,0,900)
var live_count := 0
var jobs: Array = []
var in_flight: Dictionary = {}
var canopy_far := {}

func setup(lens: Camera3D, library_materials) -> void:
    camera=lens
    materials=library_materials
    var data: Dictionary = MANIFEST.data
    var library: Node = get_parent().get_node("StreetLife")
    for node in library.find_children("*","MeshInstance3D",true,false):
        var id: String = node.name.get_slice("__",0)
        if id == "BicycleStand": continue
        meshes[id] = node.mesh
        node.get_parent().remove_child(node)
        node.free()
    for i in range(data.sectors.size()):
        var def: Array = data.sectors[i]
        var base = get_parent().get_node("Junction").find_children("Sector%02d__*" % i,"MeshInstance3D",true,false)
        sectors.append({"pos":Vector3(def[0],0,def[1]),"path":"res://assets/"+def[2],
            "detail":null,"base":base})
    trees = data.trees
    lamps = data.lamps
    var lamps_batch := batch("Lamp",lamps.size())
    for i in range(lamps.size()):
        var p: Array = lamps[i]
        lamps_batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,deg_to_rad(p[2])),Vector3(p[0],0,p[1])))
    for i in range(3):
        batch("Canopy%d"%i,trees.size(),"Leaf")
        batch("Distant%d"%i,trees.size(),"Leaf")
    _update_range()

func batch(id: String, capacity: int, kind := "Kit", alias := "") -> MultiMesh:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_custom_data = true
    mm.mesh = meshes[id]
    mm.instance_count = capacity
    var node := MultiMeshInstance3D.new()
    node.name = id if alias.is_empty() else alias
    node.multimesh = mm
    node.material_override = materials.get_paint(kind)
    node.layers = 7
    if id.begins_with("Distant"): node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.extra_cull_margin = 1.
    add_child(node)
    batches[node.name] = mm
    return mm

func _update_range() -> void:
    last_eye = camera.position
    jobs.clear()
    for sector in sectors:
        var dist: float = sector.pos.distance_to(last_eye)
        if dist < RANGE_IN and sector != in_flight and sector.detail == null:
            jobs.append(sector)
        if dist > RANGE_OUT and sector.detail != null:
            for proxy in sector.base: proxy.show()
            sector.detail.queue_free()
            sector.detail = null
            live_count -= 1
    jobs.sort_custom(func(a,b): return a.pos.distance_squared_to(last_eye)<b.pos.distance_squared_to(last_eye))
    var counts := {}
    for prefix in ["Canopy","Distant"]:
        for n in range(3): counts[prefix+str(n)] = 0
    for i in range(trees.size()):
        var p: Array = trees[i]
        var pt := Vector3(p[0],0,p[1])
        var far := last_eye.distance_to(pt)>(130. if canopy_far.get(i,false) else 145.)
        canopy_far[i]=far
        var id := ("Distant" if far else "Canopy")+str((i*7+i/4)%3)
        var index: int = counts[id]
        var scale_y: float = p[2]
        var scale_x := scale_y * (1.0+sin(float(i)*19.)*.095)
        var basis := Basis(Vector3.UP,(i%4)*PI*.5).scaled(Vector3(scale_x,scale_y,scale_y))
        batches[id].set_instance_transform(index,Transform3D(basis,pt))
        counts[id] += 1
    for key in counts: batches[key].visible_instance_count=counts[key]

func _process(_dt: float) -> void:
    if last_eye.distance_squared_to(camera.position)>36.: _update_range()
    # Request one sector at a time, nearest first. A finished asset is
    # instantiated on the main thread, with the far silhouette still present.
    if not in_flight.is_empty():
        var status := ResourceLoader.load_threaded_get_status(in_flight.path)
        if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
        var sector:=in_flight
        in_flight={}
        if status==ResourceLoader.THREAD_LOAD_LOADED:
            var scene := ResourceLoader.load_threaded_get(sector.path) as PackedScene
            if sector.pos.distance_to(last_eye)<=RANGE_OUT:
                sector.detail=scene.instantiate()
                materials.apply(sector.detail)
                add_child(sector.detail)
                for proxy in sector.base: proxy.hide()
                live_count+=1
        else:
            push_warning("Using distant model for "+sector.path)
    if not jobs.is_empty():
        var next:Dictionary=jobs.pop_front()
        if ResourceLoader.load_threaded_request(next.path,"PackedScene")==OK:
            in_flight=next
