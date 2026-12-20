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

func click(container: Node, id: String) -> void:
	await frames(2)
	var control := container.find_child(id,true,false) as Control
	if not is_instance_valid(control):
		check(false,"No control: "+id)
		return
	check(root.get_visible_rect().encloses(control.get_global_rect()),"Screen fits: "+id)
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
	var fixture := "user://menu_test_%d.cfg" % OS.get_process_id()
	profile.load_from(fixture)
	var slots: Array[int] = [2,0,3]
	profile.equip_weapon(1)
	profile.set_active_skills(slots)
	var before := FileAccess.get_file_as_bytes(fixture)
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	await frames(4)
	check(world.lobby.visible and world.current_map == -1 and world.arena == null,"home opens before creating combat")
	await click(world.lobby,"LobbyAbilityTree")
	check(world.progression_panel.visible and not world.lobby.content.visible,"tree is directly visible from home")
	await click(world.progression_panel,"CloseProgression")
	await click(world.lobby,"OpenRoster")
	check(world.lobby.in_roster and world.lobby.select_button.disabled,"roster requires an actual choice")
	await click(world.lobby,"SelectAlise")
	check(not world.lobby.select_button.disabled and world.lobby.selected_hero == &"alise","select Alise")
	await click(world.lobby,"ConfirmHero")
	check(world.menu.visible and world.current_map == -1,"stage menu follows hero choice")
	await click(world.menu,"WorldMap1")
	check(world.current_map == 1 and not world.lobby.visible and world.alise.weapon == 1 and world.alise.equipped_skill_slots==slots,"start campaign using chosen build")
	await frames(25)
	var hero = world.alise
	var kit = hero.crimson_skills
	var hud = world.arena.get_node("HUD/CrimsonHUD")
	var touch = world.arena.get_node("HUD/Touch")
	for entry in world.live_foes:
		entry.node.set_physics_process(false)
		entry.node.position.x = 1810.0
	var enemy = world.live_foes[0].node
	hero.position.x = 720.0
	hero.facing = 1.0
	enemy.position.x = 895.0
	await frames(12)
	check(hud.link_slot == -1,"no false highlight before the first skill")
	check(hud.request_slot(2),"actual Recarga cast")
	await frames(6)
	check(hud.link_slot == 0 and kit.suggested_link_skill() == &"reticula","equipped Retícula glows after Recarga")
	check(hud.request_slot(0),"actual highlighted Retícula cast")
	await frames(75)
	check(kit.marked_enemy() == enemy and touch.recommended_combo_action()==&"ataque" and hud.link_slot==-1,"real Retícula mark cues the attack, not another power")
	kit.meter = 100
	check(hud.request_slot(6),"actual Burst cast")
	await frames(7)
	check(hud.link_slot == 7,"only Ráfaga glows first in Burst")
	check(hud.request_slot(7),"actual Ráfaga cast")
	await frames(30)
	check(hud.link_slot == 8 and kit.suggested_link_skill() == &"embestida","real projectile damage unlocks the Embestida cue")
	check(hud.request_slot(8),"highlighted dash respects normal input")
	await frames(26)
	check(hud.link_slot==-1,"consuming the follow-up clears the cue")
	world.toggle_menu()
	await click(world.menu,"ReturnToLobby")
	check(world.current_map==-1 and world.arena==null and world.lobby.visible and not world.lobby.in_roster,"back to title safely disposes the arena")
	await click(world.lobby,"LobbyPractice")
	check(world.practice_panel.visible,"training is directly available from home")
	await click(world.practice_panel,"ClosePractice")
	check(world.lobby.content.visible and not world.menu.visible,"closing training returns home")
	check(before == FileAccess.get_file_as_bytes(fixture),"opening, fighting, and leaving preserves save bytes")
	DirAccess.remove_absolute(fixture)
	if failures == 0:
		print("Main menu: viewport clicks through roster, tree, campaign, practice. Real combat lights the next action.")
	quit(1 if failures else 0)
