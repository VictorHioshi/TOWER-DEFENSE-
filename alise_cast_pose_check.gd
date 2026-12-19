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
	var releases: Dictionary = {}
	var reticle_peaks: Dictionary = {}
	var foot := Vector2(104, 160)
	var hand := Vector2(132, 56)
	var ok := true
	for id in [&"reticula",&"ascuas",&"recarga",&"danza",&"ejecucion",&"escudo"]:
		var seen: Dictionary = {}
		ok = skills.try_cast(id) and ok
		var atlas: Texture2D = rig.SKILL_POSES[id]
		ok = atlas.get_size().is_equal_approx(Vector2(1056,336)) and ok
		var max_hand := 0.0
		var anticipation := false
		var recovery := false
		var timing: Vector3 = rig.SKILL_TIMING[id]
		for i in range(70 if id == &"reticula" else 44):
			await physics_frame
			if id == &"reticula" and rig.reticle_round_index >= 0:
				var impulse: Vector3 = rig.reticle_recoil_motion()
				if impulse.length() > 1.0:
					var old_peak: float = reticle_peaks.get(rig.reticle_round_index, 0.0)
					reticle_peaks[rig.reticle_round_index] = maxf(old_peak, impulse.length())
			if rig.cast_clip == id and rig.uses_cast_sprite():
				var frame: int = rig.cast_pose_frame()
				seen[frame] = true
				var gesture: Vector3 = rig.cast_motion()
				max_hand = maxf(max_hand, (rig.recoil_warp(hand, 0.0) as Vector2).distance_to(hand))
				anticipation = anticipation or (frame == 0 and gesture.length() > 1.0)
				recovery = recovery or (frame == 2 and gesture.length() < 3.0)
				if frame == 1 and rig.cast_age >= timing.x + 0.025 and not releases.has(id):
					releases[id] = gesture.snapped(Vector3.ONE)
				ok = ok and (rig.recoil_warp(foot, 0.0) as Vector2).is_equal_approx(foot)
		full[id] = seen.size()
		ok = ok and seen.size() == 3 and max_hand > 6.0 and anticipation and recovery and not rig.has_cast()
	var unique_releases: Dictionary = {}
	for gesture in releases.values():
		unique_releases[gesture] = true
	var last_peak: float = reticle_peaks.get(3, 0.0)
	var reticle_ok := reticle_peaks.size() == 4 and last_peak > 1.30 * float(reticle_peaks.get(1, 1.0))
	ok = ok and unique_releases.size() == 6 and reticle_ok
	for i in range(112):
		await physics_frame
	player.touch_axis = 1.0
	for i in range(12):
		await physics_frame
	var previous_phase: float = rig.gait.phase
	ok = skills.try_cast(&"reticula") and ok
	var kept_stride := false
	var moving_pose_seen := false
	for i in range(41):
		await physics_frame
		if rig.sprite_state == "carrera" and rig.has_cast() and not rig.uses_cast_sprite() and not is_equal_approx(previous_phase, rig.gait.phase):
			kept_stride = true
			var hand_advanced := (rig.recoil_warp(hand, 0.0) as Vector2).distance_to(hand) > 6.0
			moving_pose_seen = moving_pose_seen or (hand_advanced and (rig.recoil_warp(foot, 0.0) as Vector2).is_equal_approx(foot))
	ok = ok and kept_stride and moving_pose_seen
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
	print("Cast poses: ",full,", unique release gestures=", unique_releases.size(), ", reticle shot pulses=", reticle_peaks, ", moving legs stay active=",kept_stride, ", moving upper-body gestures=", moving_pose_seen,", visible hover without collider displacement=",levitated,", jump still responds=",jump_live)
	quit(0 if ok else 1)
