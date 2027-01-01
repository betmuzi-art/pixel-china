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
    await process_frame
    print("Window ", root.size, "  3D scale ", root.scaling_3d_scale, "  MSAA ", 1 << root.msaa_3d, "x")
    plaza.cycle=false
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
                frame_ms.append((now-last)*.001)
                last = now
            frame_ms.sort()
            print("%s / %-6s  %.1f FPS  median %.1f ms  p95 %.1f ms  max %.1f ms" % [
                phase, scene, FRAMES * 1e6 / (last-start),
                frame_ms[FRAMES/2], frame_ms[int(FRAMES*.95)],frame_ms[FRAMES-1]])
            if "--save-meter" in OS.get_cmdline_user_args() and scene in ["plaza","mixc"]:
                root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://views/fps_%s_%s.png" % [scene,phase]))
    quit()
