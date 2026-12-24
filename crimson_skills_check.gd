extends SceneTree

var failed := false
var seen: Dictionary = {}
var player
var boss
var kit
var guard_events: Array[Dictionary] = []

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", message)

func ticks(n: int) -> void:
	for _i in range(n):
		await physics_frame

func by_player(offset: float, hp: int = -1) -> void:
	boss.global_position.x = player.global_position.x + offset
	if hp >= 0:
		boss.hp = hp

func verify() -> void:
	root.get_node("Progression").set("_crit_roll_for_test", 0.99)
	var stage: Node = load("res://training.tscn").instantiate()
	root.add_child(stage)
	player = stage.get_node("Alise")
	boss = stage.get_node("Golem")
	kit = player.get_node_or_null("CrimsonSkills")
	if kit == null:
		expect(false, "Training scene must wire the real CrimsonSkills node.")
		quit(1)
		return
	kit.ability_fx.connect(func(id: StringName, _origin: Vector2, _target: Vector2, _direction: float): seen[id] = seen.get(id, 0) + 1)
	kit.shield_guarded.connect(func(at: Vector2, direction: float):
		guard_events.append({"at": at, "dir": direction}))
	boss.set_physics_process(false)
	await ticks(38)
	expect(is_equal_approx(kit.meter, 60.0), "Training meter must start at 60.")
	expect(not kit.try_cast(&"burst") and not kit.try_cast(&"rafaga") and not kit.try_cast(&"embestida"), "Burst or its skills unlocked without sufficient charge.")
	expect(not kit.try_cast(&"missing"), "Unknown skill accepted.")
	by_player(315.0, 600)
	expect(kit.try_cast(&"reticula") and boss.hp == 600, "Retícula must lock before damaging the target.")
	expect(not kit.try_cast(&"reticula"), "Repeated Reticula bypassed cooldown.")
	await ticks(45)
	expect(boss.hp == 564 and kit.meter > 60.0, "Four Retícula rounds did not preserve 36 damage and confirmed charge.")

	by_player(370.0, 564)
	expect(kit.try_cast(&"ascuas") and boss.hp == 564, "Ascuas must telegraph before damage.")
	await ticks(15)
	expect(boss.hp == 564, "Ascuas damaged too early.")
	await ticks(58)
	expect(boss.hp == 520 and is_equal_approx(kit.meter,60.0+80.0*kit.METER_GAIN), "Four localized Ascuas pulses or confirmed meter were missing.")
	await ticks(9)

	by_player(1500.0)
	var prior: float = kit.cooldown_left(&"reticula")
	expect(kit.try_cast(&"recarga") and kit.reload_left > 3.0 and kit.cooldown_left(&"reticula") < prior - 1.4, "Recarga did not improve its distinct cooldown.")
	player.weapon = 1
	player.touch_attack = true
	await ticks(1)
	var shot_count: int = player.shot_count
	expect(is_equal_approx(player.attack_duration, 0.12 * 0.74), "Recarga did not accelerate accepted shots.")
	player.switch_weapon()
	player.touch_attack = true
	await ticks(1)
	expect(player.shot_count == shot_count, "Switching weapon bypassed the accelerated fire gate.")
	await ticks(11)

	by_player(105.0, 520)
	expect(kit.try_cast(&"danza") and boss.hp == 488, "Danza did not damage the close target.")
	await ticks(9)
	by_player(195.0, 100)
	expect(kit.try_cast(&"ejecucion") and boss.hp == 100, "Execution did not give a warning window.")
	await ticks(27)
	expect(boss.hp == 0, "Execution did not finish the low-health practice target.")
	await ticks(9)

	expect(kit.try_cast(&"escudo") and kit.shield_left > 4.0, "Shield did not arm.")
	var health: int = player.health
	player.receive_hit(20, player.global_position + Vector2(90,-16))
	expect(player.health == health and is_zero_approx(kit.shield_left), "Shield did not absorb and consume exactly one hit.")
	expect(guard_events.size() == 1 and guard_events[0].at.x > player.global_position.x + 58.0
		and guard_events[0].dir > 0.0, "Boosted shell did not report its real right-side contact.")
	player.receive_hit(20, player.global_position - Vector2(90,16))
	expect(player.health == health - 20 and guard_events.size() == 1, "Second hit was incorrectly absorbed.")
	await ticks(12)

	# Re-arm the practice mannequin so the new genuine Execution kill does
	# not leave the Burst snapshot with no live target.
	by_player(220.0, 600)
	kit.meter = 100.0
	expect(kit.try_cast(&"burst") and kit.burst_left > 8.9 and is_zero_approx(kit.meter), "Burst did not spend all charge.")
	expect(not kit.try_cast(&"burst"), "Burst was refreshable.")
	by_player(220.0, 600)
	expect(kit.try_cast(&"rafaga") and not kit.try_cast(&"rafaga"), "Twin shot did not unlock or ignored its cooldown.")
	await ticks(39)
	expect(boss.hp == 512 and is_zero_approx(kit.meter), "Both charged trajectories should hit once, without charging Burst during Burst.")
	await ticks(9)

	by_player(112.0, 538)
	var before: float = player.global_position.x
	var burn_before: int = kit.burn_targets[boss.get_instance_id()].dealt
	expect(kit.try_cast(&"embestida") and not kit.try_cast(&"embestida"), "Crimson dash did not start or ignored its cooldown.")
	await ticks(34)
	var burn_during_dash: int = int(kit.burn_targets[boss.get_instance_id()].dealt) - burn_before
	expect(boss.hp + burn_during_dash == 449 and player.global_position.x > before + 80.0, "Crimson dash failed to move or damage exactly once.")
	await ticks(560)
	expect(is_zero_approx(kit.burst_left) and not kit.try_cast(&"rafaga") and not kit.try_cast(&"embestida"), "Burst actions stayed active after expiration.")
	for id in kit.COOLDOWNS:
		expect(seen.has(id), "A gameplay ability did not dispatch its distinct VFX event: "+String(id))
	player.souls.souls.clear() # The executed mannequin left one; not under test here.
	by_player(-300.0, 500)
	expect(kit.try_cast(&"reticula") and boss.hp == 500 and is_zero_approx(kit.meter), "A missed reticle damaged a boss behind Alise or earned meter.")
	by_player(170.0, 500)
	player.weapon = 0
	player.touch_attack = true
	await ticks(22)
	expect(boss.hp == 488 and kit.meter > 1.5, "A real ordinary hit did not restore meter once Burst ended.")
	print("Crimson kit: 9 FX IDs, 6 unique basic abilities, confirmed meter, 9-second Burst, paired shots, damaging dash.")
	quit(1 if failed else 0)
