extends SceneTree
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func frames(count: int) -> void:
	for i in count:
		await process_frame

func tap(container: Node, id: String) -> void:
	await frames(2)
	var control := container.find_child(id,true,false) as Button
	check(control != null and control.is_visible_in_tree(),"visible button: "+id)
	if not is_instance_valid(control):
		return
	check(root.get_visible_rect().encloses(control.get_global_rect()),"inside the wide viewport: "+id)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = control.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await frames(4)

func verify() -> void:
	root.size = Vector2i(1600,720)
	var profile = root.get_node("Progression")
	var path := "user://stat_check_%d.cfg" % OS.get_process_id()
	var old := ConfigFile.new()
	old.set_value("progress","version",1)
	old.set_value("progress","xp",profile.required_total(7))
	old.set_value("progress","passives",[&"pulso"])
	old.set_value("progress","finale_defeated",true)
	old.set_value("progress","finale_reward","fuego")
	old.set_value("loadout","weapon",1)
	old.set_value("loadout","active_skills",[2,1,5])
	old.save(path)
	var old_bytes := FileAccess.get_file_as_bytes(path)
	profile.load_from(path)
	check(profile.level==7 and profile.available_stat_points()==6 and profile.unspent_points()==2,"retroactive stat points do not consume passive points")
	check(profile.max_health()==100 and FileAccess.get_file_as_bytes(path)==old_bytes,"legacy saves load without a write")
	check(not profile.adjust_stat(&"desconocida",1) and not profile.adjust_stat(&"vitalidad",-1),"invalid allocations cost nothing")
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	await tap(world.lobby,"LobbyStats")
	var panel = world.progression_panel
	check(panel.visible and panel.tabs.get_current_tab_control()==panel.stats_tab,"statistics open directly from main menu")
	await tap(panel,"StatAdd_vitalidad")
	await tap(panel,"StatAdd_potencia")
	await tap(panel,"StatAdd_magia")
	await tap(panel,"StatAdd_defensa")
	await tap(panel,"StatAdd_critico")
	check(profile.available_stat_points()==1 and profile.unspent_points()==2,"real UI buttons spent five stat points and zero passives")
	await tap(panel,"StatRemove_vitalidad")
	check(profile.available_stat_points()==2 and profile.max_health()==100,"refund restores point and HP")
	await tap(panel,"StatAdd_vitalidad")
	check(profile.adjust_stat(&"vitalidad",1) and not profile.adjust_stat(&"vitalidad",1),"point budget prevents overspending")
	check(profile.outgoing_damage(400,&"physical",false,false)==427 and profile.outgoing_damage(400,&"fire",false,false)==403,"physical and magical damage use distinct allocations")
	check(profile.incoming_damage(200)==199 and not profile.is_critical(0.1051) and profile.is_critical(0.1049),"defense and critical chance apply to real formulas")
	profile.load_from(path)
	check(profile.max_health()==104 and profile.available_stat_points()==0 and profile.equipped_weapon==1 and profile.finale_reward==&"fuego" and profile.owned.has(&"pulso"),"stats round trip while retaining old reward, loadout and passives")
	await tap(panel,"CloseProgression")
	await tap(world.lobby,"OpenRoster")
	await tap(world.lobby,"SelectAlise")
	await tap(world.lobby,"ConfirmHero")
	await tap(world.menu,"WorldMap1")
	await frames(12)
	var hero = world.alise
	var kit = hero.crimson_skills
	var hud = world.arena.get_node("HUD/CrimsonHUD")
	check(hero.health==104 and hero.max_hp==104,"assigned health is real in a campaign stage")
	check(not kit.skill_on_bar(&"reticula") and not kit.skill_on_bar(&"rafaga"),"unequipped and inactive Burst targets are absent")
	check(hud.request_slot(2),"Recarga actually casts")
	await frames(7)
	check(hud.link_slot==-1 and kit.suggested_link_skill()==&"","Recarga never recommends unequipped Retícula")
	kit.scorch_left = 1.0
	kit.scorch_at = hero.global_position-Vector2(0,52)
	await frames(6)
	check(kit.suggested_link_skill()==&"" and not hud.is_slot_visible(3),"Ascuas never recommends unequipped Danza")
	var different: Array[int] = [0,1,3]
	profile.set_active_skills(different)
	await frames(5)
	check(not hud.is_slot_visible(0) and not hud.is_slot_visible(3) and kit.suggested_link_skill()==&"","newly saved loadout cannot make a suggestion in the current fight")
	world.play_map(1)
	await frames(7)
	kit = world.alise.crimson_skills
	kit.reload_left = 1.0
	await frames(6)
	check(kit.skill_on_bar(&"reticula") and not kit.skill_on_bar(&"recarga") and kit.suggested_link_skill()==&"","cannot recommend destination from an absent source")
	kit.scorch_left = 0.7
	kit.scorch_at = world.alise.global_position-Vector2(0,52)
	await frames(6)
	check(world.arena.get_node("HUD/CrimsonHUD").link_slot==3,"real equipped Ascuas window highlights equipped Danza")
	DirAccess.remove_absolute(path)
	if failures == 0:
		print("Stats and links: real menu controls, legacy save, refunds, combat formulas, HP, no absent source or target.")
	quit(1 if failures else 0)
