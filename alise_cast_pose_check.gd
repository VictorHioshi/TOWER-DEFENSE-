extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: Node = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Alise")
	var rig = player.get_node("Rig")
	var skills = player.get_node("CrimsonSkills")
	var boss = scene.get_node("Golem")
	boss.set_physics_process(false)
	boss.position.x = 1550.0
	for i in range(45):
		await physics_frame
	var full: Dictionary = {}
	var ok := true
	for id in [&"reticula",&"ascuas",&"recarga",&"danza",&"ejecucion",&"escudo"]:
		var seen: Dictionary = {}
		ok = skills.try_cast(id) and ok
		var atlas: Texture2D = rig.SKILL_POSES[id]
		ok = atlas.get_size().is_equal_approx(Vector2(1056,336)) and ok
		for i in range(42):
			await physics_frame
			if rig.cast_clip == id and rig.uses_cast_sprite():
				seen[rig.cast_pose_frame()] = true
		full[id] = seen.size()
		ok = ok and seen.size() == 3
	for i in range(112):
		await physics_frame
	player.touch_axis = 1.0
	for i in range(12):
		await physics_frame
	var previous_phase: float = rig.gait.phase
	ok = skills.try_cast(&"reticula") and ok
	var kept_stride := false
	for i in range(19):
		await physics_frame
		if rig.sprite_state == "carrera" and rig.has_cast() and not rig.uses_cast_sprite() and not is_equal_approx(previous_phase, rig.gait.phase):
			kept_stride = true
			break
	ok = ok and kept_stride
	player.touch_axis = 0.0
	for i in range(38):
		await physics_frame
	var floor_y: float = player.global_position.y
	skills.meter = 100.0
	ok = skills.try_cast(&"burst") and ok
	for i in range(26):
		await physics_frame
	var levitated: bool = player.is_on_floor() and is_equal_approx(floor_y, player.global_position.y) and rig.burst_hover_offset > 15.0 and rig.HOVER_CELS.get_size() == Vector2(2816,336)
	player.touch_jump = true
	for i in range(9):
		await physics_frame
	var jump_live: bool = not player.is_on_floor() and player.velocity.y < 0.0
	ok = ok and levitated and jump_live
	print("Cast poses: ",full,", moving legs stay active=",kept_stride,", visible hover without collider displacement=",levitated,", jump still responds=",jump_live)
	quit(0 if ok else 1)
