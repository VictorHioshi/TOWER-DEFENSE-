extends SceneTree
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func frames(n: int) -> void:
	for _i in n:
		await physics_frame

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)

func verify() -> void:
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await frames(40)
	var hero = world.alise
	var kit = hero.get_node("CrimsonSkills")
	kit.might = 1.0 # Base numbers; the campaign multiplies them.
	var air = world.live_foes[1].node
	var ground = world.live_foes[0].node
	var flank = world.live_foes[2].node
	for entry in world.live_foes:
		entry.node.set_physics_process(false)
		entry.node.position.x = 1910.0
	hero.position.x = 830.0
	hero.facing = 1.0
	air.position.x = 1110.0
	air.flight_height = 97.0
	kit.meter = 100.0
	kit.get_node("/root/Progression").set("_crit_roll_for_test",0.99)
	key(KEY_B)
	await frames(3)
	check(kit.burst_left>8.9,"actual Burst key activates")
	var initial_air: int = air.hp
	key(KEY_7)
	await frames(29)
	check(initial_air-air.hp==88,"two real Ráfaga projectiles hit a high Grifo before first burn tick")
	kit._cooldowns[&"rafaga"] = 0.0
	hero.combat_fx.hitstop_left = 0.0
	initial_air = air.hp
	key(KEY_7)
	await frames(3)
	air.position.y -= 185.0
	await frames(25)
	var burn_credit: int = int(kit.burn_targets[air.get_instance_id()].dealt)
	check(initial_air-air.hp<=burn_credit,"Ráfaga doesn't track an enemy leaving the locked line")
	air.position.x = 1900.0
	air.position.y += 185.0
	ground.position.x = hero.position.x+72
	flank.position.x = hero.position.x+99
	var start_x: float = hero.position.x
	var first_hp: int = ground.hp
	var second_hp: int = flank.hp
	var burn_one: int = kit.burn_targets[ground.get_instance_id()].dealt
	var burn_two: int = kit.burn_targets[flank.get_instance_id()].dealt
	key(KEY_8)
	await frames(31)
	check(hero.position.x>start_x+90.0 and first_hp-ground.hp-(int(kit.burn_targets[ground.get_instance_id()].dealt)-burn_one)==89,"Embestida keeps real dash and hits first grounded foe exactly once")
	check(second_hp-flank.hp-(int(kit.burn_targets[flank.get_instance_id()].dealt)-burn_two)==89,"swept dash also hits a second real foe only once")
	kit._cooldowns[&"embestida"] = 0.0
	await frames(20)
	hero.touch_jump = true
	await frames(13)
	check(not hero.is_on_floor(),"actual jump puts the follow-up dash in the air")
	air.position.x = hero.position.x+112.0
	initial_air = air.hp
	burn_credit = int(kit.burn_targets[air.get_instance_id()].dealt)
	key(KEY_8)
	await frames(32)
	check(initial_air-air.hp-(int(kit.burn_targets[air.get_instance_id()].dealt)-burn_credit)==89,"aerial Embestida hits the elevated Grifo without changing movement")
	if failures == 0:
		print("Burst specials: true keyboard input; fixed twin lines hit elevated foe, can miss; one swept strike per body on ground and in air.")
	quit(1 if failures else 0)
