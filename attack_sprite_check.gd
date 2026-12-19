extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: Node = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Alise")
	var rig = player.get_node("Rig")
	for _i in range(36):
		await physics_frame
	player.weapon = 2
	var firing := {}
	var first_frame := -1
	var first_shot: int = player.shot_count
	player.touch_attack = true
	for _i in range(42):
		await physics_frame
		if rig.sprite_state != "ataque":
			continue
		var frame: int = rig.sprite_frame
		if first_frame == -1:
			first_frame = frame
		firing[frame] = true
	var good: bool = first_frame == 4 and firing.size() == 3 and firing.has(4) and firing.has(8) and firing.has(3) and player.shot_count == first_shot + 1 and rig.ANIME.ataque.get_size() == Vector2(2112, 672)
	print("Magnum: first cel %d, unique cels %d, shots %d" % [first_frame, firing.size(), player.shot_count - first_shot])
	get_first_node_in_group(&"training_boss").position.x = 1300.0
	get_first_node_in_group(&"training_boss").set_physics_process(false)
	var last_count: int = player.shot_count
	var cycle_count := 0
	var rifle_frames := {}
	var largest_kick := 0.0
	var smallest_recovery := 1.0
	var anchor := Vector2(93.0, 108.0)
	player.switch_weapon()
	player.switch_weapon()
	good = good and player.weapon == 1 and is_equal_approx(player.WEAPON_INTERVALS[1], 0.12)
	player.facing = -1.0
	for _i in range(36):
		player.touch_attack = true
		await physics_frame
		if rig.sprite_state != "ataque":
			continue
		var strength: float = rig.recoil_strength()
		rifle_frames[rig.sprite_frame] = true
		largest_kick = maxf(largest_kick, strength)
		smallest_recovery = minf(smallest_recovery, strength)
		if player.shot_count != last_count:
			last_count = player.shot_count
			cycle_count += 1
			good = good and rig.sprite_frame == 4 and is_zero_approx(rig.shot_visual_age)
			good = good and rig.shot_visual_weapon == 1 and rig.visual_facing == -1.0
		good = good and rig.recoil_warp(anchor, strength).is_equal_approx(anchor)
		if strength > 0.90:
			var face := Vector2(67.0, 49.0)
			var boot := Vector2(104.0, 160.0)
			var nozzle := Vector2(142.0, 60.0)
			var moved: Vector2 = rig.recoil_warp(nozzle, strength) - rig.recoil_warp(nozzle, 0.0)
			good = good and moved.x < -0.75 and moved.x > -1.2 and absf(moved.y) < 0.4
			good = good and rig.recoil_warp(face, strength).is_equal_approx(rig.recoil_warp(face, 0.0))
			good = good and rig.recoil_warp(boot, strength).is_equal_approx(boot)
	good = good and cycle_count >= 4 and rifle_frames.size() == 3
	good = good and largest_kick > 0.90 and smallest_recovery < 0.08
	good = good and not rifle_frames.has(0) and not rifle_frames.has(11)
	good = good and rig.SHOT_MUZZLES[4].x > 125.0
	print("Rifle: %d consecutive impulses, %d cels, recoil %.2f -> %.2f, fixed pelvis, mirrored" % [
		cycle_count, rifle_frames.size(), largest_kick, smallest_recovery])
	quit(0 if good else 1)
