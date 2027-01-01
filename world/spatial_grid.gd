extends RefCounted
## World X/Z in metres. Floor division also maps points west/north of zero correctly.
const CELL := 128.0
var cells := {}

static func key(p: Vector2) -> Vector2i:
    return Vector2i(floori(p.x / CELL), floori(p.y / CELL))

static func planar(p: Vector3) -> Vector2:
    return Vector2(p.x, p.z)

static func distance_sq(rect: Rect2, p: Vector2) -> float:
    return p.distance_squared_to(p.clamp(rect.position, rect.end))

func insert(bounds: Rect2, index: int) -> void:
    var lo := key(bounds.position)
    var hi := key(bounds.end)
    for y in range(lo.y, hi.y + 1):
        for x in range(lo.x, hi.x + 1):
            var cell := Vector2i(x, y)
            if not cells.has(cell): cells[cell] = []
            cells[cell].append(index)

func at(p: Vector3) -> Array:
    return cells.get(key(planar(p)), [])

func query(area: Rect2) -> Dictionary:
    var found := {}
    var lo := key(area.position)
    var hi := key(area.end)
    for y in range(lo.y, hi.y + 1):
        for x in range(lo.x, hi.x + 1):
            var ids = cells.get(Vector2i(x, y))
            if ids != null:
                for id in ids: found[id] = true
    return found
