extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",detail)

func ticks(count: int) -> void:
	for _i in count:
		await physics_frame

func verify() -> void:
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(48)
	check(world.current_map == 1 and world.alise.is_on_floor(), "World 1-1 is the playable starting stage")
	check(world.boss.world_variant == 0 and world.boss.encounter_role() == &"esbirro"
		and world.boss.hp == world.boss.max_health() and world.boss.hp == 350
		and world.status_label.text.begins_with("Oleada 1/3") and not world.gate.unlocked, "1-1 opens on a regular ivory unit, not a boss")
	var p: Vector2 = world.alise.position
	world.toggle_menu()
	check(world.menu.visible and world.arena.process_mode == Node.PROCESS_MODE_DISABLED, "map menu pauses gameplay without remaking the arena")
	await ticks(10)
	check(world.alise.position.is_equal_approx(p), "menu leaves the player's position alone")
	world.toggle_menu()
	var bounds: Vector2 = world.arena.get_node("WorldOneTerrain").playable_span()
	var span := bounds.y-bounds.x
	check(span >= 1644 and span <= 1747 and world.gate.position.x < bounds.y-75.0,
		"1-1 has a genuinely shorter playable span and reachable exit")
	for hero_x: float in [bounds.x+22.0,(bounds.x+bounds.y)*0.5,bounds.y-22.0]:
		var formation: Array = world.formation_slots(bounds,hero_x,hero_x,9)
		check(formation.size()==9,"full last-wave formation even at each wall")
		for spawn: float in formation:
			check(spawn >= bounds.x+90.0 and spawn <= bounds.y-90.0 and absf(spawn-hero_x)>=125.0,
				"edge-safe spawn outside Alise's proximity radius")
	var counts := [5,6,9]
	var wanted_health := [350,350,350,500,500]
	check(world.roaming_patrol.size()==20, "twenty total combatants")
	world.alise.set_physics_process(false)
	var cumulative := 0
	for wave in counts.size():
		check(world.wave_number==wave+1 and world.live_foes.size()==counts[wave]
			and get_nodes_in_group("training_boss").size()==counts[wave],
			"wave %d spawns every member together" % (wave+1))
		var snapshot: Array = world.live_foes.duplicate()
		if snapshot.size() != counts[wave]: break
		var slots := {}
		for i in snapshot.size():
			var enemy = snapshot[i].node
			check(not slots.has(enemy.position.x),"each wave slot has its own starting position")
			slots[enemy.position.x] = true
			check(enemy.position.x >= bounds.x+35.0 and enemy.position.x <= bounds.y-35.0
				and enemy.ground_min == bounds.x+35.0 and enemy.ground_max == bounds.y-35.0,
				"real wave and chase lane honor the shortened walls")
			if wave==0:
				check(enemy.world_variant==world.PATROL_VARIANTS[i] and enemy.hp==wanted_health[i],
					"first wave preserves exact original HP and variants")
			var special: bool = wave==2 and i==snapshot.size()-1
			check(enemy.encounter_role()==(&"especial" if special else &"esbirro"),"only the last actor is special")
			if special:
				check(enemy.hp==500 and enemy.armor_protecting() and enemy._lance_reach()>enemy.GUARD_REACH,
					"elite has armor and a distinct, longer attack")
				enemy.mode = enemy.SLAM_READY
				check(enemy.forecast_progress()>=0.0 and not snapshot[0].node._has_attack_slot(),
					"elite uses the same exclusive attack telegraph")
				enemy.mode = enemy.PURSUE
		for i in snapshot.size()-1:
			snapshot[i].node.accept_damage(10_000)
		await ticks(73)
		check(world.defeated==cumulative+snapshot.size()-1 and world.wave_number==wave+1 and not world.gate.unlocked
			and world.live_foes.size()==1,"last living foe prevents reinforcements and exit")
		snapshot.back().node.accept_damage(10_000)
		await ticks(49)
		cumulative += counts[wave]
		check(world.defeated==cumulative,"each casualty counted once")
	check(not world.won and world.gate.unlocked and world.defeated==20,"all three waves open the gate without automatically finishing")

	world.alise.position.x = world.gate.position.x
	await ticks(3)
	check(world.won and world.next_button.visible and world.cleared.has(1), "reaching the open exit completes 1-1")
	for i in [2,3,4]:
		world.play_map(i)
		await ticks(35)
		check(world.alise.is_on_floor() and world.seals.size() == 3 and not world.gate.unlocked, "traversal stage has floor, seals and exit")
		var patrol: Array = world.roaming_patrol
		check(patrol.size()==(3 if i==2 else 5 if i==3 else 4),"traversal retains originals and adds the 1-3 elite")
		check(get_nodes_in_group("training_boss").size()<=2,"only awake esbirros may intercept targeting")
		world.alise.set_physics_process(false)
		for seal in world.seals:
			world.alise.position = seal.position
			await ticks(2)
		check(not world.gate.unlocked and world.picked==3 and world.patrol_engaged,"seals alone cannot skip the patrol")
		for j in range(patrol.size()):
			var encounter: Dictionary = patrol[j]
			world.alise.position = Vector2(encounter.x-220,world.gate.position.y-50)
			await ticks(3)
			var foe = world.live_foes[0].node
			check(foe.encounter_role()==(&"especial" if encounter.variant==7 else &"esbirro") and foe.hp==encounter.hp and foe.world_variant==encounter.variant
				and get_nodes_in_group("training_boss").size()<=2,"proximity activates correct esbirros, up to two")
			foe.accept_damage(10_000)
			await ticks(28)
			check(world.defeated==j+1,"each traversal clear counts once")
			if j+1<patrol.size():
				check(not world.gate.unlocked,"exit stays guarded before final enemy")
		if i==4:
			check(not world.gate.unlocked,"Plaza traversal does not open the exit by itself")
			world.alise.position.x = world.gate.position.x-325
			await ticks(3)
			check(not world.gate.unlocked and is_instance_valid(world.final_golem),
				"1-4 seals and guards wake the final boss, not the exit")
			var final_boss = world.final_golem
			final_boss.accept_damage(10_000)
			await ticks(49)
			check(final_boss.phase==2 and final_boss.hp>0 and not world.gate.unlocked,
				"first phase cannot clear the boss gate")
			final_boss.accept_damage(10_000)
			await ticks(3)
			check(world.final_golem_defeated and not world.gate.unlocked,"Golem defeat does not skip Soberano")
			await ticks(55)
			var sovereign=world.soberano
			check(is_instance_valid(sovereign) and world.boss==sovereign and not world.gate.unlocked,"second boss appears after Golem")
			if not is_instance_valid(sovereign):quit(1);return
			sovereign.accept_damage(10_000)
			check(sovereign.raging() and sovereign.hp==sovereign.max_health()/2,"furia at half HP")
			await ticks(50)
			sovereign.accept_damage(10_000)
			await ticks(3)
			check(world.soberano_defeated and world.gate.unlocked,"both bosses defeated")
		if world.STAGE_BOSSES.has(i):
			check(not world.gate.unlocked,"stage boss still guards the exit")
			world.alise.position.x = world.gate.position.x-325
			await ticks(3)
			var guardian = world.stage_boss
			check(is_instance_valid(guardian) and guardian.is_boss and guardian.hp==world.STAGE_BOSSES[i].hp and not world.gate.unlocked,
				"approaching the exit wakes the stage boss with its own health")
			guardian.accept_damage(400)
			check(guardian.hp>0 and not world.gate.unlocked,"stage boss survives a big hit")
			guardian.accept_damage(10_000)
			await ticks(3)
		check(world.gate.unlocked and world.picked==3, "seals plus patrol and any final boss unlock this exit")
		world.alise.position.x = world.gate.position.x
		await ticks(3)
		check(world.won and world.cleared.has(i), "unlocked exit completes only the current map")
	world.play_map(0)
	await ticks(38)
	check(world.current_map == 0 and world.alise.is_on_floor() and world.boss.hud.visible
		and world.boss.hud.text.begins_with("GÓLEM CATEDRAL") and get_nodes_in_group("training_boss").size() == 1, "original cathedral is intact and reachable from selector")
	if not failed:
		print("Mundo I: oleadas 5/6/9 con un solo especial en 1-1; 3/5/4 encuentros por aproximación en 1-2/3/4; sellos, guardas y salida; Catedral original.")
	quit(1 if failed else 0)
