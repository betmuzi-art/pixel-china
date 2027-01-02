extends RefCounted
## Fixed-step tests can finish before background GLB requests complete.
## Wait for the streaming nodes to retrieve their results before teardown.
static func wait_for_loads(game:Node3D) -> bool:
    var tree:=game.get_tree()
    var deadline:=Time.get_ticks_msec()+5000
    for i in range(3):await tree.process_frame
    while Time.get_ticks_msec()<deadline:
        await tree.process_frame
        if game.district.jobs.is_empty() and game.district.in_flight.is_empty() \
                and game.landmarks.jobs.is_empty() and game.landmarks.loading.is_empty():
            return true
        if DisplayServer.get_name()=="headless":OS.delay_msec(1)
    return false
