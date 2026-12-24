extends SceneTree

var failure := false
var world
var stats

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, detail: String) -> void:
	if not ok:
		failure = true
		printerr("FAIL: ",detail)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func key_press(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func tap(screen_at: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 6
	e.position = root.get_final_transform()*screen_at
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func arrange() -> Array:
	var hero = world.alise
	hero.position.x = 790
	hero.velocity = Vector2.ZERO
	hero.facing = 1
	hero.reset_physics_interpolation()
	var foes: Array = []
	for entry in world.live_foes:
		var foe = entry.node
		foe.set_physics_process(false)
		foe.position.x = 1950
		foes.append(foe)
	return foes

func reload_map(weapon: int, passives: bool) -> void:
	stats.equip_weapon(weapon)
	if passives and not stats.weapon_passive(weapon):
		stats.unlock_weapon_passive(weapon)
	world.play_map(1)
	await ticks(60)

func verify() -> void:
	root.size = Vector2i(1536,691)
	stats = root.get_node("Progression")
	var test_save := "user://specialization_combat_%d.cfg" % OS.get_process_id()
	stats.load_from(test_save)
	stats.set("_crit_roll_for_test",0.99)
	stats.gain_xp(2400)
	var slots: Array[int] = [3,2,5]
	stats.set_active_skills(slots)
	stats.equip_weapon(0)
	stats.unlock_weapon_passive(0)
	world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(60)
	var foes := arrange()
	var hero = world.alise
	var kit = hero.get_node("CrimsonSkills")
	var hud = world.arena.get_node("HUD/CrimsonHUD")
	var touch = world.arena.get_node("HUD/Touch")
	var foe = foes[0]
	foe.position.x = 956.0
	expect(hero.fixed_weapon_loadout() and hero.weapon == 0 and hero.specialization_rank == 1, "campaign loads the saved weapon and mastery")
	expect(not touch.action_rect(&"arma").has_area(),"campaign does not show a dead weapon switch button")
	expect(not hud.is_slot_visible(0) and hud.is_slot_visible(3) and hud.slot_rect(3).position.x<100.0,
		"only equipped powers appear and are regrouped without holes")
	expect(not kit.try_cast(&"reticula") and is_zero_approx(kit.cooldown_left(&"reticula")), "unequipped skill rejects without consuming cooldown")
	key_press(KEY_A)
	expect(hero.weapon == 0,"A never changes the chosen campaign specialization")
	key_press(KEY_1)
	expect(kit.cooldown_left(&"danza")>0.0 and is_zero_approx(kit.cooldown_left(&"reticula")), "the 1 shortcut casts the equipped first skill")
	await ticks(36)
	var hp: int = foe.hp
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(35)
	expect(foe.hp == hp-12 and hero.combo_ui.phase == 1 and hero.combo_ui.route_window == 3.6,
		"pistol opener starts the longer same-weapon window")
	tap(touch.action_rect(&"salto").get_center())
	await ticks(2)
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(25)
	expect(foe.hp == hp-24 and hero.combo_ui.phase == 2 and touch.recommended_combo_action()==&"ataque",
		"the aerial hit cues ATTACK, never weapon switching")
	for i in 55:
		if hero.is_on_floor() and hero.attack_left <= 0.0:
			break
		await physics_frame
	var before_meter: float = kit.meter
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(22)
	expect(foe.hp==hp-40 and hero.combo_ui.phase==3 and hero.weapon==0,"same pistols finish the link")
	expect(is_equal_approx(kit.meter,minf(100.0,before_meter+16.0*kit.METER_GAIN+12.0)),"mastered pistol finish restores actual Burst charge")

	await reload_map(1,true)
	foes = arrange()
	hero = world.alise
	kit = hero.get_node("CrimsonSkills")
	touch = world.arena.get_node("HUD/Touch")
	foe = foes[0]
	var second = foes[2]
	var third = foes[4]
	foe.position.x = 956.0
	second.position.x = 1042.0
	third.position.x = 1128.0
	third.facing = 1.0
	var hp_first: int = foe.hp
	var hp_second: int = second.hp
	var hp_third: int = third.hp
	key_press(KEY_Z)
	# Holding for one tick uses the real motor, not a manually constructed shot.
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(26)
	expect(foe.hp==hp_first-6 and second.hp==hp_second-3 and third.hp==hp_third,"specialized rifle pierces one, and only one, extra foe")
	second.position.x = 1900.0
	third.position.x = 1900.0
	tap(touch.action_rect(&"salto").get_center())
	await ticks(2)
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(23)
	expect(kit.marked_enemy()==foe and kit.mark_power==16,"mastered rifle marks on a confirmed aerial hit")
	for i in 55:
		if hero.is_on_floor():
			break
		await physics_frame
	var marked_hp: int = foe.hp
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(21)
	expect(foe.hp<marked_hp-16 and kit.marked_enemy()==null,"next rifle round spends the aerial mark for real damage")

	await reload_map(2,true)
	foes = arrange()
	hero = world.alise
	touch = world.arena.get_node("HUD/Touch")
	var armored = foes[4]
	armored.position.x = 956.0
	armored.facing = -1.0
	var old_hp: int = armored.hp
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(41)
	expect(armored.hp==old_hp-20 and armored.armor_protecting(),"Magnum pressures a facing guard but doesn't ignore it")
	armored.mode = armored.SLAM_RECOVER
	old_hp = armored.hp
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(24)
	armored.mode = armored.PURSUE
	expect(armored.hp==old_hp-28 and armored.mastery_guard_break>0.0 and not armored.armor_protecting(),
		"mastered Magnum punishes a genuine opening and breaks the guard temporarily")

	world.queue_free()
	await ticks(3)
	DirAccess.remove_absolute(test_save)
	print("Real campaign specialization: touch, equipped buttons, same-weapon finisher, one pierce, aerial mark and armor break.")
	quit(1 if failure else 0)
