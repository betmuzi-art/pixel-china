extends SceneTree
## Windowed A/B tests. Copies exist only in this process. Never use fixed FPS.
## godot --path . --resolution 2560x1440 --script res://checks/scaling_render.gd
## Add -- --stream to time repeated viewpoint changes with live traffic.
## Add -- --managed to register the grid through the normal city loader.
const WARMUP := 45
const FRAMES := 180
const MIB := 1048576.0
var plaza: Node3D
var mirror: SubViewport
var lost_focus := false

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DisplayServer.get_name() == "headless" or not Engine.get_write_movie_path().is_empty():
        push_error("Use a real-time foreground window.")
        quit(1)
        return
    plaza = load("res://scenes/plaza.tscn").instantiate()
    root.add_child(plaza)
    plaza.get_node("Tour").help.hide()
    # Fix the traffic snapshot so all comparisons at the same camera submit the same cars.
    plaza.streets.moving = false
    plaza.cycle = false
    mirror = plaza.weather.mirror
    for viewport in [root, mirror]:
        RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)
    # macOS can briefly change focus while creating the native window.
    for i in range(16):
        await RenderingServer.frame_post_draw
    root.focus_exited.connect(func(): lost_focus = true)
    print("Window ", root.size, " MSAA ", 1 << root.msaa_3d, "x cap ", Engine.max_fps,
        " shapes ", plaza.find_children("*", "CollisionShape3D", true, false).size(),
        " lights ", plaza.lights.size())
    if "--stream" in OS.get_cmdline_user_args():
        await _stream()
        return
    print("Warmup ", WARMUP, " frames ", FRAMES)
    print("case FPS p95_ms p99_ms max_ms >25ms GPU_main_ms GPU_mirror_ms CPU_render_ms",
        " draws primitives main/shadow/mirror_primitives buffers_MiB nodes textures_MiB")
    if "--managed" in OS.get_cmdline_user_args():
        plaza._set_hour(true)
        plaza.weather.wet(true, true)
        await _managed()
        return
    plaza._view(0)
    plaza.streets.advance(0.0)
    await _sample("day")
    plaza._set_hour(true)
    await _sample("dusk")
    plaza.weather.wet(true, true)
    await _sample("rain")
    # Keep wet road shading and its texture intact while freezing the second camera.
    mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
    await _sample("freeze_mirror")
    mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    plaza.sun.shadow_enabled = false
    await _sample("no_sun_shadow")
    plaza.sun.shadow_enabled = true
    plaza.env.ssao_enabled = false
    await _sample("no_ssao")
    plaza.env.ssao_enabled = true
    # The rain clock would otherwise re-enable the lights every 100 ms.
    plaza.set_process(false)
    for lamp in plaza.lights:
        lamp.hide()
    await _sample("no_omni")
    plaza.set_process(true)
    plaza._light(plaza.night_blend)
    var scale := root.scaling_3d_scale
    root.scaling_3d_scale = scale * .8
    await _sample("scale_80pct")
    root.scaling_3d_scale = scale
    await _sample("rain_again")
    await _landmarks()
    quit()

func _stream() -> void:
    # Unlike the steady-state tests, keep traffic moving and count the switch itself.
    plaza.streets.moving = true
    plaza._view(0)
    plaza._set_hour(true)
    plaza.weather.wet(true, true)
    var size := root.size
    for i in range(WARMUP):
        await RenderingServer.frame_post_draw
    var district: Node3D = plaza.district
    print("cycle FPS p95_ms max_ms >25ms live_min/max pending_at_end nodes resources buffers_MiB")
    for cycle in range(20):
        var times := PackedFloat64Array()
        var slow := 0
        var low: int = district.live_count
        var high := low
        var start := Time.get_ticks_usec()
        var last := start
        for view in [7, 5, 6, 0]:
            plaza._view(view)
            for i in range(45):
                await RenderingServer.frame_post_draw
                var now := Time.get_ticks_usec()
                if lost_focus or not root.has_focus() or root.size != size:
                    push_error("Discard the streaming test. Focus or size changed.")
                    quit(1)
                    return
                times.append((now - last) * .001)
                if now - last > 25000:
                    slow += 1
                last = now
                low = mini(low, district.live_count)
                high = maxi(high, district.live_count)
        times.sort()
        print("%2d  %5.1f %5.2f %6.2f %3d  %d/%d %d %d %d %.1f" % [
            cycle + 1, times.size() * 1e6 / (last - start), times[int(.95 * times.size())],
            times[-1], slow, low, high, district.jobs.size() + int(not district.in_flight.is_empty()),
            get_node_count(), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
            Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / MIB])
    quit()

func _grid_offset(i: int) -> Vector3:
    return Vector3(180 + 165 * (i / 4), 0, -104 + 146 * (i % 4))

