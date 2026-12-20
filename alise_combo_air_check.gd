extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(value: bool, info: String) -> void:
	if not value:
		failed = true
		printerr("FAIL: ",info)

func ticks(n: int) -> void:
	for _i in n:
		await physics_frame

func key(which: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = which
	event.physical_keycode = which
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(index: int, pos: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func move_finger(index: int, pos: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = pos
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func verify() -> void:
	root.size = Vector2i(1280,720)
	root.get_node("Progression").set("_crit_roll_for_test",0.99)
	var world = load("res://world_one_campaign.tscn").instantiate()
	# This fixture exercises the unrestricted practice inputs / legacy animation path.
	world.set("weapon_specializations_enabled",false)
	root.add_child(world)
	await ticks(65)
	var player = world.alise
	var hud = world.arena.get_node("HUD/Touch")
	check(hud.recommended_combo_action() == &"", "no button pulses before a real combo")
	var target = world.boss
	for entry in world.live_foes:
		var enemy: Node2D = entry.node
		enemy.set_physics_process(false)
		if enemy != target:
			enemy.position.x = 1960.0
	player.position.x = 790.0
	player.reset_physics_interpolation()
	await ticks(4)
	target.position.x = 956.0
	var initial_hp: int = target.hp
	var floor_y: float = player.position.y
	player.weapon = 0
	player.facing = 1.0
	player.attack_left = 0.0
	key(KEY_Z,true)
	await ticks(1)
	key(KEY_Z,false)
	await ticks(19)
	check(target.hp == initial_hp-12 and player.combo_ui.phase == 1,"confirmed ground pistol attack opens the route")
	check(hud.recommended_combo_action() == &"salto" and hud.combo_action == &"salto",
		"the next ground control glows after the confirmed opener")
	key(KEY_Z,true)
	await ticks(20)
	key(KEY_Z,false)
	check(player.combo_ui.phase == 1 and target.hp < initial_hp-12,"holding ordinary fire never advances the combo")
	await ticks(24)

	var jump: Vector2 = hud.action_rect(&"salto").get_center()
	var attack: Vector2 = hud.action_rect(&"ataque").get_center()
	tap(8,jump,true)
	tap(8,jump,false)
	await ticks(2)
	check(not player.is_on_floor() and player.velocity.y < 0.0, "touch jump enters air")
	check(hud.recommended_combo_action() == &"ataque" and hud.combo_action == &"ataque",
		"the airborne cue points to the real attack button")
	tap(9,attack,true)
	tap(9,attack,false)
	await ticks(20)
	check(player.combo_ui.phase == 2,"one real airborne hit unlocks the Magnum finisher")
	check(hud.recommended_combo_action() == &"arma", "weapon change is highlighted while Magnum is not selected")
	await ticks(46)
	check(player.is_on_floor(),"wait for ground finisher")
	key(KEY_A,true)
	await ticks(1)
	key(KEY_A,false)
	await ticks(1)
	key(KEY_A,true)
	await ticks(1)
	key(KEY_A,false)
	check(player.weapon == 2,"two real switches select Magnum")
	check(hud.recommended_combo_action() == &"ataque", "Magnum selection highlights the finisher input")
	var before_finish: int = target.hp
	key(KEY_Z,true)
	await ticks(1)
	key(KEY_Z,false)
	await ticks(20)
	check(target.hp == before_finish-37 and player.combo_ui.phase == 3,"Magnum lands a single 32-percent confirmed bonus")
	check(hud.recommended_combo_action() == &"" and hud.combo_action == &"", "a completed link clears the glow")
	await ticks(24)
	var after_finish: int = target.hp
	key(KEY_Z,true)
	await ticks(1)
	key(KEY_Z,false)
	await ticks(19)
	check(target.hp == after_finish-28,"repeating Magnum never repeats the finisher")

	# Horizontal and neutral movement in the real platform scene, both
	# input modes. Floor arc and dash keep the established mechanics.
	player.position.x = 790.0
	player.reset_physics_interpolation()
	await ticks(5)
	var origin: Vector2 = hud.rest_origin()
	tap(2,origin,true)
	move_finger(2,origin+Vector2(85,0))
	await ticks(11)
	var start_x: float = player.position.x
	tap(3,jump,true)
	tap(3,jump,false)
	await ticks(21)
	var travelled: float = player.position.x-start_x
	check(travelled > 55.0 and travelled < 102.0,"air travel is controllable and reduced from the old 390 speed")
	check(absf(player.velocity.x)<= player.AIR_SPEED+0.5 and player.position.y < floor_y-117.0,"lateral cap leaves the jump height intact")
	tap(2,origin,false)
	await ticks(8)
	check(absf(player.velocity.x) < 15.0,"releasing the joystick brakes in the air")
	key(KEY_LEFT,true)
	await ticks(8)
	key(KEY_LEFT,false)
	check(player.velocity.x < -135.0,"keyboard can reverse in the air")
	var dash: Vector2 = hud.action_rect(&"dash").get_center()
	tap(4,dash,true)
	tap(4,dash,false)
	await ticks(2)
	check(player.state == &"dash" and absf(player.velocity.x) > 720.0,"air cap does not nerf dash")
	world.queue_free()
	await ticks(3)
	print("Confirmed pistols -> real multitouch jump and shot -> Magnum, no spam reward, controllable jumps and full dash.")
	quit(1 if failed else 0)
