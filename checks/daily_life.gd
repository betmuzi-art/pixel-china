extends SceneTree
## Input, visibility, foot contacts and real player-to-pedestrian collision.
var errors:=0
var game
var tour
var motor

func _initialize():call_deferred("_run")

func check(ok:bool,reason:String) -> void:
    if not ok:
        push_error(reason)
        errors+=1

func key(k:Key,down:=true) -> void:
    # Window activation can briefly release the pointer on macOS. Resume
    # walking the same way a player would, without bypassing the focus guard.
    if k==KEY_W and down and DisplayServer.get_name()!="headless" and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
        for i in range(60):
            if root.has_focus():break
            await process_frame
        check(root.has_focus(),"Walking test needs an active window")
        if root.has_focus():
            for pressed in [true,false]:
                var click:=InputEventMouseButton.new()
                click.button_index=MOUSE_BUTTON_LEFT
                click.position=root.get_visible_rect().get_center()
                click.pressed=pressed
                root.push_input(click)
            check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"Click did not resume walking")
    var event:=InputEventKey.new()
    event.physical_keycode=k
    event.keycode=k
    event.pressed=down
    Input.parse_input_event(event)
    await process_frame

func tap(k:Key) -> void:
    await key(k)
    await key(k,false)
    await physics_frame

func settle(n:int) -> void:
    for i in range(n):await physics_frame

func _run():
    game=load("res://scenes/plaza.tscn").instantiate()
    root.add_child(game)
    tour=game.get_node("Tour")
    motor=tour.motor
    game.cycle=false
    check(tour.journal.path.is_empty(),"User progress must be isolated")
    tour.bookmark(game.city.tour_views[1])
    await tap(KEY_F)
    await settle(18)
    var arm=motor.first_view
    var carry=motor.carry
    var steps=motor.steps
    check(not arm.visible and not arm.left_arm.visible and arm.lower.visible_instance_count==0,"Obstructed eye view")
    check(arm.mesh==motor.avatar.mesh and arm.left_arm.mesh==arm.mesh,"Both arms must share the original hero mesh")
    motor.pitch=-1.42
    await settle(3)
    check(arm.visible and arm.left_arm.visible and arm.lower.visible_instance_count==1,"Incomplete body when looking down")
    check(arm.material_override.get_shader_parameter("model_side")==-1. and
        arm.left_arm.material_override.get_shader_parameter("model_side")==1.,"Wrong side on first-person arms")
    var resting_arm:Transform3D=arm.transform
    motor.pitch=.0
    tour.yaw=-PI*.5
    await tap(KEY_E)
    check(arm.visible and carry.foreground.mesh==game.district.meshes.Phone,"Phone grip")
    motor.pitch=-1.42
    await settle(3)
    check(arm.left_arm.visible and arm.visible and arm.holding and not arm.transform.is_equal_approx(resting_arm),
        "Holding a phone should only replace the right arm pose")
    check(arm.material_override.get_shader_parameter("elbow")==0. and
        arm.left_arm.material_override.get_shader_parameter("elbow")>0.,"Grip and free elbow are coupled")
    motor.pitch=0.
    await tap(KEY_G)
    check(tour.hud.map_panel.expanded,"Phone map did not open")
    await tap(KEY_E)
    check(not tour.hud.map_panel.expanded and carry.foreground.mesh==game.district.meshes.MilkTea,"Tea selection")
    await tap(KEY_G)
    check(carry.sip_left>0.,"No drinking action")
    await settle(74)
    check(carry.sip_left==0.,"Drink did not lower")
    await tap(KEY_E)
    await tap(KEY_G)
    check(carry.opened and carry.foreground.mesh==game.district.meshes.UmbrellaOpen,"Umbrella did not open")
    await tap(KEY_V)
    await settle(16)
    check(not arm.visible and not arm.left_arm.visible and not carry.foreground.visible and carry.world_prop.visible,"Chase grip")
    check(carry.world_prop.mesh==game.district.meshes.UmbrellaOpen,"Chase mesh")
    await tap(KEY_V)
    await settle(16)
    check(arm.visible and carry.foreground.visible and not carry.world_prop.visible,"Return to first person")
    await tap(KEY_G)
    check(not carry.opened and carry.foreground.mesh==game.district.meshes.UmbrellaClosed,"Umbrella did not fold")
    await tap(KEY_X)
    check(not arm.visible and not carry.foreground.visible and not carry.world_prop.visible,"Stow")
    check(steps.count==0,"Sound while stationary")
    await tap(KEY_B)
    check(not motor.bob_enabled,"Head bob should be independent of arm movement")
    await key(KEY_W)
    await settle(2)
    var vel:Vector3=tour.body.velocity
    check(vel.x>0. and vel.x<1.8,"Missing acceleration")
    var right_forward:=false
    var left_forward:=false
    for i in range(62):
        await physics_frame
        # Opposing hands lead once each per gait cycle, even with head bob off.
        var right:Vector3=arm.transform*Vector3(-.315,.96,0.)
        var left:Vector3=arm.left_arm.transform*Vector3(.315,.96,0.)
        if right.z<left.z-.08:right_forward=true
        if left.z<right.z-.08:left_forward=true
    check(arm.visible and arm.left_arm.visible and right_forward and left_forward,"Stride did not alternate arms")
    check(steps.count>0 and steps.last_surface=="stone","Pavement footsteps")
    await tap(KEY_B)
    await key(KEY_D)
    await settle(28)
    var diagonal:Vector3=tour.body.velocity
    check(absf(Vector2(diagonal.x,diagonal.z).length()-1.8)<.02,"Diagonal speed")
    await key(KEY_D,false)
    await key(KEY_W,false)
    await settle(14)
    check(absf(tour.body.velocity.x)+absf(tour.body.velocity.z)<.001,"Failed to stop")
    check(not arm.visible and not arm.left_arm.visible,"Stopped arms obstruct the street")
    await tap(KEY_SPACE)
    check(steps.last_event=="jump","Take-off")
    var prior:int=steps.count
    await settle(15)
    check(steps.count==prior,"Sound in midair")
    await settle(46)
    check(steps.last_event=="land" and steps.count==prior+1,"Landing sound")
    game.weather.wet(true,true)
    await key(KEY_W)
    await settle(40)
    check(steps.last_surface=="wet","Wet pavement")
    await tap(KEY_J)
    prior=steps.count
    await settle(45)
    check(steps.count==prior,"Footsteps muted")
    await tap(KEY_J)
    await key(KEY_W,false)
    await settle(14)
    check(steps.surface(Vector3.ZERO,-.15,0.)=="asphalt","Asphalt")
    game.weather.wet(false,true)
    await _collision()
    await tap(KEY_ESCAPE)
    await settle(4)
    check(game.streets.pedestrian_proxies.is_empty(),"Stale crowd collision")
    check(not arm.visible and not arm.left_arm.visible and arm.lower.visible_instance_count==0,"Body in panorama")
    print("Daily life: ",errors," failures, ",steps.count," shoe contacts")
    quit(errors)

