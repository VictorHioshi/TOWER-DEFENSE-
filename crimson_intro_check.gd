extends SceneTree

func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	var stage: Node = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var player = stage.get_node("Alise")
	var skills = player.get_node("CrimsonSkills")
	var intro = stage.get_node("HUD/CrimsonIntro")
	for i in range(42):
		await physics_frame
	var idle: bool = not intro.is_processing()
	var cooldown_rejected: bool = not skills.try_cast(&"burst") and not intro.is_processing()
	skills.meter = 100.0
	var activated: bool = skills.try_cast(&"burst") and intro.is_processing() and intro.age < 0.05
	var x: float = player.global_position.x
	player.touch_axis = 1.0
	player.touch_jump = true
	for i in range(22):
		await physics_frame
	var movement: bool = absf(player.global_position.x - x) > 30.0 and not player.is_on_floor() and intro.is_processing() and not paused
	for i in range(55):
		await physics_frame
	var timely: bool = not intro.is_processing() and skills.burst_left > 0.0
	var packaged: bool = intro.PORTRAIT.get_size() == Vector2(2560,1080) and intro.FRAME_COUNT == 12
	var wide: Rect2 = intro.cover_rect(11, Vector2(1600,720))
	var tall: Rect2 = intro.cover_rect(11, Vector2(720,1000))
	packaged = packaged and wide.size.x == 640.0 and wide.size.y < 360.0 and tall.size.y == 360.0 and tall.size.x < 640.0 and intro.z_index < 0
	print("Burst cut-in: cooldown rejected=%s, activated once=%s, movement live=%s, ended independently=%s, fullscreen atlas=%s" % [cooldown_rejected, activated, movement, timely, packaged])
	quit(0 if idle and cooldown_rejected and activated and movement and timely and packaged else 1)
