extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL: ", detail)
		failed = true

func ticks(count: int) -> void:
	for _i in count:
		await physics_frame

func verify() -> void:
	var stage: Node2D = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var motor = stage.get_node("Alise")
	var rig = motor.get_node("Rig")
	var boss := stage.get_node("Golem") as Node2D
	boss.set_physics_process(false)
	boss.position.x = 3200.0
	await ticks(28)
	motor.touch_axis = 1.0
	var lean_start := 0.0
	var cloth_start := 0.0
	for _i in 12:
		await physics_frame
		lean_start = maxf(lean_start, rig.travel_lean)
		cloth_start = maxf(cloth_start, rig.cloth_lag)
		check(rig.travel_deform_at(Vector2(41, 160)) == Vector2.ZERO, "travel must never bend the boot row")
	check(lean_start > 0.30 and cloth_start > 0.14, "startup transfers weight before the trailing fabric catches up")

	var last_x := 0.0
	var last_phase := -1.0
	var sample_pairs := 0
	var max_slide := 0.0
	for i in range(36):
		# Alternate throttle around a nonconstant stride (old solver only
		# stabilized the endpoint at full 172px stride).
		motor.touch_axis = 0.81 + 0.12 * sin(float(i) * 0.24)
		await physics_frame
		var phase := fposmod(rig.gait.phase, 0.5)
		if rig._is_run_clip() and rig.sprite_frame % rig.RUN_HALF_CELS < rig.RUN_SUPPORT_CELS:
			var world_x: float = rig.to_global(Vector2(rig.run_foot_offset() + rig._plant_contact_x(), 50.0)).x
			if last_phase >= 0.0 and phase > last_phase and not is_equal_approx(rig.gait.stride_px, 172.0):
				max_slide = maxf(max_slide, absf(world_x - last_x))
				sample_pairs += 1
			last_x = world_x
			last_phase = phase
		else:
			last_phase = -1.0
	check(sample_pairs >= 6 and max_slide < 0.12, "planted running foot stays fixed under changing stride")
	motor.touch_axis = 0.0
	var brake := 0.0
	var cloth_brake := 0.0
	for _i in 16:
		await physics_frame
		brake = minf(brake, rig.travel_lean)
		cloth_brake = minf(cloth_brake, rig.cloth_lag)
	check(brake < -0.28 and cloth_brake < -0.12 and absf(motor.velocity.x) < 1.0,
		"braking transfers weight and lets fabric catch up without altering speed")
	await ticks(25)
	check(absf(rig.travel_lean) < 0.05 and absf(rig.cloth_lag) < 0.05, "idle settles rather than sliding")
	motor.touch_axis = -1.0
	await ticks(20)
	check(rig.visual_facing < 0.0 and rig._is_run_clip(), "turn reaches original running cels without stale foot anchor")
	motor.touch_jump = true
	await ticks(4)
	check(not motor.is_on_floor() and rig._planted_run_half == -1 and rig.travel_deform_at(Vector2(16, 56)) == Vector2.ZERO,
		"jump keeps its original clip and clears any ground contact")
	if not failed:
		print("PASS: start and brake weight, delayed fabric, stable variable-stride planting (%d pairs, %.4fpx), settle, turn and jump" % [sample_pairs, max_slide])
	quit(1 if failed else 0)
