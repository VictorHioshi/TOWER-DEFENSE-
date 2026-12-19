extends SceneTree
var failed := false
var rounds: Array[Dictionary] = []

func _initialize() -> void:
	verify.call_deferred()

func want(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", why)

func ticks(n: int) -> void:
	for i in range(n):
		await physics_frame

func verify() -> void:
	var stage: Node = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var player = stage.get_node("Alise")
	var boss = stage.get_node("Golem")
	var kit = player.get_node("CrimsonSkills")
	var art = stage.get_node("CrimsonArt")
	var presenter = root.get_node("VFXManager")
	var trail_fx = stage.get_node("ReticlePrecisionFX")
	boss.set_physics_process(false)
	kit.reticle_round.connect(func(from: Vector2, to: Vector2, dir: float, index: int, hit: bool):
		rounds.append({"from":from,"to":to,"d":dir,"index":index,"hit":hit,"tick":Engine.get_physics_frames(),
			"hp":boss.hp,"stop":player.combat_fx.hitstop_left}))
	await ticks(38)
	boss.position.x = player.position.x + 195.0
	var p0: Vector2 = boss.global_position+Vector2(0,-72)
	var hp: int = boss.hp
	var clock := Engine.get_physics_frames()
	var position_at_cast: Vector2 = player.position
	player.touch_axis = 0.5
	want(kit.try_cast(&"reticula"), "Target lock did not start.")
	await ticks(8)
	boss.position.x += 26
	await ticks(3)
	want(rounds.is_empty() and boss.hp == hp and kit.reticle_aim_point(p0).x > p0.x
		and player.position.x > position_at_cast.x+6.0,
		"Lock damaged early, lost tracking, or disabled movement.")
	player.touch_axis = 0.0
	await ticks(7)
	want(rounds.size()==1 and boss.hp==hp-7 and rounds[0].tick-clock>=14,
		"First round missed its deadline or hit more than once.")
	var labels: Array = presenter._numbers.filter(func(n: Dictionary): return n.age >= 0.0)
	want(labels.size()==1 and labels[0].label.text=="7" and boss.material != null, "Damage number or white flash absent on hit.")
	want(trail_fx.get_child_count() > 0, "Missing reusable additive trail pool.")
	var allocated: int = trail_fx.get_child_count(true)
	await ticks(23)
	want(rounds.size()==4 and boss.hp==hp-36, "Barrage did not deal 7 + 7 + 7 + 15.")
	if rounds.size()==4:
		for i in range(4):
			want(rounds[i].hit and rounds[i].index==i and rounds[i].d>0, "Barrage round order or direction wrong.")
			want(is_equal_approx(rounds[i].stop,0.1 if i==3 else 0.0), "Hitstop fired early or was not 100ms on the remate.")
			if i>0:
				want(rounds[i].tick-rounds[i-1].tick >= 5, "Rounds were not visually staggered.")
	want(presenter._wave_age >= 0.0 and player.combat_fx.confirmed_hits == 4 and not paused,
		"Finisher lacks shockwave or a contact was counted twice.")
	await ticks(40)
	want(is_zero_approx(player.combat_fx.hitstop_left) and presenter._wave_age < 0.0 and trail_fx.get_child_count(true) == allocated,
		"Hitstop, wave or trail pooling failed cleanup.")
	await ticks(310)
	rounds.clear()
	boss.position.x = player.position.x + 600.0
	var misses_hp: int = boss.hp
	want(kit.try_cast(&"reticula"), "Could not fire a miss after cooldown.")
	await ticks(47)
	want(rounds.size()==4 and rounds.all(func(v:Dictionary): return not v.hit and is_zero_approx(v.stop))
		and boss.hp==misses_hp and presenter._wave_age < 0.0,
		"An out-of-range lock faked a hit, gave a wave, or caused hitstop.")
	want(art.motifs.size() <= art.MAX_MOTIFS and art.particles.size() <= art.MAX_PARTICLES,
		"Retícula exceeded shared presentation caps.")
	print("Retícula: tracked lock, four timed contacts (36 damage), 100ms confirmed remate, additive pool, fair miss.")
	quit(1 if failed else 0)
