extends SceneTree
## CPU microbenchmarks only. No frame rate, GPU time or disk I/O is measured.
## godot --headless --path . --script res://checks/scaling_cpu.gd
const Traffic = preload("res://systems/traffic_model.gd")
const City = preload("res://world/city_map.gd")
const STEP := 1.0 / 60.0

func _initialize() -> void:
    call_deferred("_run")

func _measure(label: String, operation: Callable, samples := 120, batch := 1) -> void:
    for i in range(20):
        operation.call()
    var times := PackedFloat64Array()
    for i in range(samples):
        var start := Time.get_ticks_usec()
        for j in range(batch):
            operation.call()
        times.append((Time.get_ticks_usec() - start) * .001 / batch)
    times.sort()
    print("%-41s median %8.4f  p95 %8.4f ms" % [label, times[samples / 2], times[int(samples * .95)]])

func _traffic(config: Dictionary) -> void:
    # Independent copies of the actual junction, including landmark footpaths.
    for count in [1, 4, 16, 32]:
        var models := []
        for i in range(count):
            models.append(Traffic.new(config))
        var advance := func():
            for model in models:
                model.advance(STEP)
        _measure("TrafficModel x%d (%d cars, %d people)" % [
            count, count * models[0].car_count, count * models[0].walkers.size()], advance, 300)

func _queries() -> void:
    var city := City.new()
    var originals := city.sites.duplicate()
    # A miss visits the entire list. Only fields read by the two queries matter.
    var outside := Vector3(-1000, 1, 750)
    for copies in [1, 32, 256, 1024]:
        city.sites.clear()
        city.grid.cells.clear()
        for i in range(copies):
            var offset := Vector3(500 * (i % 32), 0, 500 * (i / 32))
            for source in originals:
                var site: Dictionary = source.duplicate()
                site.entry += offset
                site.transform = source.transform.translated(offset)
                city.sites.append(site)
                city.index_site(city.sites.size()-1)
        var batch := 256
        _measure("arrival miss, %d sites" % city.sites.size(), city.arrival.bind(outside), 100, batch)
        _measure("orbit miss, %d sites" % city.sites.size(), city.inside_facade.bind(outside), 100, batch)

func _ranges(district: Node3D) -> void:
    # Keep local density constant. Additional tiles are all outside RANGE_OUT.
    # Use fresh arrays so the shared, preloaded manifest is never edited.
    var original_trees: Array = district.trees
    var original_sectors: Array = district.sectors
    for copies in [1, 16, 64, 128]:
        district.trees = []
        district.sectors = []
        for i in range(copies):
            var offset := Vector3(800 * (i % 16), 0, 800 * (i / 16))
            for sector in original_sectors:
                district.sectors.append({"pos": sector.pos + offset, "detail": null})
            for t in original_trees:
                district.trees.append([t[0] + offset.x, t[1] + offset.z, t[2], t[3]])
        district.index_tiles()
        _measure("range update, %d sectors / %d trees" % [
            district.sectors.size(), district.trees.size()], district._update_range, 80)
        var start: Vector3 = district.camera.position
        var move := func():
            district.camera.position.x = start.x + 96. if district.camera.position.x == start.x else start.x
            district._update_range()
        _measure("crossing tiles, %d trees" % district.trees.size(), move, 80)
        district.camera.position = start
    # Control for the tree count while retaining every distant sector.
    district.trees = original_trees
    district.index_tiles()
    _measure("range update, %d sectors / %d trees" % [
        district.sectors.size(), district.trees.size()], district._update_range, 80)
    district.jobs.clear()

func _run() -> void:
    if DisplayServer.get_name() != "headless":
        push_error("Use --headless for the CPU-only probe.")
        quit(1)
        return
    _traffic(City.new().transport)
    var remote := Traffic.new(City.new().transport)
    var far := Vector3(2000,0,0)
    remote.focus(far)
    _measure("Remote junction per tick (60 tick mean)", remote.advance.bind(STEP,far,true), 60, 60)
    _queries()
    var plaza := load("res://scenes/plaza.tscn").instantiate() as Node3D
    root.add_child(plaza)
    plaza.district.set_process(false)
    plaza.streets.moving = false
    _measure("Streets.advance x1 incl. simulation", plaza.streets.advance.bind(STEP), 300)
    _ranges(plaza.district)
    quit()
