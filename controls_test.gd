extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, label: String) -> void:
	if not valid:
		printerr("FAIL: ", label)
		failed = true

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func jump_peak(player: CharacterBody2D) -> Vector2:
	var top := player.position.y
	var jump_speed := 0.0
	for i in range(75):
		await physics_frame
		if i == 0:
			jump_speed = -player.velocity.y
		top = minf(top, player.position.y)
		if i > 6 and player.velocity.y >= 0.0:
			break
	return Vector2(top, jump_speed)

func touch(hud: Node2D, index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	hud._input(event)

func drag(hud: Node2D, index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	hud._input(event)

func run() -> void:
	root.size = Vector2i(1280, 720)
	var scene: Node2D = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Alise")
	var hud = scene.get_node("HUD/Touch")
	scene.get_node("Golem").set_physics_process(false)
	await ticks(40)
	check(player.is_on_floor(), "Alise lands on original floor")
	var floor_y: float = player.position.y
	player.touch_jump = true
	var first_sample := await jump_peak(player)
	var first_height := floor_y - first_sample.x
	check(absf(first_height - 158.39) < 0.5 and absf(first_sample.y - 760.0) < 0.1,
		"first jump retains its original 760 px/s launch and 158.39 px apex")
	check(player.air_jump and not player.is_on_floor(), "one second jump remains")
	var air_y: float = player.position.y
	player.touch_jump = true
	var second_sample := await jump_peak(player)
	var second_height := air_y - second_sample.x
	var impulse_fraction := second_sample.y / 490.0
	check(impulse_fraction >= 0.80 and impulse_fraction <= 0.85 and absf(second_sample.y - 402.0) < 0.1,
		"only the second launch loses about 18% of its previous impulse")
	check(second_height > 45.4 and second_height < 46.5,
		"second jump still adds a useful measured height of about 45.9 px")
	check(not player.air_jump, "extra jump consumed")
	player.touch_jump = true
	await ticks(5)
	check(player.velocity.y > 0.0, "no third jump")
	await ticks(45)
	check(player.is_on_floor() and player.air_jump, "landing resets jump availability")
	Input.action_press("ui_down")
	await ticks(3)
	check(player.is_crouching and player.state == &"crouch", "down action enters grounded crouch")
	check(is_equal_approx(player.body_collider.shape.height, 60.0), "grounded crouch uses short capsule")
	check(absf(player.position.y - floor_y) < 0.5 and player.is_on_floor(), "crouch preserves foot/floor anchor")
	player.touch_attack = true
	await ticks(2)
	check(player.shot_count == 1, "crouched attack still fires")
	var low_shot_found := false
	for child in scene.get_children():
		if child.get_script() == preload("res://training_shot.gd"):
			low_shot_found = absf(child.position.y - player.position.y + 6.0) < 0.5
	check(low_shot_found, "crouched attack fires at the lowered muzzle")
	var ceiling := StaticBody2D.new()
	var obstacle := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(125, 15)
	obstacle.shape = rect
	ceiling.position = player.position + Vector2(0.0, -27.5)
	ceiling.add_child(obstacle)
	scene.add_child(ceiling)
	await ticks(2)
	Input.action_release("ui_down")
	await ticks(2)
	check(player.is_crouching, "release under low ceiling cannot force standing")
	player.touch_jump = true
	player.touch_dash = true
	await ticks(4)
	check(player.is_crouching and player.is_on_floor() and player.dash_left == 0.0, "jump/dash cannot expand into ceiling")
	await ticks(18)
	ceiling.queue_free()
	await ticks(4)
	check(not player.is_crouching and is_equal_approx(player.body_collider.shape.height, 100.0), "clear headroom safely restores capsule")
	var start_touch := Vector2(158, 567)
	touch(hud, 1, start_touch, true)
	drag(hud, 1, start_touch + Vector2(65, 12))
	await ticks(3)
	check(player.touch_axis > 0.6 and not player.touch_crouch, "sideways joystick still steers")
	drag(hud, 1, start_touch + Vector2(6, 59))
	await ticks(4)
	check(player.touch_crouch and player.is_crouching, "downward joystick enters crouch")
	drag(hud, 1, start_touch + Vector2(5, 34))
	await ticks(3)
	check(player.is_crouching, "joystick crouch hysteresis")
	touch(hud, 1, start_touch, false)
	await ticks(4)
	check(not player.touch_crouch and not player.is_crouching, "joystick release stands safely")
	touch(hud, 2, start_touch, true)
	drag(hud, 2, start_touch + Vector2(5, 62))
	await ticks(3)
	player.touch_jump = true
	await ticks(3)
	check(not player.is_crouching and player.velocity.y < -500.0, "jump cancels crouch in open space")
	touch(hud, 2, start_touch, false)
	await ticks(64)
	touch(hud, 3, start_touch, true)
	drag(hud, 3, start_touch + Vector2(0, 64))
	await ticks(3)
	check(player.is_crouching, "crouch available again after landing")
	player.touch_dash = true
	await ticks(3)
	check(not player.is_crouching and player.dash_left > 0.0, "dash cancels crouch in open space")
	hud._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not player.touch_crouch, "focus loss clears a held crouch")
	if not failed:
		print("PASS: first jump %.2f px (%.0f px/s), second %.2f px (%.0f px/s), grounded crouch, safe headroom and attack" %
			[first_height, first_sample.y, second_height, second_sample.y])
	quit(1 if failed else 0)
