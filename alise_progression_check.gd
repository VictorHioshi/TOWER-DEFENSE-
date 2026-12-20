extends SceneTree

const MODEL := preload("res://alise_progression.gd")
const CAMPAIGN := preload("res://world_one_campaign.tscn")
var failures: Array[String] = []

func _initialize() -> void:
	check_progression.call_deferred()

func check_progression() -> void:
	var stats = root.get_node("Progression")
	var save_file := "user://progression_regression_%d.cfg" % OS.get_process_id()
	stats.load_from(save_file)
	stats._crit_roll_for_test = 0.99
	_expect(stats.level == 1 and stats.total_xp == 0 and stats.unspent_points() == 0,"fresh Pistolero rank")
	_expect(stats.CLASSES.size() == 8 and float(stats.class_burst_stats(&"defensor").magic) == 0.0,"eight data classes, Defensor has no bonus magic")
	_expect(stats.is_critical(0.099) and not stats.is_critical(0.10),"base critical probability threshold")
	_expect(stats.outgoing_damage(100,&"physical",true,true,0.99) == 120,"Burst +20 physical")
	_expect(stats.outgoing_damage(100,&"magic",true,true,0.0) == 182,"Burst +30 magic and +40 critical once")
	_expect(stats.incoming_damage(100,true) == 80,"Burst +20 damage defense")
	_expect(stats.outgoing_damage(100,&"physical",false,false,0.0) == 100,"critical-disabled event")
	_expect(not stats.unlock(&"pulso"),"no spend before point")

	var world := CAMPAIGN.instantiate()
	root.add_child(world)
	await _ticks(20)
	var hp_bar = world.alise.get_node("HealthBar")
	world.alise.health = 72
	world.alise.touch_crouch = true
	await _ticks(8)
	await process_frame
	_expect(hp_bar.hp_display == 72 and is_equal_approx(hp_bar.position.y,58.0),"health bar follows actual HP at fixed foot offset under crouch")
	world.alise.get_node("CrimsonSkills").burst_left = 2.0
	await _ticks(3)
	_expect(is_equal_approx(hp_bar.position.y,58.0),"Burst leaves HP bar anchored independently")
	world.alise.touch_crouch = false
	world.alise.get_node("CrimsonSkills").burst_left = 0.0

	var open: Button = world.progress_button
	open.pressed.emit()
	await process_frame
	_expect(world.progression_panel.visible and world.arena.process_mode == Node.PROCESS_MODE_DISABLED,"progression button opens and pauses arena")
	world.toggle_menu()
	_expect(world.menu.visible and not world.progression_panel.visible,"map menu and progression are mutually exclusive")
	world.toggle_menu()
	_expect(world.arena.process_mode == Node.PROCESS_MODE_INHERIT,"closing overlay restores arena input")

	# Visit every real 1-1 patrol region, defeat encounters through the same
	# enemy damage entry point used by combat and walk across the exit gate.
	for slot: int in range(world.roaming_patrol.size()):
		world.alise.position.x = float(world.roaming_patrol[slot].x)-150.0
		await _ticks(3)
		for entry: Dictionary in world.live_foes:
			if entry.node.hp > 0:
				_expect(entry.node.accept_damage(9999),"live enemy accepted fatal damage")
		await _ticks(37)
	_expect(world.defeated == 5 and world.gate.unlocked and stats.total_xp == 70,"exact XP from five actual campaign KOs")
	world.alise.position.x = world.gate.position.x
	await _ticks(3)
	_expect(world.won and stats.total_xp == 105 and stats.level == 2 and stats.unspent_points() == 1,"first normal clear earns first passive")
	_expect(world.xp_toast.visible and world.xp_toast.text.contains("Nivel 2"),"earned XP shows a fresh in-game notification")
	world.finish_map()
	_expect(stats.total_xp == 105,"a single clear cannot award twice")
	world.toggle_progression()
	var pulse: Button = world.progression_panel.passive_buttons[&"pulso"]
	_expect(not pulse.disabled,"earned passive selection is clickable")
	pulse.pressed.emit()
	_expect(stats.owned.has(&"pulso") and stats.unspent_points() == 0,"passive purchased through live tree")
	_expect(stats.outgoing_damage(100,&"physical",false,false) == 106 and not stats.unlock(&"cuervo"),"physical passive and explicit prerequisite/level")
	world.play_map(2)
	await _ticks(3)
	_expect(stats.level == 2 and stats.owned.has(&"pulso"),"changing stage preserves progression")
	world.queue_free()
	await process_frame
	var loaded := MODEL.new()
	loaded.load_from(save_file)
	_expect(loaded.level == 2 and loaded.total_xp == 105 and loaded.owned.has(&"pulso"),"fresh profile reload restores XP and passive")
	loaded.load_from("")
	loaded.gain_xp(999999999)
	_expect(loaded.level == 200 and loaded.total_xp == loaded.required_total(200) and loaded.xp_for_next(200) == 0 and loaded.unspent_points() == 6,"level cap is 200 with bounded passive milestones")
	loaded.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))
	for note in failures:
		printerr(note)
	if failures.is_empty():
		print("Progression verified: five actual KOs, first clear, passive, reload, cap, battle stats and mobile-friendly panel")
	quit(0 if failures.is_empty() else 1)

func _ticks(count: int) -> void:
	for n in count:
		await physics_frame

func _expect(ok: bool, tag: String) -> void:
	if not ok:
		failures.append(tag)
