extends SceneTree

const MOTOR := preload("res://alise_motor.gd")
const TOUCH := preload("res://touch_hud.gd")
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", label)

func ticks(n: int) -> void:
	for _i in n:
		await physics_frame

func press_key(key: Key, down: bool, repeated: bool = false) -> void:
	var e := InputEventKey.new()
	# Real PC events supply both codes. Map physics by key position and use
	# the engine's built-in logical arrow actions for direction.
	e.keycode = key
	e.physical_keycode = key
	e.pressed = down
	e.echo = repeated
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func verify() -> void:
	var prior := -1.0
	for i in range(1001):
		var axis := float(i) / 1000.0
		var speed := MOTOR.move_speed_for_axis(axis)
		if speed <= prior or not is_equal_approx(speed, -MOTOR.move_speed_for_axis(-axis)):
			check(false, "stick response must be strictly monotonic and mirrored")
			break
		if axis <= MOTOR.SPRINT_KNEE and not is_equal_approx(speed, axis * 390.0):
			check(false, "analog walk changed below the sprint knee")
			break
		prior = speed
	check(is_equal_approx(prior, 312.0) and prior / MOTOR.SPEED >= 0.79 and prior / MOTOR.SPEED <= 0.81,
		"only the full sprint top speed drops by approximately 9%")
	check(TOUCH.KEY_HINTS == ["A", "Z", "↑", "ESP"], "on-screen hints reflect PC controls")

	var scene: Node2D = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var p = scene.get_node("Alise")
	var kit = p.get_node("CrimsonSkills")
	var boss := scene.get_node("Golem") as Node2D
	boss.set_physics_process(false)
	boss.position.x = 3200.0
	await ticks(37)
	var weapon_before: int = p.weapon
	var stand_x: float = p.position.x
	press_key(KEY_A, true)
	await ticks(3)
	press_key(KEY_A, true, true)
	await ticks(9)
	press_key(KEY_A, false)
	check(p.weapon == (weapon_before + 1) % 3 and absf(p.position.x - stand_x) < 0.03,
		"A cycles once, ignores echoed repeat and never moves left")
	press_key(KEY_LEFT, true)
	await ticks(14)
	check(is_equal_approx(p.velocity.x, -MOTOR.SPRINT_SPEED), "left arrow reaches the new sprint")
	press_key(KEY_LEFT, false)
	press_key(KEY_RIGHT, true)
	await ticks(25)
	check(is_equal_approx(p.velocity.x, MOTOR.SPRINT_SPEED), "right arrow reaches the new sprint")
	press_key(KEY_RIGHT, false)
	p.touch_axis = 0.45
	await ticks(14)
	var expected := (0.45 - 0.15) / 0.85 * 390.0
	check(absf(p.velocity.x - expected) < 0.04, "real joystick actor keeps its previous walk speed")
	p.touch_axis = 0.0
	await ticks(14)

	p.weapon = 1
	p.attack_left = 0.0
	var initial_shots: int = p.shot_count
	var fire_ticks := []
	press_key(KEY_Z, true)
	for i in range(36):
		await physics_frame
		if p.shot_count == initial_shots + fire_ticks.size() + 1:
			fire_ticks.append(i)
	press_key(KEY_Z, false)
	check(fire_ticks.size() >= 5, "holding Z fires repeatedly")
	for i in range(1, fire_ticks.size()):
		check(fire_ticks[i] - fire_ticks[i - 1] == ceili(60.0 * p.WEAPON_INTERVALS[1]), "Z uses original rifle cadence")
	var released: int = p.shot_count
	await ticks(12)
	check(p.shot_count == released, "releasing Z stops fire")

	var floor_y: float = p.position.y
	press_key(KEY_SPACE, true)
	await ticks(2)
	press_key(KEY_SPACE, false)
	check(p.dash_left > 0.0 and absf(p.velocity.x) > 1000.0 and absf(p.position.y - floor_y) < 0.1
		and p.jump_buffer <= 0.0, "Space dispatches dash only, with original dash speed")
	await ticks(32)
	press_key(KEY_RIGHT, true)
	press_key(KEY_UP, true)
	var first_launch := 0.0
	for _i in range(3):
		await physics_frame
		first_launch = minf(first_launch, p.velocity.y)
	press_key(KEY_UP, false)
	check(absf(first_launch + 760.0) < 0.1 and p.air_jump and p.dash_left <= 0.0,
		"Up launches the original first jump, not a dash")
	await ticks(21)
	check(is_equal_approx(p.velocity.x, MOTOR.AIR_SPEED) and MOTOR.AIR_SPEED < MOTOR.SPRINT_SPEED, "air steering has the tighter lateral cap")
	press_key(KEY_UP, true)
	var second_launch := 0.0
	for _i in range(3):
		await physics_frame
		second_launch = minf(second_launch, p.velocity.y)
	press_key(KEY_UP, false)
	check(absf(second_launch + 402.0) < 0.1 and not p.air_jump and p.dash_left <= 0.0,
		"Up also dispatches the single revised second jump")
	press_key(KEY_RIGHT, false)
	await ticks(47)
	kit.meter = 100.0
	press_key(KEY_B, true)
	await ticks(2)
	press_key(KEY_B, false)
	check(kit.burst_left > 0.0 and kit.meter == 0.0, "B still activates Crimson Burst")
	if not failed:
		print("PASS: real arrows/Space/Z/A/B; sprint 312 vs 390, original analog walk, tighter lateral air control, full dash and rifle cadence")
	quit(1 if failed else 0)
