extends SceneTree

const STRIP := preload("res://crimson_skills_hud.gd")
var failures := 0

class FixtureSkills extends Node:
	var meter := 80.0
	var burst_left := 0.0
	var shield_left := 0.0
	var reload_left := 0.0
	var last := &""
	var calls := 0
	var cooldowns: Dictionary = {}

	func cooldown_left(id: StringName) -> float:
		return cooldowns.get(id, 0.0)

	func try_cast(id: StringName) -> bool:
		last = id
		calls += 1
		if cooldown_left(id) > 0.0:
			return false
		if id == &"burst":
			if meter < 100.0 or burst_left > 0.0:
				return false
			burst_left = 9.0
			meter = 0.0
		if id in [&"rafaga", &"embestida"] and burst_left <= 0.0:
			return false
		return true

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL: ", detail)
		failures += 1

func _send_key(key: Key, echo: bool = false, modified: bool = false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	event.ctrl_pressed = modified
	Input.parse_input_event(event)

func _send_touch(position: Vector2, index: int = 2, pressed: bool = true, device: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = root.get_final_transform() * position
	event.pressed = pressed
	event.device = device
	Input.parse_input_event(event)

func _send_drag(position: Vector2, index: int) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = root.get_final_transform() * position
	Input.parse_input_event(event)

func _send_mouse(position: Vector2, device: int = 0) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_final_transform() * position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.device = device
	Input.parse_input_event(event)

func run() -> void:
	var local := Node2D.new()
	root.add_child(local)
	var skills := FixtureSkills.new()
	skills.name = "FixtureSkills"
	local.add_child(skills)
	var hud := STRIP.new()
	hud.skills_path = ^"../FixtureSkills"
	local.add_child(hud)
	await process_frame
	var keys: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_B, KEY_7, KEY_8]
	var expected: Array[StringName] = [
		&"reticula", &"ascuas", &"recarga", &"danza", &"ejecucion", &"escudo",
		&"burst", &"rafaga", &"embestida"
	]
	for i in keys.size():
		var before := skills.calls
		_send_key(keys[i])
		await process_frame
		check(skills.last == expected[i] and skills.calls == before + 1, "key %d reaches correct ability once" % i)
		check(hud.action_succeeded == (i < 6), "burst actions are gated while meter is not full")
	var before := skills.calls
	_send_key(KEY_1, true)
	_send_key(KEY_2, false, true)
	_send_key(KEY_J)
	await process_frame
	check(skills.calls == before, "echo, modifier and gameplay keys untouched")
	skills.meter = 100.0
	_send_touch(hud.slot_rect(6).get_center())
	await process_frame
	check(hud.action_succeeded and skills.last == &"burst" and skills.burst_left == 9.0, "touch activates charged Burst")
	_send_touch(hud.slot_rect(6).get_center(), 2, false)
	_send_touch(Vector2(150, 570), 3) # existing joystick geography
	_send_touch(Vector2(1160, 535), 4) # jump button
	await process_frame
	check(skills.calls == before + 1, "releases and surrounding control presses do not cast")
	_send_mouse(hud.slot_rect(7).get_center(), InputEvent.DEVICE_ID_EMULATION)
	await process_frame
	check(skills.calls == before + 1, "emulated duplicate pointer ignored")
	_send_mouse(hud.slot_rect(7).get_center())
	await process_frame
	check(skills.calls == before + 2 and skills.last == &"rafaga" and hud.action_succeeded, "mouse casts unlocked Ráfaga exactly once")
	skills.cooldowns[&"embestida"] = 2.2
	_send_touch(hud.slot_rect(8).get_center(), 5)
	await process_frame
	check(not hud.action_succeeded and hud.action_result.begins_with("Disponible"), "touch shows the cooldown rejection")
	check(hud.slot_at(Vector2(160, 150)) < 0, "5–8 px card gutters are not buttons")
	check(hud.slot_rect(8).end.x <= 1280.0 and hud.slot_rect(8).end.y < 230.0, "all skill cards stay above the playfield")
	for index in [2, 3, 4, 5]:
		_send_touch(Vector2(0, 0), index, false)
	local.queue_free()
	await process_frame
	var training_scene := load("res://training.tscn") as PackedScene
	if not is_instance_valid(training_scene):
		check(false, "training scene can be loaded")
		quit(1)
		return
	var stage := training_scene.instantiate()
	root.add_child(stage)
	await process_frame
	var real_hud = stage.get_node("HUD/CrimsonHUD")
	var joystick = stage.get_node("HUD/Touch")
	var motor = stage.get_node("Alise")
	check(real_hud.skills == motor.get_node("CrimsonSkills"), "scene connects HUD to physical skill controller")
	stage.get_node("Golem").set_physics_process(false)
	_send_touch(Vector2(150, 570), 11)
	_send_drag(Vector2(216, 570), 11)
	await process_frame
	check(joystick.finger == 11 and motor.touch_axis > 0.7, "training joystick accepts held movement")
	_send_touch(real_hud.slot_rect(5).get_center(), 12)
	await process_frame
	check(real_hud.skills.shield_left > 0.0, "skill panel casts shield in the actual training scene")
	check(joystick.finger == 11 and motor.touch_axis > 0.7, "cast does not release the other finger's movement")
	_send_touch(real_hud.slot_rect(5).get_center(), 12, false)
	_send_touch(Vector2(216, 570), 11, false)
	await process_frame
	check(joystick.finger == -1 and is_zero_approx(motor.touch_axis), "original joystick releases normally")
	if failures == 0:
		print("PASS: all Crimson HUD inputs, Burst and cooldown states, real simultaneous joystick + skill touch")
	quit(1 if failures else 0)
