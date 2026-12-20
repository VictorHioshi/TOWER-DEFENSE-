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
		await physics_frame

func verify() -> void:
	var p = root.get_node("Progression")
	p.load_from("")
	p._crit_roll_for_test = 0.99
	p.set_lancer_support(true)
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	for stage in [1,2,3,4]:
		world.play_map(stage)
		await frames(3)
		check(is_instance_valid(world.alise.team_companion) and world.alise.team_companion.is_inside_tree(),
			"equipped companion appears in 1-%d" % stage)

	var hero = world.alise
	var ally = hero.team_companion
	var hud = world.arena.get_node("HUD/CrimsonHUD")
	var kit = hero.crimson_skills
	var saved_arena = world.arena
	var xp: int = p.total_xp
	hero.health = 81
	kit.meter = 73.0
	kit.queued_skill = &"reticula"
	kit._input_queue_left = 0.14
	kit._cooldowns[&"reticula"] = 3.0
	world.toggle_progression()
	world.progression_panel.tabs.current_tab = 1
	world.progression_panel.skill_selectors[0].item_selected.emit(2)
	world.toggle_progression()
	# No frame is needed for the UI to honor the change.
	check(world.arena==saved_arena and world.current_map==4 and hero.health==81 and p.total_xp==xp and kit.meter==73.0,
		"live skill edit preserves the 1-4 run exactly")
	check(kit.cooldown_left(&"reticula")==3.0 and kit.queued_skill==&"" and not hud.is_slot_visible(0)
		and hud.is_slot_visible(2) and hud._key_slot(KEY_1)==2 and not hud.request_slot(0),"old power hidden and uncastable; buffered cast cancelled, timers kept")
	check(hud.is_slot_visible(1) and hud.is_slot_visible(5),"other two equipped powers remain")
	check(hud.request_slot(2),"newly equipped first power casts on this same run")

	world.picked = world.seals.size()
	world.defeated = world.roaming_patrol.size()
	world.next_patrol = world.roaming_patrol.size()
	hero.position = world.gate.position-Vector2(230,50)
	await frames(5)
	var boss = world.final_golem
	if not is_instance_valid(boss):
		check(false,"actual final arena contains the boss")
		quit(1)
		return
	boss.set_physics_process(false)
	boss.position.x = hero.position.x+165.0
	ally.position.x = boss.position.x-130.0
	ally.cooldown = 0
	boss.mode = boss.SLAM_READY
	await frames(8)
	check(ally.state != ally.BOSS_READY and ally.linked_count==0,"boss windup cannot trigger ally attack")
	boss.mode = boss.SLAM_RECOVER
	boss.clock = 0.33
	await frames(5)
	check(ally.state==ally.BOSS_READY and ally._foe()==boss,"ally recognizes a real open core")
	hero.facing = 1
	var hp: int = boss.hp
	hero.fire()
	await frames(38)
	check(ally.linked_count==1 and boss.hp<hp-ally.BOSS_FOLLOWUP,"a real Alise shot during the opening triggers one additional strike")
	check(boss.mode == boss.SLAM_RECOVER and boss.phase == 1 and p.total_xp==xp,"companion doesn't set boss phases or award XP")
	p.set_lancer_support(false)
	world.play_map(4)
	check(not is_instance_valid(world.alise.team_companion),"solo branch remains available in the boss map")
	print("World support check: all maps, exact paused power swap, preserved combat, actual open-core co-op followup.")
	quit(int(failed))
