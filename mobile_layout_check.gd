extends SceneTree
## Responsive UI test on the same scene and touch entry as the exported game.
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", why)

func test_tap(local_at: Vector2, index: int, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = root.get_final_transform() * local_at
	ev.pressed = pressed
	root.push_input(ev)

func verify() -> void:
	var scene: Node = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var touch = scene.get_node("HUD/Touch")
	var hud = scene.get_node("HUD/CrimsonHUD")
	var motor = scene.get_node("Alise")
	var boss = scene.get_node("Golem")
	root.size = Vector2i(1280,720)
	await process_frame
	var base_j: Rect2 = touch.action_rect(&"salto")
	var base_skill: Rect2 = hud.slot_rect(4)
	var base_left: Rect2 = hud.slot_rect(0)
	var base_boss_pos: Vector2 = boss.hud.position
	# Test resize while two fingers are held; neither action may stick when rotating.
	test_tap(touch.rest_origin(), 3, true)
	test_tap(touch.action_rect(&"ataque").get_center(), 4, true)
	expect(touch.finger == 3 and touch.attack_finger == 4, "baseline multitouch did not register")
	root.size = Vector2i(1600,720)
	await process_frame
	var logical := root.get_visible_rect().size
	expect(logical.x >= 1598.0 and is_equal_approx(logical.y,720.0), "game canvas did not expand to phone-wide view")
	expect(touch.finger == -1 and touch.attack_finger == -1, "held actions survived resize")
	expect(touch.action_rect(&"salto").position.is_equal_approx(base_j.position + Vector2(320,0)),
		"the right thumb controls lost their edge anchor")
	expect(hud.slot_rect(4).position.is_equal_approx(base_skill.position+Vector2(320,0)) and hud.slot_rect(0) == base_left,
		"the skill columns did not follow opposite edges")
	expect(boss.hud.position.x > base_boss_pos.x, "the boss status did not recenter")
	var previous: int = motor.weapon
	test_tap(touch.action_rect(&"arma").get_center(), 7, true)
	test_tap(touch.action_rect(&"arma").get_center(), 7, false)
	expect(motor.weapon == (previous + 1) % 3, "resized on-screen weapon button was drawn but not clickable")
	test_tap(hud.slot_rect(0).get_center(),8,true)
	test_tap(hud.slot_rect(0).get_center(),8,false)
	expect(hud.last_slot == 0 and hud.action_succeeded, "resized skill input did not reach Godot")
	root.size = Vector2i(540,1000)
	await process_frame
	var vertical := root.get_visible_rect()
	expect(vertical.size.y > 720 and vertical.encloses(touch.action_rect(&"dash")),
		"portrait rotation clipped the bottom controls")
	expect(touch.joystick_zone().has_point(touch.rest_origin()), "portrait joystick display mismatched hit area")
	root.size = Vector2i(1280,720)
	await process_frame
	expect(touch.action_rect(&"salto") == base_j and hud.slot_rect(4) == base_skill,
		"HUD layout failed to restore after rotation")
	print("Mobile layout: expanded 20:9 world; touch anchors, simultaneous input, safe orientation change.")
	quit(1 if failed else 0)
