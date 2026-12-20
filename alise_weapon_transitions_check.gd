extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(value: bool, reason: String) -> void:
	if not value:
		failed = true
		printerr("FAIL: ", reason)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func touch(hud: Node, action: StringName, index := 17) -> void:
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = index
		e.position = hud.action_rect(action).get_center()
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func verify() -> void:
	root.size = Vector2i(1280,720)
	var world := load("res://world_one_campaign.tscn").instantiate() as Node
	# This fixture exercises the unrestricted practice inputs / legacy animation path.
	world.set("weapon_specializations_enabled",false)
	root.add_child(world)
	await ticks(60)
	var hero = world.alise
	var hd = hero.get_node("HDVisual")
	var rig = hero.get_node("Rig")
	var hud = world.arena.get_node("HUD/Touch")
	for row in world.live_foes:
		row.node.set_physics_process(false)
		row.node.position.x = 1960.0
	hero.position.x = 704.0
	hero.reset_physics_interpolation()
	await ticks(10)

	touch(hud,&"arma")
	check(hero.weapon == 1,"real touch selects rifle")
	key(KEY_RIGHT,true)
	await ticks(15)
	var running := absf(hero.velocity.x)
	var shot_before: int = hero.shot_count
	key(KEY_Z,true)
	await ticks(1)
	key(KEY_Z,false)
	await ticks(1)
	check(hero.shot_count == shot_before+1 and rig.sprite_state == "carrera_ataque" and not hd.body.visible,
		"running rifle continues its existing leg animation and fires once")
	check(is_equal_approx(hero.velocity.x,running),"new upper recoil cannot slow or slide the running root")
	var foot := Vector2(120,160)
	check(rig._recoil_profile(foot,1.0,94.0,1,0) == Vector2.ZERO,"running rifle recoil ignores legs")
	check(rig._recoil_profile(foot,1.0,94.0,2,0) == Vector2.ZERO,"running Magnum recoil ignores legs")
	key(KEY_RIGHT,false)
	await ticks(18)

	touch(hud,&"arma")
	check(hero.weapon == 2,"weapon selection is visible before the next shot")
	touch(hud,&"salto")
	await ticks(5)
	check(not hero.is_on_floor(),"test enters the real jump")
	for i in 55:
		await physics_frame
		if hero.velocity.y > 470.0 and not hero.is_on_floor():
			break
	check(not hero.is_on_floor(),"descending shot test stays above the floor")
	shot_before = hero.shot_count
	touch(hud,&"ataque")
	await ticks(2)
	check(hero.shot_count == shot_before+1 and not hd.hd_stationary_shot,"real air Magnum fires once")
	for i in 15:
		if hero.is_on_floor():
			break
		await physics_frame
	check(hero.is_on_floor() and hd.landing_shot_bridge and hd.pose == hd.Pose.ATTACK,
		"landing continues the actual airborne shot through the planted pose")
	check(hero.shot_count == shot_before+1 and hd.shot_age > 0.05,"landing does not restart blast or fire an extra shot")
	var before_x: float = hero.position.x
	var feet: Vector2 = hd.body.position
	var cel: int = hd.body.frame
	await ticks(3)
	check(is_equal_approx(before_x,hero.position.x) and feet.is_equal_approx(hd.body.position) and cel == hd.body.frame,
		"Magnum recovers without swapping cels, sliding its planted feet or moving the player")

	var count_at_switch: int = hero.shot_count
	touch(hud,&"arma")
	await ticks(1)
	check(hero.weapon == 0 and hero.shot_count == count_at_switch and hd.pose != hd.Pose.ATTACK,
		"switch during the follow-through cancels visuals without emitting a shot")
	touch(hud,&"ataque")
	await ticks(2)
	check(hero.shot_count == count_at_switch+1 and hd.shot_weapon == 0 and not hd.landing_shot_bridge,
		"next shot uses the newly selected pistols; no stale landing pose")
	world.queue_free()
	await ticks(3)
	if not failed:
		print("Running rifle, real airborne Magnum landing, planted recoil and touch weapon handoff: PASS.")
	quit(1 if failed else 0)
