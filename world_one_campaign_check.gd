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
	var world = preload("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(48)
	check(world.current_map == 1 and world.alise.is_on_floor(), "World 1-1 is the playable starting stage")
	check(world.boss.world_variant == 0 and world.boss.encounter_role() == &"esbirro"
		and world.boss.hp == world.boss.max_health() and world.boss.hp == 350
		and world.status_label.text.begins_with("Esbirros") and not world.gate.unlocked, "1-1 opens on a regular ivory unit, not a boss")
	var p: Vector2 = world.alise.position
	world.toggle_menu()
	check(world.menu.visible and world.arena.process_mode == Node.PROCESS_MODE_DISABLED, "map menu pauses gameplay without remaking the arena")
	await ticks(10)
	check(world.alise.position.is_equal_approx(p), "menu leaves the player's position alone")
	world.toggle_menu()
	var wanted_health := [350,350,350,500,500]
	check(world.PATROL_VARIANTS.size()==wanted_health.size(), "five regular foes")
	var cap := 0
	world.alise.set_physics_process(false)
	for i in range(wanted_health.size()):
		world.alise.position.x = world.PATROL_POSITIONS[mini(i+1,wanted_health.size()-1)]-140.0
		await ticks(3)
		cap = maxi(cap,world.live_foes.size())
		check(world.live_foes.size()<=2 and not world.live_foes.is_empty(),"bounded live encounter")
		var enemy = world.live_foes[0].node
		check(enemy.world_variant==world.PATROL_VARIANTS[i] and enemy.hp==wanted_health[i] and enemy.armor_protecting()==(i==4),
			"correct variant and exact health for each of five original foes")
		if i==0 and world.live_foes.size()==2:
			var other = world.live_foes[1].node
			check(is_instance_valid(other) and other!=enemy and other.flight_height>70,"two separate enemies with a visibly high Gryphon")
			enemy.mode = enemy.SLAM_READY
			check(not other._has_attack_slot(),"one committed telegraph at a time")
			enemy.mode = enemy.PURSUE
		enemy.accept_damage(10_000)
		await ticks(29)
		check(world.defeated==i+1,"each independent defeat counted once")
	check(cap==2,"two foes appear together")
	check(not world.won and world.gate.unlocked, "clearing the patrol opens the 1-1 exit, not an automatic victory")
	world.alise.position.x = world.EXIT_X
	await ticks(3)
	check(world.won and world.next_button.visible and world.cleared.has(1), "reaching the open exit completes 1-1")
	for i in [2,3,4]:
		world.play_map(i)
		await ticks(35)
		check(world.alise.is_on_floor() and world.seals.size() == 3 and not world.gate.unlocked, "traversal stage has floor, seals and exit")
		var patrol: Array = world.roaming_patrol
		check(patrol.size()==(3 if i==2 else 4),"traversal retains 3/4 members")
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
			check(foe.encounter_role()==&"esbirro" and foe.hp==encounter.hp and foe.world_variant==encounter.variant
				and get_nodes_in_group("training_boss").size()<=2,"proximity activates correct esbirros, up to two")
			foe.accept_damage(10_000)
			await ticks(28)
			check(world.defeated==j+1,"each traversal clear counts once")
			if j+1<patrol.size():
				check(not world.gate.unlocked,"exit stays guarded before final enemy")
		check(world.gate.unlocked and world.picked==3, "seals plus patrol unlock this exit")
		world.alise.position.x = world.EXIT_X
		await ticks(3)
		check(world.won and world.cleared.has(i), "unlocked exit completes only the current map")
	world.play_map(0)
	await ticks(38)
	check(world.current_map == 0 and world.alise.is_on_floor() and world.boss.hud.visible
		and world.boss.hud.text.begins_with("GÓLEM CATEDRAL") and get_nodes_in_group("training_boss").size() == 1, "original cathedral is intact and reachable from selector")
	if not failed:
		print("Mundo I: patrulla de cinco en 1-1; 3/4/4 encuentros por aproximación en 1-2/3/4; sellos, guardas y salida; Catedral original.")
	quit(1 if failed else 0)
