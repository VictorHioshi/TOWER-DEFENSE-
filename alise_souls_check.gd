extends SceneTree
## Souls, magazine, Burst judgement and stage bosses, in the real campaign.
var failures := 0
func _initialize() -> void: run.call_deferred()
func want(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",note)
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var progress := root.get_node("Progression")
	progress.load_from("")
	progress.set("_crit_roll_for_test",0.99)
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(50)
	var hero = world.alise
	var kit = hero.crimson_skills
	hero.equipped_skill_slots.assign([1,3,4])
	want(hero.magazine.enabled,"campaign uses magazines")
	for entry in world.live_foes:
		entry.node.set_physics_process(false)
		entry.node.position.x = hero.position.x+1200.0
	var foe = world.live_foes[0].node
	# Magazine
	hero.magazine.rounds[0] = 1
	hero.touch_attack = true
	await ticks(2)
	want(hero.magazine.reload_left>0.0 and not hero.magazine.can_fire(),"last round starts the reload")
	var shots: int = hero.shot_count
	hero.touch_attack_held = true
	await ticks(20)
	want(hero.shot_count==shots,"held fire waits for the reload")
	hero.touch_attack_held = false
	for i in 40:
		if hero.magazine.progress()>=0.52: break
		await physics_frame
	hero.touch_attack = true
	await ticks(1)
	want(hero.magazine.empowered and hero.magazine.reload_left<=0.0,"tap in the window is a perfect reload")
	await ticks(20)
	# Execution takes the soul, next skill spends it
	foe.position.x = hero.position.x+150.0
	hero.facing = 1.0
	foe.hp = 40
	want(kit.try_cast(&"ejecucion"),"Ejecución casts")
	await ticks(24)
	want(foe.hp==0 and hero.souls.souls.size()==1 and hero.souls.souls[0].kind==&"lancero","executed lancer leaves its soul")
	var next = world.live_foes.filter(func(e): return e.node.hp>0)[0].node
	next.position.x = hero.position.x+185.0
	next.flight_height = 60.0
	var before: int = next.hp
	want(kit.try_cast(&"danza"),"Danza casts")
	want(hero.souls.souls.is_empty(),"the skill spends the soul")
	await ticks(45)
	want(next.hp<before,"the ghost damages a foe outside the skill itself")
	# Judgement
	kit.meter = 100.0
	want(kit.try_cast(&"burst"),"Burst casts")
	next.position.x = hero.position.x+420.0
	kit.burst_left = 0.05
	kit.burn_targets.clear()
	before = next.hp
	hero.facing = 1.0
	await ticks(6)
	want(next.hp<before-100,"Burst ends with a real beam")
	# Both stage bosses wear the lancer and gryphon art
	for variant in [0,1]:
		var chief := Node2D.new()
		chief.set_script(load("res://world_one_boss.gd"))
		chief.crown_as_boss()
		chief.configure_world_variant(variant,300)
		chief.position = Vector2(hero.position.x+700.0,world.gate.position.y)
		world.arena.add_child(chief)
		await ticks(3)
		want(chief.picture.texture==chief.PORTRAITS[variant] and chief.projectile_hitbox().size.y>100.0,"boss is a large original foe")
		chief.hp = 140
		want(chief.raging() and chief._pace_scale()>1.0,"boss rages under half health")
		chief.queue_free()
	await ticks(2)
	print("Souls: execution, spectral strike, active reload, Burst judgement, two crowned bosses.")
	quit(1 if failures else 0)
