extends Node3D
## Instance library and hysteretic streaming of the blocks around the junction.
const Grid = preload("res://world/spatial_grid.gd")
const PROP_RANGE := 450.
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
var tiles := {}
var visible_tiles := {}
var close_trees := {}
var live_sectors := {}
var prop_writes := 0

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
    var bases := {}
    for mesh in get_parent().get_node("Junction").find_children("Sector*__*","MeshInstance3D",true,false):
        var key: String = mesh.name.get_slice("__",0)
        if not bases.has(key): bases[key] = []
        bases[key].append(mesh)
    for i in range(data.sectors.size()):
        var def: Array = data.sectors[i]
        sectors.append({"pos":Vector3(def[0],0,def[1]),"path":"res://assets/"+def[2],
            "detail":null,"base":bases.get("Sector%02d" % i,[])})
    trees = data.trees
    lamps = data.lamps
    batch("Lamp",0)
    batch("TreeGrate",0,"Solid")
    for i in range(3):
        batch("Canopy%d"%i,0,"Leaf")
        batch("Distant%d"%i,0,"Leaf")
    index_tiles()
    _update_range()

func _tile(p:Vector2) -> Dictionary:
    var key := Grid.key(p)
    if not tiles.has(key):
        tiles[key] = {"trees":[], "lamps":[], "sectors":[]}
    return tiles[key]

func index_tiles() -> void:
    tiles.clear()
    visible_tiles.clear()
    close_trees.clear()
    for i in range(trees.size()):
        var t:Array = trees[i]
        _tile(Vector2(t[0],t[1])).trees.append(i)
    for i in range(lamps.size()):
        var lamp:Array = lamps[i]
        _tile(Vector2(lamp[0],lamp[1])).lamps.append(i)
    for i in range(sectors.size()):
        sectors[i].index = i
        _tile(Grid.planar(sectors[i].pos)).sectors.append(i)

func nearby_tiles(point: Vector2, radius: float) -> Dictionary:
    var lo := Grid.key(point - Vector2.ONE * radius)
    var hi := Grid.key(point + Vector2.ONE * radius)
    var result := {}
    for z in range(lo.y,hi.y+1):
        for x in range(lo.x,hi.x+1):
            var cell := Vector2i(x,z)
            if not tiles.has(cell): continue
            var bounds := Rect2(Vector2(cell)*Grid.CELL,Vector2.ONE*Grid.CELL)
            if Grid.distance_sq(bounds,point) <= radius*radius:
                result[cell] = tiles[cell]
    return result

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
    var point := Grid.planar(last_eye)
    for index in live_sectors.keys():
        var sector:Dictionary = sectors[index]
        if sector.pos.distance_squared_to(last_eye) <= RANGE_OUT*RANGE_OUT: continue
        for proxy in sector.base: proxy.show()
        sector.detail.queue_free()
        sector.detail = null
        live_sectors.erase(index)
    live_count = live_sectors.size()
    for tile in nearby_tiles(point,RANGE_IN).values():
        for index in tile.sectors:
            var sector:Dictionary = sectors[index]
            if sector.detail != null or sector == in_flight: continue
            if sector.pos.distance_squared_to(last_eye) < RANGE_IN*RANGE_IN:
                jobs.append(sector)
    jobs.sort_custom(func(a,b): return a.pos.distance_squared_to(last_eye)<b.pos.distance_squared_to(last_eye))
    _update_props(point)

func _update_props(point:Vector2) -> void:
    # Only nearby cells can cross a canopy LOD boundary. Share the same
    # draw batches instead of creating seven render objects per city block.
    var next_close := {}
    for tile in nearby_tiles(point,145.).values():
        for i in tile.trees:
            var p:Array = trees[i]
            var limit := 145. if close_trees.has(i) or visible_tiles.is_empty() else 130.
            if last_eye.distance_squared_to(Vector3(p[0],0,p[1])) <= limit*limit:
                next_close[i] = true
    var visible := nearby_tiles(point,PROP_RANGE)
    var changed := visible.size() != visible_tiles.size()
    if not changed:
        for key in visible:
            if not visible_tiles.has(key):
                changed = true
                break
    if not changed and next_close == close_trees: return
    visible_tiles = visible
    close_trees = next_close
    var groups := {}
    for prefix in ["Canopy","Distant"]:
        for n in range(3): groups[prefix+str(n)] = []
    groups.TreeGrate = []
    if changed: groups.Lamp = []
    for tile in visible.values():
        if changed:
            for i in tile.lamps:
                var p:Array = lamps[i]
                groups.Lamp.append(Transform3D(Basis(Vector3.UP,deg_to_rad(p[2])),Vector3(p[0],0,p[1])))
        for i in tile.trees:
            var p:Array = trees[i]
            var id := ("Canopy" if close_trees.has(i) else "Distant")+str((i*7+i/4)%3)
            if close_trees.has(i) and not p[3]:
                groups.TreeGrate.append(Transform3D(Basis.IDENTITY,Vector3(p[0],.006,p[1])))
            var scale_y:float = p[2]
            var scale_x := scale_y * (1.0+sin(float(i)*19.)*.095)
            var basis := Basis(Vector3.UP,(i%4)*PI*.5).scaled(Vector3(scale_x,scale_y,scale_y))
            groups[id].append(Transform3D(basis,Vector3(p[0],0,p[1])))
    for id in groups:
        var mm:MultiMesh = batches[id]
        var items:Array = groups[id]
        if mm.instance_count < items.size():
            mm.instance_count = maxi(items.size(),mm.instance_count*2)
        for i in range(items.size()):
            mm.set_instance_transform(i,items[i])
        mm.visible_instance_count = items.size()
        prop_writes += items.size()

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
                live_sectors[sector.index] = true
                live_count = live_sectors.size()
        else:
            push_warning("Using distant model for "+sector.path)
    if not jobs.is_empty():
        var next:Dictionary=jobs.pop_front()
        if ResourceLoader.load_threaded_request(next.path,"PackedScene")==OK:
            in_flight=next
