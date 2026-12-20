extends SceneTree

func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	var stage: Node = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var player = stage.get_node("Alise")
	var skills = player.get_node("CrimsonSkills")
	var intro = stage.get_node("HUD/CrimsonIntro")
	var boss = stage.get_node("Golem")
	for i in range(42):
		await physics_frame
	var idle: bool = not intro.is_processing()
	var cooldown_rejected: bool = not skills.try_cast(&"burst") and not intro.is_processing()
	boss.set_physics_process(false)
	boss.mode = boss.SLAM_READY
	skills.meter = 100.0
	var activated: bool = skills.try_cast(&"burst") and intro.is_processing() and intro.age < 0.05
	var cue = intro.warning_overlay
	var protective_mask: bool = intro.cutin_material.get_shader_parameter("is_warning") > 0.5
	var foreground: bool = cue.warning_visible() and cue.z_index > intro.z_index and cue.z_index < 0 and not cue.use_parent_material
	var floor_point := Vector2(154,-3)
	var cue_screen: Vector2 = cue.get_global_transform_with_canvas() * (cue.boss_basis() * floor_point)
	foreground = foreground and cue_screen.is_equal_approx(boss.get_global_transform_with_canvas() * floor_point)
	boss.mode = boss.CHARGE_READY
	boss.clock = boss.CHARGE_WINDUP_SECONDS*0.49
	boss.charge_origin = boss.position.x
	boss.charge_finish = boss.position.x - 310.0
	for i in range(3):
		await physics_frame
	foreground = foreground and cue.warning_visible() and is_equal_approx(boss.forecast_progress(),0.49)
	foreground = foreground and cue.boss_basis().origin.is_finite()
	boss.mode = boss.PURSUE
	var x: float = player.global_position.x
	player.touch_axis = 1.0
	player.touch_jump = true
	for i in range(22):
		await physics_frame
	protective_mask = protective_mask and intro.cutin_material.get_shader_parameter("is_warning") < 0.5 and not cue.warning_visible()
	var gathering: Vector3 = intro.activation_beats(0.10)
	var ignition: Vector3 = intro.activation_beats(0.22)
	var spreading: Vector3 = intro.activation_beats(0.39)
	var accents: bool = gathering.x > 0.80 and is_zero_approx(gathering.y) and is_zero_approx(gathering.z)
	accents = accents and ignition.y > 0.90 and is_zero_approx(ignition.x) and ignition.z < 0.1
	accents = accents and spreading.z > 0.6 and is_zero_approx(spreading.y) and intro.activation_beats(0.81) == Vector3.ZERO
	var pulse: bool = intro.portrait_alpha(0.11) > intro.portrait_alpha(0.45) and intro.portrait_alpha(0.45) > intro.portrait_alpha(1.0)
	var movement: bool = absf(player.global_position.x - x) > 30.0 and not player.is_on_floor() and intro.is_processing() and not paused
	for i in range(55):
		await physics_frame
	boss.mode = boss.SLAM_READY
	var timely: bool = not intro.is_processing() and skills.burst_left > 0.0 and not cue.warning_visible()
	var packaged: bool = intro.PORTRAIT.get_size() == Vector2(2560,1080) and intro.FRAME_COUNT == 12
	var wide: Rect2 = intro.cover_rect(11, Vector2(1600,720))
	var tall: Rect2 = intro.cover_rect(11, Vector2(720,1000))
	packaged = packaged and wide.size.x == 640.0 and wide.size.y < 360.0 and tall.size.y == 360.0 and tall.size.x < 640.0 and intro.z_index < 0
	print("Burst cut-in: cooldown rejected=%s, activated once=%s, movement live=%s, ended independently=%s, fullscreen atlas=%s" % [cooldown_rejected, activated, movement, timely, packaged])
	quit(0 if idle and cooldown_rejected and activated and movement and timely and packaged and protective_mask and foreground and pulse and accents else 1)
