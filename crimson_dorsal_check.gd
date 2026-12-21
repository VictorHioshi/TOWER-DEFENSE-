extends SceneTree

const SHOT = preload("res://training_shot.gd")
const DORSAL = preload("res://crimson_dorsal_art.gd")
var failures := 0
var stage: Node2D
var player: CharacterBody2D
var rig: Node2D
var kit: Node
var enemy: Node2D

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func projectiles() -> Array[Node]:
	return stage.get_children().filter(func(child: Node) -> bool: return child.get_script() == SHOT)

func verify() -> void:
	root.get_node("Progression").set("_crit_roll_for_test",0.99)
	stage = load("res://training.tscn").instantiate()
	root.add_child(stage)
	player = stage.get_node("Alise")
	kit = player.get_node("CrimsonSkills")
	rig = player.get_node("Rig")
	enemy = stage.get_node("Golem")
	enemy.set_physics_process(false)
	enemy.global_position.x = 1150.0
	await frames(42)
	player.facing = 1.0
	player.fire()
	var node: Node2D = projectiles().back()
	expect(not node.dorsal_beam and not node.phantom_cannon, "Normal attack is still the equipped gun.")
	var base := node._resolved_damage as int
	await frames(46)
	kit.meter = 100.0
	expect(kit.try_cast(&"burst"),"Burst activated.")
	await frames(34)
	var dorsal: Node2D = stage.get_node("CrimsonArt/DorsalCannon")
	expect(dorsal.visible and dorsal.z_index < rig.z_index,"Main cannon floats behind the actor.")
	var left: Transform2D = kit.dorsal_cannon_pose(-1.0)
	var right: Transform2D = kit.dorsal_cannon_pose(1.0)
	expect(left.origin.x > player.global_position.x and right.origin.x < player.global_position.x,"Dorsal placement mirrors to rear shoulder.")
	expect(is_equal_approx(left.origin.y,right.origin.y),"Both facings have the same height.")
	for form in range(3):
		player.weapon = form
		for direction in [-1.0,1.0]:
			var main_at: Vector2 = kit.dorsal_cannon_pose(direction).origin
			var rear: Vector2 = kit.cannon_pose(0,direction).origin
			var front: Vector2 = kit.cannon_pose(1,direction).origin
			expect((rear.x-main_at.x)*direction < -23.0 and (front.x-main_at.x)*direction > 23.0,
				"The dorsal cannon sits between the upper flanking supports in both facings.")
			expect(main_at.y - maxf(rear.y,front.y) > 49.0,
				"Both support cannons have clearance above the central ray.")
	player.weapon = 0
	var v_min: float = rig.burst_hover_offset
	var v_max: float = v_min
	for i in 18:
		await frames(4)
		v_min = minf(v_min,rig.burst_hover_offset)
		v_max = maxf(v_max,rig.burst_hover_offset)
	expect(v_max-v_min > 9.0 and player.is_on_floor(),"The hover has a visible lift cycle but the collision body stays grounded.")
	var compact: PackedVector2Array = rig.command_arm_pose(0.0,0.16,8.5)
	var extended: PackedVector2Array = rig.command_arm_pose(0.0,2.05,6.0)
	var relaxed: PackedVector2Array = rig.command_arm_pose(0.0,2.85,5.2)
	for joints in [compact,extended,relaxed]:
		expect(is_equal_approx(joints[0].distance_to(joints[1]),rig.COMMAND_UPPER) and
			is_equal_approx(joints[1].distance_to(joints[2]),rig.COMMAND_FOREARM),
			"Elbow and wrist articulate without stretching the original sleeve.")
	expect(extended[2].x-compact[2].x > 10.0 and compact[0].is_equal_approx(extended[0]),
		"Entering Burst visibly opens from a bent elbow into the command stance.")
	expect(relaxed[1].distance_to(extended[1]) > 5.4 and relaxed[2].distance_to(extended[2]) > 5.8 and
		absf(extended[3].angle()-relaxed[3].angle()) > 0.07,
		"Idle animation changes the elbow, wrist and palm, not just the sprite's position.")
	var source_arm: Array[Vector3] = rig.COMMAND_SOURCE
	var fitted_arm: Array[Vector3] = rig.COMMAND_PROFILE
	expect(source_arm.size() == fitted_arm.size() and source_arm.size() >= 10 and
		fitted_arm[1].z > fitted_arm[3].z and fitted_arm[3].z > 4.5 and
		fitted_arm[6].z > fitted_arm[5].z and fitted_arm[6].z > 4.0 and
		fitted_arm[9].z < fitted_arm[6].z * 0.66 and fitted_arm.back().z < 1.2,
		"A full sleeve and plated forearm taper at a distinct elbow and wrist, using the original atlas.")

	var idle_index: float = rig.command_finger_angle(kit.dorsal_shot_age)
	var phases := [0.10, 0.82]
	var breath: Vector2 = rig.hover_command_shift(phases[1])-rig.hover_command_shift(phases[0])
	var hair_ripple: Vector2 = rig.hover_life_warp(Vector2(29.0,58.0),phases[1])-rig.hover_life_warp(Vector2(29.0,58.0),phases[0])
	var hem_ripple: Vector2 = rig.hover_life_warp(Vector2(39.0,135.0),phases[1])-rig.hover_life_warp(Vector2(39.0,135.0),phases[0])
	expect(breath.length() > 1.8 and not (hair_ripple-breath).is_zero_approx() and hem_ripple.length() > 2.0,
		"The limb still follows the shoulder while hair and cape move on independent phases.")
	var resting_hand: Vector2 = rig.command_rest_hand_offset(Vector2(71.0,95.0))
	expect(resting_hand.x < -4.0 and rig.command_rest_hand_offset(Vector2(85.0,61.0)).is_zero_approx(),
		"The other hand opens away from the cape without moving its shoulder.")
	expect(extended[2].x > extended[0].x+28.0 and idle_index < 0.0 and rig.dorsal_gesture_strength() == 1.0,"Alise holds her empty hand up before the shot.")
	enemy.global_position.x = player.global_position.x + 235.0
	var hp: int = enemy.hp
	player.facing = 1.0
	player.fire()
	var waves := projectiles()
	var beams := waves.filter(func(shot: Node) -> bool: return shot.dorsal_beam)
	var support := waves.filter(func(shot: Node) -> bool: return shot.phantom_cannon and shot.burst_support)
	expect(beams.size() == 1 and support.size() == 2,"One replacement primary and two original support rounds; no extra damage source.")
	if beams.size() != 1:
		quit(1)
		return
	var main: Node2D = beams[0]
	var muzzle: Vector2 = kit.dorsal_cannon_pose(1.0) * DORSAL.BARREL
	expect(main.dorsal_origin.distance_to(muzzle) < 0.01,"Primary ray begins at the dorsal barrel pivot.")
	expect(main.global_position.is_equal_approx(player.global_position+Vector2(40,-25)),"Original flat collision lane unchanged.")
	expect(int(main._resolved_damage) >= base and main.damage_override == 0 and main.damage_kind == &"physical" and is_equal_approx(player.attack_duration,player.WEAPON_INTERVALS[0]),"Existing damage profile and cadence are used.")
	await frames(3)
	var repainted: PackedVector2Array = rig.command_arm_pose(0.0,2.05,6.0)
	expect(repainted == extended and not rig.uses_cast_sprite(),
		"Firing cannot reset or jerk the running arm animation.")
	expect(rig.command_rest_hand_offset(Vector2(71.0,95.0)).is_equal_approx(resting_hand),
		"The resting hand never reacts to the shot.")
	expect(rig.command_finger_angle(kit.dorsal_shot_age) < idle_index - 0.05,
		"Only the index joints give the firing cue.")
	await frames(42)
	expect(enemy.hp < hp,"Visible ray and escorts still deliver real damage.")
	expect(is_equal_approx(rig.command_finger_angle(kit.dorsal_shot_age),idle_index),
		"The finger settles again without stopping the independent arm motion.")
	enemy.global_position.x = 1700
	player.facing = -1.0
	player.touch_jump = true
	await frames(7)
	player.touch_aim_high = true
	player.fire()
	var aerial := projectiles().filter(func(shot: Node) -> bool: return shot.dorsal_beam)
	expect(aerial.size() == 1 and aerial[0].direction < 0.0 and aerial[0].shot_pitch > 0.0 and not player.is_on_floor(),"Left aerial aiming still fires the beam.")
	player.touch_aim_high = false
	kit.burst_left = 0.0
	await frames(40)
	expect(not dorsal.visible and not rig.is_burst_form and is_zero_approx(rig.dorsal_gesture_strength()),"Cannon and gesture clear when Burst ends.")
	player.fire()
	expect(not projectiles().back().dorsal_beam,"Normal gun automatically returns.")
	if failures == 0:
		print("PASS: unarmed gesture, dorsal mount, one real ray + two support rounds, elevated aim and normal recovery.")
	quit(int(failures > 0))