func _managed() -> void:
    plaza._view(7)
    plaza.streets.advance(0.0)
    await _sample("overview")
    var source: Dictionary = plaza.city.sites[plaza.city.entry_index["xinbai"]]
    var first: int = plaza.city.sites.size()
    for i in range(8):
        var data: Dictionary = source.data.duplicate(true)
        var pos: Vector3 = source.transform.origin + _grid_offset(i)
        data.id = "grid_%d" % i
        data.origin = [pos.x, pos.y, pos.z]
        data.lights = []
        data.paths = []
        if not plaza.city.add_site(data):
            push_error("Could not register " + data.id)
            quit(1)
            return
        if i in [3,7]:
            plaza.landmarks._update_visuals()
            await _sample("managed_%d" % (i+1))
            for index in range(first,first+i+1):
                var slot: Dictionary = plaza.landmarks.active.get(index,{})
                if not slot.get("proxy") or slot.detail:
                    push_error("Missing skyline or unexpected full model for site %d" % index)
                    quit(1)
                    return
    # Hold positions, materials, traffic and resource sharing constant. Only
    # force the main camera to use full geometry, then restore normal LOD.
    for use_lod in [false, true]:
        for index in range(first,first+8):
            plaza.city.sites[index].has_proxy = use_lod
        plaza.landmarks._update_visuals()
        await _sample("restored_8" if use_lod else "full_8")
        for index in range(first,first+8):
            var state: Dictionary = plaza.landmarks.active[index]
            if (state.detail == null) != use_lod:
                push_error("The requested detail level did not load")
                quit(1)
                return
    quit()

func _landmarks() -> void:
    plaza._view(7)
    plaza.streets.advance(0.0)
    await _sample("overview")
    # Reload the same geometry without sharing mesh resources. No extra gameplay,
    # lights or collisions. The OS may cache files, so these are not cold I/O times.
    var site: Dictionary = plaza.city.sites[plaza.city.entry_index["xinbai"]]
    var copies: Array[Node3D] = []
    var load_ms := PackedFloat64Array()
    for i in range(8):
        var start := Time.get_ticks_usec()
        var scene := ResourceLoader.load(site.data.model, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
        var copy := scene.instantiate() as Node3D
        plaza.materials.apply(copy)
        copy.transform = site.transform.translated(Vector3(1500 + i * 180, 0, 0))
        plaza.add_child(copy)
        copies.append(copy)
        load_ms.append((Time.get_ticks_usec() - start) * .001)
        await RenderingServer.frame_post_draw
    print("Synchronous load + instantiate + paint + attach per copy (ms) ", load_ms)
    await _sample("far_8")
    for i in range(copies.size()):
        copies[i].transform = site.transform.translated(_grid_offset(i))
        if i == 3:
            await _sample("grid_4_far_4")
    await _sample("grid_8")
    var scale := root.scaling_3d_scale
    root.scaling_3d_scale = scale * .8
    await _sample("grid_8_80pct")
    root.scaling_3d_scale = scale
    for copy in copies:
        copy.queue_free()
    await _sample("overview_again")

func _primitives(viewport: Viewport, pass_type: Viewport.RenderInfoType) -> int:
    return viewport.get_render_info(pass_type, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)

func _sample(label: String) -> void:
    var size := root.size
    for i in range(WARMUP):
        await RenderingServer.frame_post_draw
    var wet := mirror.render_target_update_mode == SubViewport.UPDATE_ALWAYS
    var main_id := root.get_viewport_rid()
    var mirror_id := mirror.get_viewport_rid()
    var frame := PackedFloat64Array()
    var gpu := PackedFloat64Array()
    var reflected := PackedFloat64Array()
    var cpu := PackedFloat64Array()
    var slow := 0
    var start := Time.get_ticks_usec()
    var last := start
    for i in range(FRAMES):
        await RenderingServer.frame_post_draw
        var now := Time.get_ticks_usec()
        if lost_focus or not root.has_focus() or root.size != size:
            push_error("Discard %s (focus lost %s, focused %s, size %s -> %s)" % [
                label, lost_focus, root.has_focus(), size, root.size])
            quit(1)
            return
        frame.append((now - last) * .001)
        if now - last > 25000:
            slow += 1
        last = now
        gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(main_id))
        reflected.append(RenderingServer.viewport_get_measured_render_time_gpu(mirror_id) if wet else 0.0)
        cpu.append(RenderingServer.get_frame_setup_time_cpu() + RenderingServer.viewport_get_measured_render_time_cpu(main_id)
            + (RenderingServer.viewport_get_measured_render_time_cpu(mirror_id) if wet else 0.0))
    for series in [frame, gpu, reflected, cpu]:
        series.sort()
    print("%-16s %5.1f %5.2f %5.2f %6.2f %3d  %5.2f %4.2f %4.2f  %4d %7d  %d/%d/%d  %.1f %d %.1f" % [
        label, FRAMES * 1e6 / (last - start), frame[int(.95 * FRAMES)], frame[int(.99 * FRAMES)],
        frame[-1], slow, gpu[FRAMES / 2], reflected[FRAMES / 2], cpu[FRAMES / 2],
        Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
        Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
        _primitives(root, Viewport.RENDER_INFO_TYPE_VISIBLE), _primitives(root, Viewport.RENDER_INFO_TYPE_SHADOW),
        _primitives(mirror, Viewport.RENDER_INFO_TYPE_VISIBLE) if wet else 0,
        Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / MIB, get_node_count(),
        Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MIB])
