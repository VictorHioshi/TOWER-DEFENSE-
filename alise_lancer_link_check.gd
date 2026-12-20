extends SceneTree
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",reason)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func tap(node: Node, id: String) -> void:
	await process_frame
	var target := node.find_child(id,true,false) as Button
	check(is_instance_valid(target) and target.is_visible_in_tree(),"visible "+id)
	if not is_instance_valid(target):
		return
	check(root.get_visible_rect().encloses(target.get_global_rect()),"tap stays onscreen: "+id)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = target.get_global_rect().get_center()
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	await frames(3)

func wait_state(ally: Node, target: int, max_frames: int) -> bool:
	for i in max_frames:
		if ally.state == target:
			return true
		await physics_frame
	return ally.state == target

func verify() -> void:
	root.size = Vector2i(1600,720)
	var p = root.get_node("Progression")
	var save := "user://lancer_test_%d.cfg" % OS.get_process_id()
	p.load_from(save)
	p._crit_roll_for_test = 0.99
	var world = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(world)
	await frames(3)
	check(not p.lancer_support_enabled,"old saves and new users default to solo")
	await tap(world.lobby,"LobbyLancerSupport")
	check(p.lancer_support_enabled and "Lancero" in world.lobby.team_toggle.text,"lobby toggles and saves the optional support")
	p.load_from(save)
	check(p.lancer_support_enabled,"support selection persists")
	await tap(world.lobby,"OpenRoster")
	await tap(world.lobby,"SelectAlise")
	await tap(world.lobby,"ConfirmHero")
	await tap(world.menu,"WorldMap1")
	var hero = world.alise
	var ally = hero.team_companion
	check(is_instance_valid(ally) and not ally.is_in_group("training_boss") and world.live_foes.size()==5,"optional ally is not a combat target or a new wave member")
	if not is_instance_valid(ally):
		quit(1)
		return
	await frames(50)
	var target = world.live_foes[0].node
	var grifo = world.live_foes[1].node
	var armored = world.live_foes[4].node
	check(not grifo.begin_team_lift() and not armored.begin_team_lift(),"cannot launch flyers or armored enemies")
	for entry in world.live_foes:
		if entry.node != target:
			entry.node.position.x = 1680
			entry.node.set_physics_process(false)
	hero.position = Vector2(720,560)
	hero.facing = 1
	target.position.x = 885
	target.mode = target.SLAM_RECOVER
	target.clock = 0.0
	target.arrival_left = 0.0
	ally.position.x = 801
	ally.cooldown = 0.0
	check(await wait_state(ally,ally.LIFTED,48),"AI selects a close eligible enemy, warns and lifts")
	await frames(17)
	var before: int = target.hp
	check(target.team_height()>22.0 and target.projectile_hitbox().end.y < target.global_position.y-25.0,"visual lift and real hurtbox agree")
	check(not ally.confirm_alise_hit(target,ally.shot_serial_floor) and not ally.confirm_alise_hit(armored,ally.shot_serial_floor+1),"prior or wrong-target hits cannot arm link")
	check(await wait_state(ally,ally.RECOVER,100),"unmarked target lands normally")
	check(target.hp==before and ally.linked_count==0 and ally.cooldown>5.0,"missing the window deals no support damage and starts cooldown")
	hero.hurt_left = 0.0
	hero.health = 100
	hero.position = Vector2(720,560)
	hero.facing = 1
	target.position.x = 850
	target.mode = target.SLAM_RECOVER
	target.clock = 0.0
	ally.position.x = 814
	ally.state = ally.FOLLOW
	ally.cooldown = 0.0
	check(await wait_state(ally,ally.LIFTED,45),"second real lift")
	await frames(19)
	before = target.hp
	hero.touch_aim_high = true
	hero.fire()
	hero.touch_aim_high = false
	check(await wait_state(ally,ally.MARKED,20) and target.team_lift_marked,"a real player bullet hits the elevated hurtbox and marks the target")
	check(target.hp==before-12 and ally.linked_count==0,"real bullet damage happens before the delayed finisher")
	check(await wait_state(ally,ally.RECOVER,150),"finisher completes on landing")
	check(target.hp==before-12-ally.FINISH_DAMAGE and ally.linked_count==1 and target.team_height()==0.0,"exactly one real team finisher, at landing")
	check(p.total_xp==0 and world.defeated==0,"link alone grants no duplicate XP or wave credit")
	world.play_map(2)
	check(is_instance_valid(world.alise.team_companion),"support follows into 1-2")
	world.play_map(3)
	check(is_instance_valid(world.alise.team_companion),"support follows into the Ruins")
	world.play_map(4)
	check(is_instance_valid(world.alise.team_companion),"support follows into the final Plaza")
	world.play_map(0)
	check(not is_instance_valid(world.alise.team_companion),"standalone training stays solo")
	p.set_lancer_support(false)
	world.play_map(1)
	check(not is_instance_valid(world.alise.team_companion) and world.live_foes.size()==5,"solo still uses original battle with no ally")
	DirAccess.remove_absolute(save)
	if not failed:
		print("Lancer link: real lobby, optional ally, guard immunity, miss, actual elevated projectile, one grounded finisher, no duplicate XP.")
	quit(int(failed))
