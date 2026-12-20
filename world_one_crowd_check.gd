extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(70)
	var hero = world.alise
	hero.set_physics_process(false)
	# Bring the actual final wave online through campaign casualty processing.
	for wave in 2:
		for row in world.live_foes:
			row.node.accept_damage(10000)
		await ticks(90)
	expect(world.live_foes.size()==9, "the full final wave still enters")
	hero.position.x = 830.0
	hero.reset_physics_interpolation()
	var sample_count := 0
	var min_space := 0.0
	var warning_kinds := {}
	var overlapping_warnings := 0
	var concurrent_power_warning := 0
	var two_sides := 0
	for frame in 540:
		hero.health = 100
		await physics_frame
		var previous: Array[float] = []
		var warnings := 0
		var in_flight := 0
		var left := false
		var right := false
		for row in world.live_foes:
			var enemy = row.node
			if enemy.forecast_progress()>=0.0:
				warnings += 1
				warning_kinds[enemy.world_variant] = true
			if enemy._power_remaining>0.0:
				in_flight += 1
			if enemy.world_variant!=enemy.GRYPHON and enemy.hp>0:
				previous.append(enemy.position.x)
				left = left or enemy.position.x<hero.position.x-50.0
				right = right or enemy.position.x>hero.position.x+50.0
		overlapping_warnings += int(warnings>1)
		concurrent_power_warning += int(in_flight>0 and warnings>0)
		if frame>165:
			sample_count += 1
			two_sides += int(left and right)
			previous.sort()
			var nearest := INF
			for i in range(1,previous.size()):
				nearest = minf(nearest,previous[i]-previous[i-1])
			min_space += nearest
	expect(overlapping_warnings == 0 and concurrent_power_warning == 0,"exclusive telegraphs, no new warning over a traveling power")
	expect(warning_kinds.size()>=2,"multiple variants get an attack turn")
	expect(two_sides > sample_count/2,"real foes pressure both flanks rather than piling on Alise")
	expect(min_space/maxf(1.0,float(sample_count)) > 51.0,"crowd maintains useful ground gaps after settling")
	print("World I crowd: %d samples, both flanks=%d, average closest pair %.1f px, warning overlaps=%d, projectile plus warning=%d, distinct attack variants=%d" %
		[sample_count,two_sides,min_space/maxf(1.0,float(sample_count)),overlapping_warnings,concurrent_power_warning,warning_kinds.size()])
	quit(1 if failed else 0)

func ticks(number: int) -> void:
	for _i in number:
		await physics_frame

func expect(value: bool, note: String) -> void:
	if not value:
		failed = true
		printerr("FAIL: ",note)
