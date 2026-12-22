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
	var local_body := Rect2(-88,-110,176,168)
	var idle_hand: Vector2 = rig.command_hand_anchor(local_body)
	var shoulder: Vector2 = rig.command_shoulder_anchor(local_body)
	var source_arm: Array[Vector3] = rig.COMMAND_SOURCE
	var fitted_arm: Array[Vector3] = rig.COMMAND_PROFILE
	expect(source_arm.size() == fitted_arm.size() and source_arm.size() >= 10 and
		fitted_arm[1].z > fitted_arm[3].z and fitted_arm[3].z > 4.2 and
		fitted_arm[6].z > fitted_arm[5].z and fitted_arm[6].z > 4.0 and
		fitted_arm[9].z < fitted_arm[6].z * 0.68 and fitted_arm.back().z < fitted_arm[9].z,
		"A full sleeve and plated forearm taper at a distinct elbow and wrist, using the original atlas.")
	expect(idle_hand.x - shoulder.x > 30.0 and absf(idle_hand.y-shoulder.y) < 7.0,
		"A continuous shoulder-to-hand layer projects forward at shoulder height.")
	var idle_index: float = rig.command_finger_angle(kit.dorsal_shot_age)
	var phases := [0.10, 0.82]
	var breath: Vector2 = rig.hover_command_shift(phases[1])-rig.hover_command_shift(phases[0])
	var hair_ripple: Vector2 = rig.hover_life_warp(Vector2(29.0,58.0),phases[1])-rig.hover_life_warp(Vector2(29.0,58.0),phases[0])
	var hem_ripple: Vector2 = rig.hover_life_warp(Vector2(39.0,135.0),phases[1])-rig.hover_life_warp(Vector2(39.0,135.0),phases[0])
	expect(breath.length() > 1.8 and not (hair_ripple-breath).is_zero_approx() and hem_ripple.length() > 2.0,
		"The arm follows the shoulder while the hair and cape move on independent phases.")
	var high := (1.01+PI*0.5)/3.2
	var low := (1.01+PI*1.5)/3.2
	expect(rig.command_arm_center(5,high).distance_to(rig.command_arm_center(5,low)) > 1.15,
		"The elbow flexes relative to the torso while Alise holds the command pose.")
	expect(rig.command_arm_outline(0,0.13,high).is_equal_approx(rig.command_arm_outline(0,0.13,low)) and
		rig.command_arm_outline(11,0.86,high).is_equal_approx(rig.command_arm_outline(11,0.86,low)),
		"The shoulder seam and pointing palm remain registered through the whole idle loop.")
	expect(rig.command_arm_outline(3,0.13,high).distance_to(rig.command_arm_outline(3,0.86,high)) > 6.25 and
		rig.command_arm_outline(6,0.13,high).x != rig.command_arm_outline(6,0.86,high).x,
		"Armor keeps its painted width and rolls with the bracer instead of sliding as a strip.")
	var resting_hand: Vector2 = rig.command_rest_hand_offset(Vector2(71.0,95.0))
	expect(resting_hand.x < -4.0 and rig.command_rest_hand_offset(Vector2(85.0,61.0)).is_zero_approx(),
		"The other hand opens away from the cape without moving its shoulder.")
	expect(idle_hand.y < -12.0 and absf(idle_index) < 0.10 and rig.dorsal_gesture_strength() == 1.0,"Alise holds her empty hand up before the shot.")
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
	expect(rig.command_hand_anchor(local_body).is_equal_approx(idle_hand) and rig.command_shoulder_anchor(local_body).is_equal_approx(shoulder) and not rig.uses_cast_sprite(),
		"Firing keeps the command wrist unchanged.")
	expect(rig.command_rest_hand_offset(Vector2(71.0,95.0)).is_equal_approx(resting_hand),
		"The resting hand never reacts to the shot.")
	expect(rig.command_finger_angle(kit.dorsal_shot_age) < idle_index - 0.05,
		"Only the index joints give the firing cue.")
	var firing_index: float = rig.command_finger_angle(kit.dorsal_shot_age)
	expect(rig.command_glove_point(Vector2(0.0,-1.1),firing_index).is_equal_approx(rig.command_glove_point(Vector2(0.0,-1.1),idle_index))
		and rig.command_glove_point(Vector2(5.62,-0.95),firing_index).distance_to(rig.command_glove_point(Vector2(5.62,-0.95),idle_index)) < 0.6,
		"The attached index moves by less than a sprite pixel and the palm stays put.")
	await frames(42)
	expect(enemy.hp < hp,"Visible ray and escorts still deliver real damage.")
	expect(rig.command_hand_anchor(local_body).is_equal_approx(idle_hand) and is_equal_approx(rig.command_finger_angle(kit.dorsal_shot_age),idle_index),
		"The raised hand stays held between shots and after recoil.")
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
