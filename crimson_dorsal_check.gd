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
	var dormant := DORSAL.magitech_weights(1.0,100.0,false)
	var primed := DORSAL.magitech_weights(0.22,100.0,false)
	var opened := DORSAL.magitech_weights(0.42,100.0,false)
	var firing := DORSAL.magitech_weights(1.5,0.33,true)
	expect(dormant.x > 0.9 and primed.y > 0.9 and opened.z > 0.9 and firing.w > 0.9,
		"All four authored central-cannon states are selected without shifting the nozzle.")
	var v_min: float = rig.burst_hover_offset
	var v_max: float = v_min
	for i in 18:
		await frames(4)
		v_min = minf(v_min,rig.burst_hover_offset)
		v_max = maxf(v_max,rig.burst_hover_offset)
	expect(v_max-v_min > 1.25 and v_max-v_min < 5.0 and player.is_on_floor(),"The hover has a visible lift cycle but the collision body stays grounded.")
	var command_arm := preload("res://alise_command_arm.gd")
	var peak_time := (0.63+PI*0.5)/command_arm.HOVER_RATE
	var low_time := (0.63+PI*1.5)/command_arm.HOVER_RATE
	var shoulder_up: Vector2 = rig.hover_life_warp(command_arm.SHOULDER,peak_time)
	var shoulder_down: Vector2 = rig.hover_life_warp(command_arm.SHOULDER,low_time)
	var raised: PackedVector2Array = command_arm.solve(peak_time,100.0)
	var relaxed: PackedVector2Array = command_arm.solve(low_time,100.0)
	expect(shoulder_up.y < shoulder_down.y and raised[0].y < relaxed[0].y
		and raised[2].distance_to(relaxed[2]) < 0.3,
		"Shoulder and body use the same calm breathing cycle while the pointing hand stays quiet.")

	var stretch := command_arm.solve(0.0,100.0)
	var charge := command_arm.solve(0.0,0.080)
	var recovered := command_arm.solve(0.0,0.36)
	expect(charge[1].distance_to(stretch[1]) > 1.5 and charge[2].distance_to(stretch[2]) < 0.4,
		"The elbow articulates on fire without dragging the pointing wrist.")
	for joints in [stretch,charge,recovered]:
		expect(is_equal_approx(joints[0].distance_to(joints[1]),command_arm.A.length())
			and is_equal_approx(joints[1].distance_to(joints[2]),command_arm.B.length()),
			"Both painted arm segments retain their original length.")
	expect(command_arm.bind(command_arm.WRIST+Vector2(6.0,0.0),charge).is_equal_approx(charge[2]-command_arm.WRIST),
		"The palm translates with the wrist and cannot spin with the forearm.")
	expect(command_arm.bind(Vector2(85.0,58.0),charge).is_zero_approx()
		and command_arm.bind(Vector2(109.0,144.0),charge).is_zero_approx()
		and recovered[1].is_equal_approx(stretch[1]),
		"The face and boots stay isolated, and the arm settles back after the shot.")
	var phase := 2
	expect(rig.burst_command_atlas_cel(phase,0.3,100.0) == -1
		and rig.burst_command_atlas_cel(phase,0.68,100.0) == 4
		and rig.burst_command_atlas_cel(phase,0.88,100.0) == 7,
		"The original lowered pose transitions through four full-body articulated cels.")
	expect(rig.burst_command_atlas_cel(phase,1.5,100.0) == 0 and rig.dorsal_gesture_strength() == 1.0,
		"The settled pose uses the corresponding full-body cel regardless of shooting cadence.")
	expect(rig.atlas_cel_rect(rig.BURST_COMMAND,15).end == rig.BURST_COMMAND.get_size()
		and rig.BURST_COMMAND.get_size() == Vector2(1408,1344),
		"All embedded hand and torso variants share the original sprite grid and pivot.")
	var hair_a: Vector2 = rig.hover_life_warp(Vector2(29.0,58.0),0.1)
	var hair_b: Vector2 = rig.hover_life_warp(Vector2(29.0,58.0),0.82)
	var shoulder_delta: Vector2 = rig.hover_life_warp(Vector2(93.0,60.0),0.82)-rig.hover_life_warp(Vector2(93.0,60.0),0.1)
	expect((hair_b-hair_a-shoulder_delta).length() > 1.0,
		"Hair follows its own motion instead of moving rigidly with the shoulder.")
	var resting_hand: Vector2 = rig.command_rest_hand_offset(Vector2(71.0,95.0))
	expect(resting_hand.x < -4.0, "The other hand stays relaxed away from the cape.")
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
	expect(kit.dorsal_channel_active(),"A single accepted tap opens a short real ray.")
	var bounded_end: Vector2 = kit.dorsal_aim_end(1.0,0.0)
	expect(bounded_end.x < enemy.global_position.x and bounded_end.x > player.global_position.x+100.0,
		"The bright line ends at the first target, instead of punching through it visually.")
	expect(main.global_position.is_equal_approx(player.global_position+Vector2(40,-25)),"Original flat collision lane unchanged.")
	expect(int(main._resolved_damage) >= base and main.damage_override == 0 and main.damage_kind == &"physical" and is_equal_approx(player.attack_duration,player.WEAPON_INTERVALS[0]),"Existing damage profile and cadence are used.")
	await frames(3)
	expect(rig.burst_command_atlas_cel(phase,kit.burn_elapsed,kit.dorsal_gesture_age()) >= 8 and not rig.uses_cast_sprite(),
		"The original Burst shot selects a firing cel without yanking the wrist.")
	expect(rig.command_rest_hand_offset(Vector2(71.0,95.0)).is_equal_approx(resting_hand),
		"The resting hand never reacts to the shot.")
	await frames(42)
	expect(enemy.hp < hp,"Visible ray and escorts still deliver real damage.")
	expect(rig.burst_command_atlas_cel(phase,kit.burn_elapsed,kit.dorsal_shot_age) == 0,
		"The raised hand stays held between shots and after recoil.")
	# Hold a slow weapon long enough to bridge two cadence boundaries.
	player.weapon = 2
	enemy.global_position.x = player.global_position.x+1400.0
	var shots_before: int = player.shot_count
	Input.action_press(&"attack_pc")
	await frames(4)
	var continuous := true
	var oldest: float = kit.dorsal_gesture_age()
	for i in 65:
		await frames(1)
		continuous = continuous and kit.dorsal_channel_active() and kit.dorsal_gesture_age() >= oldest
		oldest = kit.dorsal_gesture_age()
	Input.action_release(&"attack_pc")
	expect(continuous and player.shot_count >= shots_before+2,
		"Held fire never drops or restarts the arm cue between damage ticks, even on Magnum cadence.")
	await frames(14)
	expect(not kit.dorsal_channel_active(),"Releasing extinguishes the beam rather than leaving it latched.")
	player.weapon = 0
	enemy.global_position.x = 1700
	player.facing = -1.0
	player.touch_jump = true
	await frames(7)
	player.touch_aim_high = true
	player.fire()
	var aerial := projectiles().filter(func(shot: Node) -> bool: return shot.dorsal_beam and shot.direction < 0.0)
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
