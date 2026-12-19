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

func assert_icon_atlas(hud: Node2D) -> void:
	var atlas_size: Vector2i = Vector2i(hud.ICON_ATLAS.get_size())
	check(atlas_size == Vector2i(1344, 756), "HUD preserves the native icon sheet dimensions")
	var atlas_bounds := Rect2i(Vector2i.ZERO, atlas_size)
	var expected: Array[Vector2i] = [
		Vector2i(251, 431), Vector2i(531, 431), Vector2i(812, 431),
		Vector2i(1093, 431), Vector2i(812, 230), Vector2i(672, 632),
		Vector2i(953, 632), Vector2i(390, 632), Vector2i(531, 230)
	]
	var seen: Dictionary = {}
	for slot in expected.size():
		var region: Rect2i = hud.skill_icon_region(slot)
		check(region.size == Vector2i(174, 174) and atlas_bounds.encloses(region), "icon %d has an in-bounds crop" % slot)
		check(region.get_center() == expected[slot] and not seen.has(region), "icon %d retains its exact intended mapping" % slot)
		seen[region] = true

func run() -> void:
	root.size = Vector2i(1280, 720)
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
	for hidden_slot in [7, 8]:
		check(not hud.is_slot_visible(hidden_slot), "special hidden without active Burst")
		check(hud.slot_at(hud.slot_rect(hidden_slot).get_center()) < 0, "invisible ability has no touch hit region")
		_send_touch(hud.slot_rect(hidden_slot).get_center(), 6)
		_send_touch(hud.slot_rect(hidden_slot).get_center(), 6, false)
	await process_frame
	check(skills.calls == before, "tapping former special locations cannot cast")
	skills.meter = 100.0
	_send_touch(hud.slot_rect(6).get_center())
	await process_frame
	check(hud.action_succeeded and skills.last == &"burst" and skills.burst_left == 9.0, "touch activates charged Burst")
	for unlocked_slot in [7, 8]:
		check(hud.is_slot_visible(unlocked_slot) and hud.slot_at(hud.slot_rect(unlocked_slot).get_center()) == unlocked_slot,
			"special appears and accepts touch during Burst")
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
	var safe_viewport := Rect2(0.0, 0.0, 1280.0, 720.0)
	var fight_center := Rect2(145.0, 120.0, 825.0, 480.0)
	for i in range(hud.SLOT_COUNT):
		var region: Rect2 = hud.slot_rect(i)
		check(safe_viewport.encloses(region) and not region.intersects(fight_center), "ability %d stays on an edge" % i)
		for j in range(i):
			check(not region.intersects(hud.slot_rect(j)), "ability hit regions never overlap")
	skills.burst_left = 0.0
	await process_frame
	check(not hud.is_slot_visible(7) and not hud.is_slot_visible(8), "special buttons hide again after Burst")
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
	assert_icon_atlas(real_hud)
	for action in joystick.ACTIONS:
		var target: Rect2 = joystick.action_rect(action)
		check(safe_viewport.encloses(target) and not target.intersects(fight_center), "primary touch action stays on screen and out of combat center")
		for i in range(real_hud.SLOT_COUNT):
			check(not target.intersects(real_hud.slot_rect(i)), "skills do not overlap primary touch actions")
	check(joystick.action_rect(&"ataque").size.x > joystick.action_rect(&"arma").size.x, "primary attack is largest")
	stage.get_node("Golem").set_physics_process(false)
	var starting_weapon: int = motor.weapon
	_send_touch(Vector2(301, 86), 10)
	_send_touch(Vector2(301, 86), 10, false)
	await process_frame
	check(motor.weapon == starting_weapon, "removed weapon tabs have no lingering touch action")
	_send_touch(joystick.action_rect(&"arma").get_center(), 10)
	_send_touch(joystick.action_rect(&"arma").get_center(), 10, false)
	await process_frame
	check(motor.weapon == (starting_weapon + 1) % 3, "new ARMA control cycles exactly one weapon")
	_send_key(KEY_Q)
	await process_frame
	check(motor.weapon == (starting_weapon + 2) % 3, "Q still cycles weapon")
	_send_touch(Vector2(150, 570), 11)
	_send_drag(Vector2(216, 570), 11)
	await process_frame
	check(joystick.finger == 11 and motor.touch_axis > 0.7, "training joystick accepts held movement")
	_send_touch(real_hud.slot_rect(5).get_center(), 12)
	await process_frame
	check(real_hud.skills.shield_left > 0.0, "skill panel casts shield in the actual training scene")
	check(joystick.finger == 11 and motor.touch_axis > 0.7, "cast does not release the other finger's movement")
	_send_touch(joystick.action_rect(&"ataque").get_center(), 13)
	await process_frame
	check(joystick.attack_finger == 13 and joystick.finger == 11, "attack hold and joystick coexist")
	_send_touch(joystick.action_rect(&"ataque").get_center(), 13, false)
	_send_touch(real_hud.slot_rect(5).get_center(), 12, false)
	_send_touch(Vector2(216, 570), 11, false)
	await process_frame
	check(joystick.finger == -1 and is_zero_approx(motor.touch_axis), "original joystick releases normally")
	if failures == 0:
		print("PASS: nine edge icons, conditional Burst, ARMA and Q, real simultaneous movement + skills + held attack")
	quit(1 if failures else 0)
