extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",label)

func frames(count: int) -> void:
	for i in count:
		await process_frame

func verify() -> void:
	root.size = Vector2i(1140,513)
	var p: Node = root.get_node("Progression")
	var save := "user://departure_check_%d.cfg" % OS.get_process_id()
	p.load_from(save)
	p.set_lancer_support(true)
	var world = load("res://main_menu.tscn").instantiate()
	root.add_child(world)
	await frames(3)
	check(world.lobby.visible and not world.departure.visible,"lobby is not hidden by loading on startup")
	world.lobby.show_roster()
	world.lobby._select_alise()
	world._open_lobby_maps()
	world.menu.find_child("WorldMap4",true,false).pressed.emit()
	check(world.loading_map and world.departure.visible and world.current_map == -1,"mission card shows departure before entering")
	check(world.departure.destination.text.contains("Plaza del Sol") and world.departure.party.text.contains("LANCERO"),"real destination and selected ally")
	check(world.departure.tip.text.contains("abertura") and world.departure.poster.texture == world.departure.ART[3],"stage-specific advice and unstretched poster")
	world._depart(1)
	await frames(5)
	check(world.current_map == 4 and not world.loading_map and is_instance_valid(world.alise.team_companion),"double taps cannot replace the selected mission")
	check(world.arena.process_mode == Node.PROCESS_MODE_INHERIT and world.departure.mouse_filter == Control.MOUSE_FILTER_IGNORE,"no extra wait or input blocker after preparation")
	await frames(20)
	check(not world.departure.visible and world.departure.poster.texture == null,"reveal cleans up presentation")
	var existing: Node = world.arena
	world._depart(2)
	check(existing.process_mode == Node.PROCESS_MODE_DISABLED,"old arena pauses for the handoff")
	await frames(5)
	check(world.current_map == 2 and p.total_xp == 0,"stage changes without awarding XP")
	world._open_lobby()
	p.set_lancer_support(false)
	world._depart(1)
	check(world.departure.party.text == "ALISE" and not world.departure.tip.text.contains("Lancero"),"solo journey never advertises an unequipped ally")
	await frames(5)
	check(world.current_map == 1 and not is_instance_valid(world.alise.team_companion),"solo combat unchanged")
	DirAccess.remove_absolute(save)
	if not failed:
		print("Verified actual lobby mission departure, double taps, stage tips, ally and input release.")
	quit(int(failed))
