extends SceneTree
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

func tap(node: Node, id: String) -> void:
	await frames(2)
	var target := node.find_child(id,true,false) as Button
	check(is_instance_valid(target) and target.is_visible_in_tree(),"visible "+id)
	if not is_instance_valid(target):
		return
	var rect := target.get_global_rect()
	check(root.get_visible_rect().encloses(rect),"wide viewport fits "+id)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = rect.get_center()
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await frames(4)

func verify() -> void:
	root.size = Vector2i(1600,720)
	var p = root.get_node("Progression")
	var save := "user://lobby_flow_%d.cfg" % OS.get_process_id()
	p.load_from(save)
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	await frames(3)
	check(world.lobby.find_child("AnimatedAlise",true,false) != null and world.lobby.skill_labels[0].text=="Retícula","new lobby starts with real Alise and persisted build")
	check(world.lobby.mission_stage == 1 and "Puerta del Alba" in world.lobby.mission_name.text
		and world.lobby.profile_xp.value == 0, "home discovers the next mission from real saved progression")
	check(world.lobby.home_page.visible and not world.lobby.sheet_layout.visible
		and world.lobby.find_child("HallAlisePortrait",true,false).is_visible_in_tree(),
		"home has a distinct illustrated hall and separate character page")
	var was_enabled: bool = p.lancer_support_enabled
	await tap(world.lobby,"LobbyLancerSupport")
	check(world.lobby.group_display.companion == not was_enabled and p.lancer_support_enabled == not was_enabled,
		"the visible party follows the real equipped companion")
	await tap(world.lobby,"LobbyLancerSupport")
	check(world.lobby.group_display.companion == was_enabled,"removing the companion updates the hall")
	await tap(world.lobby,"LobbyNavMaps")
	check(world.menu.visible and world.current_map == -1, "expeditions opens directly without starting a run")
	world.toggle_menu()
	await frames(3)
	await tap(world.lobby,"LobbyCurrentWeapon")
	await tap(world.progression_panel,"EquipWeapon_1")
	await tap(world.progression_panel,"CloseProgression")
	check(world.lobby.weapon_button.text.begins_with("Rifle"),"lobby immediately shows chosen weapon")
	await tap(world.lobby,"LobbyEditPowers")
	check(world.progression_panel.visible and world.progression_panel.tabs.current_tab==1,"direct powers button opens the correct tab")
	var slots: Array[int] = [2,0,5]
	p.set_active_skills(slots)
	await tap(world.progression_panel,"CloseProgression")
	check(world.lobby.skill_labels[0].text=="Recarga","real power list updates")
	await tap(world.lobby,"OpenRoster")
	await tap(world.lobby,"SelectAlise")
	await tap(world.lobby,"ConfirmHero")
	check(world.mission_cards.size()==4 and "35 XP" in world.mission_cards[0].text and "Premio solar" in world.mission_cards[3].text,"stage preview displays actual rewards")
	await tap(world.menu,"WorldMap1")
	check(world.current_map==1 and world.alise.weapon==1 and world.alise.equipped_skill_slots==slots,"map starts with the lobby loadout")
	for size_in_wave in [5,6,9]:
		await frames(52)
		check(world.live_foes.size()==size_in_wave,"existing waves spawn unchanged")
		for entry in world.live_foes.duplicate():
			entry.node.accept_damage(9999)
		await frames(62)
	check(world.gate.unlocked and p.total_xp==280,"real 20 patrols yield 280 XP and unlock exit")
	world.alise.position.x = world.gate.position.x
	await frames(6)
	check(world.won and world.debrief.visible and world.arena.process_mode==Node.PROCESS_MODE_DISABLED,"walking through the existing gate opens and pauses the debrief")
	check(world.debrief.xp_value.text=="+315 XP" and world.debrief.level_value.text=="1 → 3","report reflects exact awards and level-up")
	check("+2 para estadísticas" in world.debrief.points_label.text and "+2 para pasivas" in world.debrief.points_label.text,"report distinguishes points")
	world.finish_map()
	check(p.total_xp==315 and p.mission_completed(1),"clear remains idempotent")
	await tap(world.debrief,"DebriefLobby")
	p.load_from(save)
	check(world.lobby.visible and world.arena==null and p.mission_completed(1),"return is safe and completion survives a load")
	check("Completada" in world.mission_cards[0].text and world.lobby.weapon_button.text.begins_with("Rifle") and world.lobby.skill_labels[0].text=="Recarga","return preserves equipment and updates mission card")
	check(world.lobby.mission_stage == 2 and "1-2" in world.lobby.next_button.text,
		"featured mission advances to the first unfinished stage after returning")
	await tap(world.lobby,"LobbyNavHero")
	check(not world.lobby.home_page.visible and world.lobby.sheet_layout.visible
		and world.lobby.hero_powers.visible and world.lobby.hero_attributes.visible
		and not world.lobby.mission_content.visible and world.lobby.hero_skill_names[0].text.ends_with("Recarga"),
		"character page displays equipped powers next to the inline attributes")
	await tap(world.lobby,"HeroStatAdd_vitalidad")
	check(p.stat_rank(&"vitalidad")==1 and p.available_stat_points()==1 and world.lobby.attribute_rows[&"vitalidad"].value.text.begins_with("102 HP"),
		"adding vitality updates both the real stat and visible value immediately")
	p.load_from(save)
	check(p.stat_rank(&"vitalidad")==1,"the inline allocation survives reloading the save")
	await tap(world.lobby,"HeroStatRemove_vitalidad")
	check(p.stat_rank(&"vitalidad")==0 and p.available_stat_points()==2,"returning a point updates the real shared balance")
	await tap(world.lobby,"LobbyNavHome")
	await tap(world.lobby,"LobbyFeaturedMission")
	check(world.current_map == 2 and world.alise.weapon == 1,
		"featured mission departs directly with the same equipped build")
	DirAccess.remove_absolute(save)
	if not failed:
		print("Verified the lobby → equipped Rifle → 20 real wave KOs → 315 exact XP → return to saved mission/build.")
	quit(int(failed))