func _collision() -> void:
    # Put one stationary pedestrian squarely in the path on open pavement.
    var streets=game.streets
    var start:Vector3=tour.body.position
    var person:Dictionary=streets.model.active_walkers[0]
    var stop:=start+Vector3.RIGHT*2.
    person.axis=-2
    person.a=stop
    person.b=stop+Vector3.BACK
    person.t=0.
    person.moving=false
    person.sidestep=Vector3.ZERO
    tour.yaw=-PI*.5
    await settle(3)
    check(streets.pedestrian_proxies.has(person.uid),"No nearby proxy")
    if not streets.pedestrian_proxies.has(person.uid):return
    var proxy:StaticBody3D=streets.pedestrian_proxies[person.uid]
    await key(KEY_W)
    await settle(84)
    var gap:float=stop.x-tour.body.position.x
    print("Stationary contact gap ",snappedf(gap,.001)," m")
    check(gap>.50 and gap<.66,"Walked through a waiting pedestrian or hit an oversized proxy")
    var contacts:int=motor.steps.count
    await settle(33)
    check(motor.steps.count==contacts,"Footsteps against a blocker")
    person.a+=Vector3.BACK*11.
    person.b+=Vector3.BACK*11.
    await settle(40)
    await key(KEY_W,false)
    check(not streets.pedestrian_proxies.has(person.uid) and proxy.collision_layer==0,"Proxy not released")
    check(tour.body.position.x>stop.x,"Stale proxy blocked passage")
