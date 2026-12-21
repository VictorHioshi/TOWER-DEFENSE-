extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var stage: Node = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var player = stage.get_node("Alise")
	var skills = player.get_node("CrimsonSkills")
	var fx = stage.get_node("CrimsonArt/EvolutionFX")
	var manager = root.get_node("VFXManager")
	stage.get_node("Golem").set_physics_process(false)
	for i in 45:
		await physics_frame
	skills.meter = 100.0
	var ok: bool = skills.try_cast(&"burst")
	for quality in [0,1,2]:
		manager.evolution_quality = quality
		for i in 20:
			await physics_frame
		ok = ok and fx.profile == quality and fx.fade > 0.0
		for i in 30:
			fx._contact(player.global_position,1.0)
		ok = ok and fx.events.size() <= fx.MAX_BURSTS
	ok = ok and skills.burst_left > 0.0 and not paused
	player.touch_jump = true
	for i in 6:
		await physics_frame
	ok = ok and not player.is_on_floor() and player.velocity.y < 0
	skills.burst_left = 0.0
	for i in 80:
		await physics_frame
	ok = ok and fx.fade == 0.0 and fx.events.is_empty()
	print("Evolution: quality tiers and bounded effects, live movement, cleanup: ",ok)
	quit(0 if ok else 1)
