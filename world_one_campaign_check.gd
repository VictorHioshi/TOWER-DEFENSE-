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
	check(world.boss.world_variant == 0 and world.boss.hp > 0 and world.status_label.text.begins_with("Duelo 1/2"), "ivory knight starts the first encounter")
	var p: Vector2 = world.alise.position
	world.toggle_menu()
	check(world.menu.visible and world.arena.process_mode == Node.PROCESS_MODE_DISABLED, "map menu pauses gameplay without remaking the arena")
	await ticks(10)
	check(world.alise.position.is_equal_approx(p), "menu leaves the player's position alone")
	world.toggle_menu()
	world.boss.hp = 0
	await ticks(72)
	check(world.boss.world_variant == 1 and world.boss.hp > 0 and world.status_label.text.begins_with("Duelo 2/2"), "first victory unlocks a living griffin encounter in place")
	world.boss.hp = 0
	await ticks(55)
	check(world.won and world.next_button.visible and world.cleared.has(1), "both 1-1 victories unlock the exit")
	for i in [2,3,4]:
		world.play_map(i)
		await ticks(35)
		check(world.alise.is_on_floor() and world.seals.size() == 3 and not world.gate.unlocked, "traversal stage has floor, seals and exit")
		check(get_nodes_in_group("training_boss").is_empty(), "traversal stage does not invent bosses")
		world.alise.set_physics_process(false)
		for seal in world.seals:
			world.alise.position = seal.position
			await ticks(2)
		check(world.gate.unlocked and world.picked == 3, "each seal can be collected exactly once")
		world.alise.position.x = world.EXIT_X
		await ticks(3)
		check(world.won and world.cleared.has(i), "unlocked exit completes only the current map")
	world.play_map(0)
	await ticks(38)
	check(world.current_map == 0 and world.alise.is_on_floor() and world.boss.hud.visible
		and world.boss.hud.text.begins_with("GÓLEM CATEDRAL") and get_nodes_in_group("training_boss").size() == 1, "original cathedral is intact and reachable from selector")
	if not failed:
		print("Mundo I: cuatro mapas, dos duelos persistentes en 1-1, sellos/salidas y Catedral original.")
	quit(1 if failed else 0)
