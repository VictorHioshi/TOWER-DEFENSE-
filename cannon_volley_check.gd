extends SceneTree
## Real Godot input path: held normal fire, crouch, and the separate Burst skill.

const SHOT := preload("res://training_shot.gd")
var failed := false
var stage: Node
var player
var kit
var boss
var volleys: Array[Dictionary] = []
var hits := 0

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, context: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", context)

func ticks(n: int) -> void:
	for _i in range(n):
		await physics_frame

func projectiles() -> Array[Node]:
	var output: Array[Node] = []
	for sibling in stage.get_children():
		if sibling.get_script() == SHOT:
			output.append(sibling)
	return output

func fire_for(tick_count: int) -> void:
	for _i in range(tick_count):
		player.touch_attack = true
		await physics_frame

func verify() -> void:
	root.get_node("Progression").set("_crit_roll_for_test", 0.99)
	stage = load("res://training.tscn").instantiate()
	root.add_child(stage)
	player = stage.get_node("Alise")
	boss = stage.get_node("Golem")
	kit = player.get_node("CrimsonSkills")
	boss.set_physics_process(false)
	boss.position.x = 1850
	kit.cannon_volley.connect(func(a: Vector2, b: Vector2, d: float):
		var both_correct: bool = a.is_equal_approx(kit.cannon_nozzle(0, d)) and b.is_equal_approx(kit.cannon_nozzle(1, d))
		volleys.append({"a": a, "b": b, "d": d, "correct": both_correct})
	)
	kit.cannon_hit.connect(func(_at: Vector2,_d: float): hits += 1)
	await ticks(36)
	player.weapon = 1
	await fire_for(1)
	expect(player.shot_count == 1 and projectiles().size() == 1 and volleys.is_empty(), "Normal fire outside Burst emitted a ghost volley.")
	await ticks(48)

	kit.meter = 100.0
	expect(kit.try_cast(&"burst"), "Burst did not activate.")
	var initial_number: int = player.shot_count
	await fire_for(1)
	var shots := projectiles()
	expect(player.shot_count == initial_number + 1 and volleys.size() == 1 and shots.size() == 3, "One accepted shot must produce its normal round and exactly two passive rounds.")
	if shots.size() == 3 and volleys.size() == 1:
		var first := volleys[0]
		expect(first.correct and first.d > 0.0 and first.a.x != first.b.x and first.a.y != first.b.y, "Rifle volley did not originate at both distinct right-facing nozzles.")
		expect(not shots[0].phantom_cannon and shots[1].phantom_cannon and shots[2].phantom_cannon, "Projectile channels not distinguishable.")
		expect(shots[1].cannon_start.is_equal_approx(first.a) and shots[2].cannon_start.is_equal_approx(first.b), "Cannon projectile origins differ from visual nozzles.")
		await ticks(8)
		expect(absf(shots[1].global_position.y - shots[1].cannon_lane_y) < 0.01, "Flying cannon round failed to line up with the normal trajectory.")
	else:
		await ticks(8)
	await ticks(48)

	var previous_count: int = player.shot_count
	var previous_volley := volleys.size()
	await fire_for(24)
	var held_count: int = player.shot_count - previous_count
	expect(held_count == 3 and volleys.size() == previous_volley + held_count and is_equal_approx(player.attack_duration, player.WEAPON_INTERVALS[1]), "Holding the rifle altered cadence or emitted a recursive volley.")
	await ticks(50)

	boss.position.x = player.position.x - 215.0
	boss.hp = 600
	var key: int = boss.get_instance_id()
	var burn_before: int = kit.burn_targets[key].dealt
	player.weapon = 2
	player.facing = -1.0
	player.touch_crouch = true
	await ticks(7)
	var strikes_before: int = player.combat_fx.confirmed_hits
	await fire_for(1)
	var last := volleys.back() as Dictionary
	var left_shots := projectiles().filter(func(s: Node): return s.phantom_cannon)
	expect(player.is_crouching and last.correct and last.d < 0.0 and left_shots.size() == 2, "Left-facing crouched fire lost the cannon volley.")
	if left_shots.size() == 2:
		expect(is_equal_approx(left_shots[0].cannon_lane_y, player.global_position.y - 25.0 + player.CROUCH_MUZZLE_DROP), "Crouched phantom convergence did not use the lower lane.")
	await ticks(35)
	var burn_during_volley: int = int(kit.burn_targets[key].dealt) - burn_before
	expect(boss.hp + burn_during_volley == 558 and hits == 2 and player.combat_fx.confirmed_hits == strikes_before + 1, "A normal Magnum + two 3-damage cannon hits should apply Burst to each round but retain only one normal hitstop.")
	expect(is_zero_approx(kit.meter), "Passive cannon hits recharged Burst.")
	await ticks(12)

	# The manual charged skill stays two independent 26-damage shots.
	var old_volleys := volleys.size()
	var old_count: int = player.shot_count
	var hp_before_manual: int = boss.hp
	burn_before = int(kit.burn_targets[key].dealt)
	expect(kit.try_cast(&"rafaga"), "Manual Ráfaga no longer works during Burst.")
	var manual := projectiles().filter(func(s: Node): return s.crimson_enhanced)
	expect(manual.size() == 2 and manual[0].damage_override == 26 and manual[1].damage_override == 26, "Ráfaga did not retain its original twin charge.")
	if manual.size() == 2:
		for i in range(2):
			var at: Vector2 = kit.cannon_nozzle(i, player.facing)
			expect(manual[i].cannon_start.is_equal_approx(at) and manual[i].global_position.is_equal_approx(at)
				and not manual[i].phantom_cannon and is_equal_approx(manual[i].cannon_converge_distance, 83.0),
				"Manual Ráfaga did not start at the mirrored floating muzzle.")
		expect(not is_equal_approx(manual[0].cannon_lane_y, manual[1].cannon_lane_y), "Manual Ráfaga merged its two lanes.")
	expect(volleys.size() == old_volleys and player.shot_count == old_count, "Ráfaga triggered a recursive passive or consumed a normal shot.")
	await ticks(43)
	var burn_during_manual: int = int(kit.burn_targets[key].dealt) - burn_before
	expect(hp_before_manual - boss.hp - burn_during_manual == 62, "Manual Ráfaga should apply the 20% Pistolero Burst bonus to each shot.")
	kit.burst_left = 0.0
	boss.position.x = 1850
	await fire_for(1)
	expect(projectiles().size() == 1 and volleys.size() == old_volleys, "Cannon pair did not stop with Burst.")
	print("Cannon volley: exactly 2 per accepted normal shot; scoped to Burst; both facings, crouch, honest hit damage, separate Ráfaga.")
	quit(1 if failed else 0)
