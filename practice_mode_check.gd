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

func click(control: Control) -> void:
	await frames(2)
	var position := control.get_global_rect().get_center()
	var event := InputEventMouseButton.new()
	event.position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await frames(3)

func verify() -> void:
	root.size = Vector2i(1600,720)
	var profile = root.get_node("Progression")
	var fixture := "user://practice_check_%d.cfg" % OS.get_process_id()
	profile.load_from(fixture)
	profile.gain_xp(140)
	var fixture_slots: Array[int] = [2,3,4]
	check(profile.equip_weapon(1) and profile.set_active_skills(fixture_slots),"seed a non-default save")
	check(FileAccess.file_exists(fixture),"test must compare an actual save")
	var xp: int = profile.total_xp
	var saved_arm: int = profile.equipped_weapon
	var saved_loadout: Array = profile.active_skills.duplicate()
	var before := FileAccess.get_file_as_bytes(profile._save_path) if FileAccess.file_exists(profile._save_path) else PackedByteArray()
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	check(world.current_map == 1 and world.alise.weapon==saved_arm and world.alise.equipped_skill_slots==saved_loadout,
		"campaign boots with saved loadout")
	world.toggle_menu()
	await click(world.menu.find_child("WorldMap0",true,false))
	check(world.practice_panel.visible and not world.menu.visible,"main-menu training opens through a tap")
	check(root.get_visible_rect().encloses(world.practice_panel.get_global_rect()),"practice panel fits panoramic viewport")
	await click(world.practice_panel.find_child("PracticeTarget3",true,false))
	await click(world.practice_panel.find_child("PracticeWeapon2",true,false))
	await click(world.practice_panel.find_child("PracticeMastery",true,false))
	await click(world.practice_panel.find_child("ApplyPractice",true,false))
	var kit = world.alise.get_node("CrimsonSkills")
	check(world.current_map==0 and is_equal_approx(kit.meter,100.0) and world.alise.weapon==2,
		"practice selection equips temporarily and fills Burst")
	check(world.alise.practice_loadout and world.alise.mastery_enabled and world.alise.specialization_rank==1,
		"practice can simulate mastery without a tree purchase")
	check(world.boss.world_variant==1 and not world.boss.is_physics_processing() and world.boss.flight_height>50.0,
		"stationary Gryphon stays airborne and can be targeted")
	world.boss.accept_damage(150)
	world.alise.health = 40
	check(kit.try_cast(&"burst"),"actual practice cast accepted")
	world.finish_map()
	check(profile.total_xp==xp and not world.won,"practice awards no XP from an attempted clear")
	await click(world.practice_button)
	await click(world.practice_panel.find_child("PracticeTarget2",true,false))
	await click(world.practice_panel.find_child("ApplyPractice",true,false))
	check(world.boss.world_variant==2 and world.boss.hp==600 and world.alise.health==100 and
		is_equal_approx(world.alise.get_node("CrimsonSkills").meter,100.0),"restore resets HP, target and Burst")
	check(world.boss.armor_protecting(),"the stationary guard starts protected")
	for i in 160:
		if world.boss.mode == world.boss.SLAM_RECOVER:
			break
		await physics_frame
	var before_shot: int = world.boss.hp
	world.alise.touch_attack = true
	for i in 22:
		await physics_frame
	check(world.boss.hp<before_shot and world.boss.mastery_guard_break>0.0,
		"the actual practice drill gives mastered Magnum an opening and a break")
	world.toggle_menu()
	await click(world.menu.find_child("WorldMap1",true,false))
	check(world.current_map==1 and not world.alise.practice_loadout and world.alise.weapon==saved_arm and
		world.alise.equipped_skill_slots==saved_loadout,"return to campaign restores saved loadout")
	var after := FileAccess.get_file_as_bytes(profile._save_path) if FileAccess.file_exists(profile._save_path) else PackedByteArray()
	check(before==after and profile.total_xp==xp and profile.equipped_weapon==saved_arm,
		"all practice actions preserve the original save byte for byte")
	DirAccess.remove_absolute(fixture)
	print("Practice navigation: widescreen menu clicks, trial mastery, real Burst, refill, no save changes.")
	quit(1 if failed else 0)
