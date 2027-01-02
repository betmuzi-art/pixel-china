extends Node3D
## Local props belong to the detailed landmark. Batch identical items across
## nearby tiles, so a kilometre of shop windows does not render in one draw.
const Grid = preload("res://world/spatial_grid.gd")
const DETAIL := 46.
const FURNITURE := 96.
const TREES := 160.
var grid := Grid.new()
var poses: Array[Transform3D] = []
var kinds: Array[String] = []
var batches := {}
var camera: Camera3D
var last := Vector3.INF
var visible_ids := {}

func setup(rows: Array, plaza: Node3D) -> void:
    camera = plaza.cam
    for row in rows:
        var kind: String = row[0]
        if not batches.has(kind):
            var group := MultiMeshInstance3D.new()
            group.name = kind
            var mm := MultiMesh.new()
            mm.transform_format = MultiMesh.TRANSFORM_3D
            mm.mesh = plaza.district.meshes[kind]
            group.multimesh = mm
            var role := "Leaf" if kind.begins_with("Canopy") else "Solid"
            if kind.begins_with("Badge"): role="Poster"
            group.material_override = plaza.paint(role)
            group.layers = 1
            if kind.begins_with("Canopy"): group.extra_cull_margin = .4
            if kind in ["Paving", "Drain"] or role=="Poster":
                group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(group)
            batches[kind] = mm
        var at := Vector3(row[1], row[2], row[3])
        grid.insert(Rect2(Grid.planar(at), Vector2.ZERO), poses.size())
        poses.append(Transform3D(Basis(Vector3.UP,deg_to_rad(row[4])), at))
        kinds.append(kind)
    _process(0.)

func _process(_delta: float) -> void:
    var eye := to_local(camera.global_position)
    if eye.distance_squared_to(last) < 16.: return
    last = eye
    var selected := {}
    for kind in batches: selected[kind] = []
    for i in grid.query(Rect2(Grid.planar(eye),Vector2.ZERO).grow(TREES)):
        var kind := kinds[i]
        var radius := DETAIL if kind.begins_with("Tray") else FURNITURE
        if kind.begins_with("Canopy") or kind=="MarketTrunk": radius=TREES
        if eye.distance_squared_to(poses[i].origin) <= radius*radius:
            selected[kind].append(i)
    for kind in batches:
        var ids: Array = selected[kind]
        if visible_ids.get(kind)==ids:continue
        visible_ids[kind]=ids
        var mm: MultiMesh = batches[kind]
        if mm.instance_count < ids.size():
            mm.instance_count = maxi(mm.instance_count*2,ids.size())
        for n in range(ids.size()): mm.set_instance_transform(n,poses[ids[n]])
        mm.visible_instance_count = ids.size()
