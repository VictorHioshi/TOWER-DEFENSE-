extends SceneTree

var failures := 0

func _initialize() -> void:
	check.call_deferred()

func expect(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",note)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func actor_in_view(hero: Node2D) -> bool:
	# Follow the living character, not the death effect left behind.
	var screen := hero.get_global_transform_with_canvas() * Vector2(0,-28)
	return root.get_visible_rect().grow(-8.0).has_point(screen)

func visible_body(rig_node: Node2D, hd: Node2D) -> bool:
	return (rig_node.is_visible_in_tree() and rig_node.modulate.a > 0.95) or (
		hd.body.is_visible_in_tree() and hd.body.modulate.a > 0.95 and
		(hd.body.self_modulate.a > 0.95 or hd.stationary_canvas.is_visible_in_tree()))

func check() -> void:
	var world := load("res://world_one_campaign.tscn").instantiate() as Node
	root.add_child(world)
	world.play_map(1)
	world.set_physics_process(false)
	var hero = world.alise
	var hd: Node2D = hero.get_node("HDVisual")
	var rig_node: Node2D = hero.get_node("Rig")
	var kit: Node = hero.get_node("CrimsonSkills")
	var attacker: Node
	for foe in get_nodes_in_group(&"training_boss"):
		foe.set_physics_process(false)
		if not is_instance_valid(attacker) and foe.hp > 0 and foe.world_variant == foe.KNIGHT:
			attacker = foe
	await ticks(24)
	hero.position.x = 1740.0
	hero.reset_physics_interpolation()
	await ticks(78)
	expect(actor_in_view(hero),"Alise is in camera near the far end of Puerta del Alba before combat.")
	kit.meter = 100.0
	expect(kit.try_cast(&"burst"),"Real Burst starts in campaign.")
	await ticks(31)
	expect(is_instance_valid(attacker),"A campaign Lancero is available for the strike.")
	if not is_instance_valid(attacker):
		quit(1)
		return
	var saved_hp: int = hero.health
	strike(attacker,hero)
	expect(hero.health < saved_hp and hero.health > 0,"Actual nonlethal campaign attack reduces HP.")
	for i in range(12):
		expect(visible_body(rig_node,hd) and actor_in_view(hero),"A nonlethal hit never hides the transformed Alise.")
		await ticks(1)
	await ticks(53)
	hero.health = 1
	strike(attacker,hero)
	expect(hero.health == hero.max_hp and is_equal_approx(hero.position.x,400.0),"The same fatal hit still follows the existing respawn rules.")
	expect(actor_in_view(hero),"The living Alise is inside the viewport on the exact respawn tick.")
	for i in range(14):
		expect(visible_body(rig_node,hd) and actor_in_view(hero),"Respawn has no visual gap through hitstop and fall.")
		await ticks(1)
	if failures == 0:
		print("PASS: real Lancero damage in Puerta del Alba, visible Burst hurt, camera follows fatal respawn immediately.")
	root.remove_child(world)
	world.queue_free()
	await process_frame
	quit(int(failures > 0))

func strike(attacker: Node, hero: Node2D) -> void:
	attacker.position = hero.position+Vector2(59.0,0.0)
	attacker.facing = -1.0
	attacker.attack_style = attacker.STAB
	attacker.mode = attacker.SLAM_READY
	attacker.clock = 5.0
	# Resolve an actual attack calculation, not a direct HP write.
	attacker._lancer_step(0.0,hero.global_position.x-attacker.global_position.x)
