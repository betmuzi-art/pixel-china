extends RefCounted
## Streets are authored as connected polylines. Shared vertices are crossings,
## not proximity links: parallel sides of a building must stay separate.
var lines:Array[PackedVector2Array]=[]
var edges:Dictionary={}
var distances:Dictionary={}
var next:Dictionary={}
var goal:=Vector2.INF

func _init(config:Dictionary) -> void:
    var paths:Array=[config.walk_link]
    paths.append_array(config.get("walk_routes",{}).values())
    for path in paths:
        var line:=PackedVector2Array()
        for row in path:
            var p:=Vector2(row[0],row[1])
            if not edges.has(p):edges[p]=[]
            if not line.is_empty():
                var previous:=line[-1]
                edges[previous].append(p)
                edges[p].append(previous)
            line.append(p)
        lines.append(line)

func _rebuild(dest:Vector2) -> void:
    goal=dest
    distances.clear()
    next.clear()
    var seed:=Vector2.ZERO
    var best:=INF
    for point:Vector2 in edges:
        var d:=point.distance_squared_to(dest)
        if d<best:
            seed=point
            best=d
    distances[seed]=0.
    var todo:Array[Vector2]=[seed]
    while not todo.is_empty():
        var index:=0
        for i in range(1,todo.size()):
            if distances[todo[i]]<distances[todo[index]]:index=i
        var p:Vector2=todo.pop_at(index)
        for q:Vector2 in edges[p]:
            var distance:float=distances[p]+p.distance_to(q)
            if distance<distances.get(q,INF):
                next[q]=p
                distances[q]=distance
                if q not in todo:todo.append(q)

func to_destination(feet:Vector2,dest:Vector2) -> PackedVector2Array:
    if not dest.is_equal_approx(goal):_rebuild(dest)
    var closest:=INF
    var first:=Vector2.ZERO
    var start:=Vector2.ZERO
    for path in lines:
        for i in range(path.size()-1):
            var a:=path[i]
            var b:=path[i+1]
            if not distances.has(a):continue
            var point:=Geometry2D.get_closest_point_to_segment(feet,a,b)
            var offset:=point.distance_squared_to(feet)
            if offset>=closest:continue
            closest=offset
            start=point
            first=a if point.distance_to(a)+distances[a]<point.distance_to(b)+distances[b] else b
    var result:=PackedVector2Array()
    if closest==INF:return result
    result.append(start)
    while true:
        if first.distance_squared_to(result[-1])>.01:result.append(first)
        if not next.has(first):break
        first=next[first]
    return result
