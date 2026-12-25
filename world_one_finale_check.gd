extends SceneTree
var failed := false
const PATH := "user://world_one_finale_test.cfg"
func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",reason)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func click(control: Control) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = control.get_global_rect().get_center()
		event.global_position = event.position
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func verify() -> void:
	root.size = Vector2i(1280,720)
	var progression = root.get_node("Progression")
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	progression.load_from(PATH)
	progression._crit_roll_for_test = 0.99
	expect(not progression.choose_finale_reward(&"fuego"),"cannot select reward before finale")
	var world = preload("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	world.play_map(4)
	await ticks(15)
	var motor = world.alise
	motor.set_physics_process(false)
	expect(not world.gate.unlocked and not is_instance_valid(world.final_golem),"guard route starts without final actor")
	# The campaign integration test completes each real guard and seal.
	# On this branch, set both totals to concentrate on the combat.
	world.picked = world.seals.size()
	world.defeated = world.roaming_patrol.size()
	world.next_patrol = world.roaming_patrol.size()
	motor.position = world.gate.position - Vector2(265,50)
	await ticks(4)
	var golem = world.final_golem
	expect(is_instance_valid(golem) and golem.hp==golem.FINAL_HP and world.boss==golem,"real final actor appears near Plaza gate")
	expect(not world.gate.unlocked,"final actor gates the exit")
	golem.accept_damage(100)
	expect(golem.hp==golem.FINAL_HP-46,"guarded armor lessens incoming hit")
	golem.mode = golem.SLAM_RECOVER
	golem.clock = 0.32
	expect(golem.opening_active(),"slam recovery is punishable")
	golem.accept_damage(100)
	expect(golem.hp==golem.FINAL_HP-146,"open core accepts full registered damage")
	golem.accept_damage(4_000)
	expect(golem.phase==2 and golem.mode==golem.PHASE_CHANGE and golem.hp==golem.PHASE_THRESHOLD,"phase cannot be skipped by a giant hit")
	expect(not golem.accept_damage(10) and not world.gate.unlocked,"charge-up is invulnerable, exit stays guarded")
	motor.position.x = golem.position.x-90
	await ticks(49)
	expect(golem.mode==golem.SLAM_READY and golem.forecast_progress()>=0.0 and not golem.second_slam,"phase two opens with a visible warning in close combat")
	await ticks(48)
	expect(golem.mode==golem.SLAM_READY and golem.second_slam and golem.forecast_progress()>=0.0,"second independently warned slam follows")
	for i in range(82):
		if golem.opening_active():
			break
		await physics_frame
	expect(golem.opening_active(),"second slam leaves a real recovery")
	var xp: int = progression.total_xp
	golem.accept_damage(golem.hp)
	await ticks(4)
	expect(golem.hp==0 and world.final_golem_defeated and not world.gate.unlocked,"Golem defeat gates the Soberano encounter")
	expect(not progression.finale_defeated and progression.total_xp==xp,"no completion or XP before Soberano")
	await ticks(55)
	var sovereign=world.soberano
	expect(is_instance_valid(sovereign) and world.boss==sovereign and not world.gate.unlocked,"Soberano follows the Golem")
	if not is_instance_valid(sovereign): quit(1);return
	sovereign.accept_damage(10_000)
	expect(sovereign.hp==sovereign.max_health()/2 and sovereign.raging() and not world.gate.unlocked,"furia cannot be skipped")
	await ticks(50)
	sovereign.accept_damage(10_000)
	await ticks(4)
	expect(sovereign.hp==0 and world.soberano_defeated and world.gate.unlocked,"both bosses unlock actual exit")
	expect(progression.finale_defeated and progression.total_xp==xp+progression.dungeon_clear_xp(4),"one saved completion and XP")
	motor.position.x = world.gate.position.x
	await ticks(4)
	expect(world.won and world.reward_panel.visible and progression.finale_reward==&"","crossing gate opens choice UI")
	world._close_finale_reward()
	expect(not world.reward_panel.visible and world.reward_button.visible,"deferred choice remains reachable")
	await click(world.reward_button)
	expect(world.reward_panel.visible,"entry point opens pending reward again")
	await click(world.reward_panel.find_child("Reward_fuego",true,false))
	expect(progression.finale_reward==&"fuego" and not world.reward_panel.visible,"one touch-capable choice persists and closes UI")
	expect(not progression.choose_finale_reward(&"escudo") and not progression.complete_finale(9_999),"no changing or re-earning the reward")
	var after_xp: int = progression.total_xp
	progression.load_from(PATH)
	expect(progression.finale_reward==&"fuego" and progression.total_xp==after_xp,"reward and XP survive reload")
	expect(progression.outgoing_damage(100,&"magic",true,false)==150 and progression.outgoing_damage(100,&"magic",false,false)==100,"fire prize applies to magical Burst only")
	await ticks(190)
	expect(golem.hp==0 and sovereign.hp==0,"neither final boss respawns after victory")

	world.play_map(0)
	await ticks(29)
	expect(world.boss.hud.text.begins_with("GÓLEM CATEDRAL") and world.boss.hp==600,"original Cathedral practice remains independent")
	DirAccess.remove_absolute(PATH)
	progression.load_from("")
	expect(progression.complete_finale(0) and progression.choose_finale_reward(&"escudo"),"alternate choice stored on fresh progress")
	var kit = world.alise.get_node("CrimsonSkills")
	expect(kit.try_cast(&"escudo") and kit.shield_charges==2 and kit.shield_left>5.7,"Shield of the Sun adds time and two real charges")
	var health: int = world.alise.health
	world.alise.receive_hit(10,world.alise.global_position+Vector2(124,0))
	world.alise.receive_hit(10,world.alise.global_position+Vector2(-124,0))
	expect(world.alise.health==health and kit.shield_charges==0 and is_zero_approx(kit.shield_left),"two directional hits actually blocked")
	world.alise.receive_hit(10,world.alise.global_position+Vector2(124,0))
	expect(world.alise.health==health-10,"third hit passes after both charges")
	progression.load_from("")
	print("Finale: Golem then Soberano, both phase gates, warned double attack, no respawn, one persistent reward.")
	quit(1 if failed else 0)
