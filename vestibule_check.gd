extends SceneTree
## Title, touch reactions, photo mode and chosen hour of the living hall.
var failed := false
func _initialize() -> void:
	verify.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",label)
func frames(n: int) -> void:
	for i in n:
		await process_frame
func press(at: Vector2, to := Vector2.INF) -> void:
	for down in [true,false]:
		if not down and to.is_finite():
			for i in 6:
				var m := InputEventMouseMotion.new()
				m.position = at.lerp(to,float(i+1)/6.0)
				m.button_mask = MOUSE_BUTTON_MASK_LEFT
				Input.parse_input_event(m)
				Input.flush_buffered_events()
			at = to
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await frames(3)
func verify() -> void:
	root.size = Vector2i(1560,720)
	var p = root.get_node("Progression")
	p.load_from("user://vestibule_%d.cfg" % OS.get_process_id())
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	await frames(3)
	var hall = world.lobby
	hall.bond.path = "user://vinculo_%d.cfg" % OS.get_process_id()
	hall.bond.points = 0
	hall.bond._today = 0
	hall.show_title()
	await frames(3)
	check(hall.on_title() and not hall.content.visible,"the title waits alone")
	await press(Vector2(400,560))
	await frames(100)
	check(not hall.on_title() and hall.content.visible and hall.speech.visible and hall.bond.points == 1,"one tap enters and Alise greets")
	hall.stage.look_goal = 0.0
	var hero: Control = hall.stage.hero
	await press(hero.global_position+hero.size*Vector2(0.5,0.09))
	check(hall.stage._lids_hold > 0.0 and hall.bond.points == 2,"touching her hair closes her eyes")
	await press(hero.global_position+hero.size*Vector2(0.88,0.49))
	check(hall.stage._flash_left > 0.0 and not hall.stage._shot_left,"touching a pistol fires it")
	check(world.current_map == -1 and not world.menu.visible,"reactions never start a mission")
	for i in 20:
		hall.stage.react(&"alise")
	check(hall.bond.points == hall.bond.DAILY_LIMIT and hall.bond.rank() == 1,"small talk has a daily limit and raises the rank")
	await press(Vector2(200,330),Vector2(700,330))
	check(hall.stage.look_goal < -0.2,"dragging looks around the plaza")
	hall.view_button.pressed.emit()
	await frames(2)
	check(not hall.next_button.is_visible_in_tree() and hall.view_button.is_visible_in_tree(),"photo mode hides the interface and can return")
	hall.view_button.pressed.emit()
	await frames(2)
	check(hall.next_button.is_visible_in_tree(),"interface returns")
	hall.hour_button.pressed.emit()
	var copy = hall.BOND.new()
	copy.path = hall.bond.path
	copy.load_file()
	check(copy.hour_mode == 1 and copy.points == hall.bond.points,"hour and bond survive a reload")
	hall.stage.gate_pressed.emit()
	await frames(2)
	check(world.menu.visible or hall.in_roster,"the great gate leads to the expeditions")
	DirAccess.remove_absolute(hall.bond.path)
	if not failed:
		print("Verified title, greeting, hair, pistol, daily bond, panorama, photo mode, hour and gate.")
	quit(int(failed))
