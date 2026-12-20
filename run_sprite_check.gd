extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr(detail)
		failed = true

func verify() -> void:
	var stage: Node = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var player = stage.get_node("Alise")
	var rig = player.get_node("Rig")
	var strip: Texture2D = rig.ANIME.carrera
	check(strip.get_size() == Vector2(2112, 672), "Unexpected run atlas size.")
	for _i in range(32):
		await physics_frame
	for direction in [1.0, -1.0]:
		player.global_position.x = 640
		player.velocity.x = 0.0
		player.touch_axis = direction
		var seen := {}
		var prior_contact := false
		var prior_phase := 1.0
		var prior_x := 0.0
		var max_slip := 0.0
		var pairs := 0
		for frame in range(52):
			await physics_frame
			if frame < 10 or rig.sprite_state != "carrera":
				continue
			var cell: int = rig.sprite_frame
			seen[cell] = true
			check(rig.visual_facing == direction, "Incorrect rendered facing.")
			var step_phase := fposmod(rig.gait.phase, 0.5)
			var grounded: bool = cell % rig.RUN_HALF_CELS < rig.RUN_SUPPORT_CELS
			if grounded:
				var local_x: float = rig.run_foot_offset() + (rig.RUN_CONTACT_X[cell] - 88.0) * rig.RUN_ART_SCALE
				var world_x: float = rig.to_global(Vector2(local_x, 50)).x
				if prior_contact and step_phase > prior_phase and is_equal_approx(absf(player.velocity.x), player.SPRINT_SPEED):
					max_slip = maxf(max_slip, absf(world_x - prior_x))
					pairs += 1
				prior_x = world_x
			prior_contact = grounded
			prior_phase = step_phase
		check(seen.size() == 12, "Not all twelve run cels were selected.")
		check(pairs > 10 and max_slip < 0.12, "Supporting contact slipped or had too few samples.")
		print("Direction %+d: %d run cels, %d planted sample pairs, max drift %.4f px" % [direction, seen.size(), pairs, max_slip])
	quit(1 if failed else 0)
