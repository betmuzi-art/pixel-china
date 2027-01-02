extends SceneTree
## Real-time viewport benchmark. Requires an on-screen, unobscured Godot window.
## Run with godot --path . --script res://checks/performance.gd
const FRAMES := 180
const WARMUP := 45

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DisplayServer.get_name() == "headless":
        push_error("A visible window is required for frame timing.")
        quit(1)
        return
    var plaza := load("res://scenes/plaza.tscn").instantiate() as Node3D
    root.add_child(plaza)
    var camera := plaza.get_node("Camera") as Camera3D
    var tour := plaza.get_node("Tour")
    tour.help.hide()
    root.grab_focus()
    await RenderingServer.frame_post_draw
    print("Window ", root.size, "  3D scale ", root.scaling_3d_scale, "  MSAA ", 1 << root.msaa_3d, "x")
    plaza.cycle=false
    if "--quality-switch" in OS.get_cmdline_user_args():
        await _quality_switch(plaza, tour)
        return
    if "--shops" in OS.get_cmdline_user_args():
        await _shops(plaza)
        return
    if "--promenade" in OS.get_cmdline_user_args():
        await _promenade(plaza)
        return
    for phase in ["day", "dusk", "rain"]:
        plaza._set_hour(phase!="day")
        plaza.weather.wet(phase=="rain",true)
        for scene in ["plaza", "orbit", "street", "mixc", "both"]:
            plaza._view(5 if scene=="mixc" else (7 if scene=="both" else 0))
            if scene == "street":
                camera.position = Vector3(-41.25,1.68,34.7)
                camera.look_at(Vector3(-24.8,12,-6))
                camera.fov = 68
            var initial := camera.transform
            for i in range(WARMUP): await RenderingServer.frame_post_draw
            var frame_ms := PackedFloat32Array()
            var start := Time.get_ticks_usec()
            var last := start
            for i in range(FRAMES):
                if scene in ["orbit","street","mixc"]:
                    var phase_angle := TAU * i / FRAMES
                    var f := sin(phase_angle)
                    camera.position = initial.origin + Vector3(4.0*f,0.0,-2.0*f)
                    camera.basis = initial.basis.rotated(Vector3.UP,0.11*f)
                await RenderingServer.frame_post_draw
                var now := Time.get_ticks_usec()
                if not root.has_focus():
                    push_error("Window lost focus during %s / %s. Background FPS limit invalidates the sample." % [phase, scene])
                    quit(1)
                    return
                frame_ms.append((now-last)*.001)
                last = now
            frame_ms.sort()
            print("%s / %-6s  %.1f FPS  median %.1f ms  p95 %.1f ms  max %.1f ms" % [
                phase, scene, FRAMES * 1e6 / (last-start),
                frame_ms[FRAMES/2], frame_ms[int(FRAMES*.95)],frame_ms[FRAMES-1]])
            if "--save-meter" in OS.get_cmdline_user_args() and scene in ["plaza","mixc"]:
                root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://views/fps_%s_%s.png" % [scene,phase]))
    quit()

func _quality_switch(plaza: Node3D, tour: Node) -> void:
    if root.msaa_3d != Viewport.MSAA_2X:
        push_error("Use a window over 3 million pixels to test switching 2x / 4x MSAA.")
        quit(1)
        return
    tour.bookmark(0)
    plaza._set_hour(true)
    plaza.weather.wet(true, true)
    for i in range(WARMUP): await RenderingServer.frame_post_draw
    # Include the transition itself, especially the first two frames after Q.
    for samples in [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_4X]:
        var prior := Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)
        var peak := 0
        var last := Time.get_ticks_usec()
        for down in [true, false]:
            var event := InputEventKey.new()
            event.keycode = KEY_Q
            event.pressed = down
            root.push_input(event)
        for i in range(40):
            await RenderingServer.frame_post_draw
            var now := Time.get_ticks_usec()
            peak = maxi(peak, now - last)
            last = now
            if not root.has_focus() or root.msaa_3d != samples:
                push_error("Window lost focus or the requested MSAA level did not apply.")
                quit(1)
                return
        var compiled := Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) - prior
        print("Q to %dx  max %.2f ms  new pipeline specializations %d" % [1 << samples, peak * .001, compiled])
    quit()


## Same camera height as a walker. Measure the visible window, without fixed FPS.
func _shops(g:Node3D) -> void:
    var city=g.city
    var market:Dictionary=city.sites[city.entry_index.wanlimiao]
    var mall:Dictionary=city.sites[city.entry_index.mixc]
    var x:float=market.data.street.shops[0]
    var lenses:=[
        ["market",city.views[market.first_view+1]],
        ["oven",[market.transform*Vector3(x-4.5,1.68,1.5),market.transform*Vector3(x,1.88,-4),68]],
        ["arcade",[mall.transform*Vector3(0,1.68,-3.8),mall.transform*Vector3(-.7,2.2,-12),68]],
        ["bookshop",[mall.transform*Vector3(0,1.68,-9.76),mall.transform*Vector3(-7,2,-9.76),68]],
        ["coffee",[mall.transform*Vector3(0,1.68,-9.76),mall.transform*Vector3(8,2,-9.76),68]]]
    for phase in ["day","rain"]:
        g._set_hour(phase=="rain")
        g.weather.wet(phase=="rain",true)
        for lens in lenses:
            g.set_lens(lens[1])
            if not await preload("res://checks/scene_ready.gd").wait_for_loads(g):
                push_error("Scene not ready before sampling "+lens[0])
                quit(1)
                return
            if not await _time_view(phase,lens[0]):
                quit(1)
                return
    quit()

func _time_view(phase:String,label:String) -> bool:
    for k in range(WARMUP):await RenderingServer.frame_post_draw
    var values:=[]
    var t:=Time.get_ticks_usec()
    var prev:=t
    for k in range(120):
        await RenderingServer.frame_post_draw
        var now:=Time.get_ticks_usec()
        if not root.has_focus():
            push_error("Foreground window required for "+label+" timing")
            return false
        values.append((now-prev)*.001)
        prev=now
    values.sort()
    print(phase," ",label, "  %.1f FPS, p95 %.2f ms, %s primitives"%[120.e6/(prev-t),values[114],Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    return true

## Same on-screen timing as the core benchmark, sampling the seven extra views.
func _promenade(g:Node3D) -> void:
    for phase in ["dusk","rain"]:
        g._set_hour(true)
        g.weather.wet(phase=="rain",true)
        for i in g.city.tour_views:
            g._view(i)
            if not await _time_view(phase,g.city.metadata[i].id):
                quit(1)
                return
    quit()
