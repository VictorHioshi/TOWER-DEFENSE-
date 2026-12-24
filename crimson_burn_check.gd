extends SceneTree

var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func frames(count: int) -> void:
	for _i in count:
		await physics_frame

func quiet_wave(world: Node) -> void:
	for entry in world.live_foes:
		entry.node.set_physics_process(false)

func ignite(kit: Node) -> bool:
	kit.meter = 100.0
	return kit.request_input_cast(&"burst")==kit.INPUT_CAST

func verify() -> void:
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await frames(32)
	var hero = world.alise
	var kit = hero.get_node("CrimsonSkills")
	check(world.live_foes.size()==5,"actual 1-1 starting wave")
	quiet_wave(world)
	var gryphon: Node2D = world.live_foes[1].node
	var armor = world.live_foes[4].node
	var other_ids: Array = world.live_foes.map(func(entry): return entry.node.get_instance_id())
	gryphon.position.x = 2120.0
	gryphon.flight_height = 107.0
	armor.facing = -1.0
	check(armor.armor_protecting(),"fifth foe has a frontal armor plate")
	var hits: int = hero.combat_fx.confirmed_hits
	check(ignite(kit) and kit.burn_targets.size()==5,"actual Burst input ignites every living member, including distant flying foe")
	for id in other_ids:
		check(kit.burn_targets.has(id),"each actor owned by this arena receives one snapshot entry")
	await frames(46)
	check(gryphon.hp==350 and armor.hp==500,"no damage before full first second")
	await frames(16)
	check(gryphon.hp==345 and armor.hp==492 and kit.burn_beats==1,"first tick is cumulative 1.5% rounded without armor reduction")
	check(armor.guard_glint==0.0 and armor.flash==0.0 and hero.combat_fx.confirmed_hits==hits
		and not hero.combat_fx.is_hitstopped() and kit.meter==0.0,"burn does not flash, trigger hitstop or recharge Burst")
	await frames(123)
	check(gryphon.hp==334 and armor.hp==477 and kit.burn_beats==3,"fractional damage carries between ticks")
	for foe in world.live_foes:
		foe.node.position.x = hero.position.x+(700.0 if foe.node!=gryphon else 900.0) # Out of the closing beam.
	await frames(370)
	check(gryphon.hp==303 and armor.hp==432 and kit.burn_beats==9 and is_zero_approx(kit.burst_left)
		and kit.burn_targets.is_empty() and kit.meter==0.0,"full duration lands all nine ticks and clears the effect")
	var xp: int = world.progression.total_xp
	world.play_map(1)
	await frames(22)
	hero = world.alise
	kit = hero.get_node("CrimsonSkills")
	quiet_wave(world)
	armor = world.live_foes[4].node
	armor.hp = 4
	check(ignite(kit),"second independent Burst")
	await frames(87)
	check(world.defeated==1 and world.progression.total_xp-xp==world.progression.dungeon_foe_xp(1)
		and kit.burn_targets.size()==4,"burn KO awards precisely one normal kill and XP")
	for entry in world.live_foes:
		entry.node.accept_damage(99999)
	await frames(56)
	quiet_wave(world)
	check(world.wave_number==2 and world.live_foes.size()==6 and kit.burst_left>2.0 and kit.burn_targets.is_empty(),"fresh reinforcements are not retroactively ignited")
	await frames(60)
	for entry in world.live_foes:
		check(entry.node.hp==entry.node.max_health(),"unmarked reinforcement loses no HP")
	world.play_map(0)
	await frames(24)
	hero = world.alise
	kit = hero.get_node("CrimsonSkills")
	var golem = world.boss
	golem.set_physics_process(false)
	check(ignite(kit) and kit.burn_targets.size()==1,"Cathedral practice arena uses the same real Burst input")
	await frames(62)
	check(golem.hp==591 and golem.flash==0.0 and kit.burn_beats==1,"600 HP Golem gets a quiet nine-damage tick")
	if failures == 0:
		print("Burst burn: airborne/offscreen and armor, nine rounded ticks, quiet damage, once-only kill XP, no future waves, Cathedral.")
	quit(1 if failures else 0)
