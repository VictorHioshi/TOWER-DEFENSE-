extends SceneTree

var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(value: bool, reason: String) -> void:
	if not value:
		failures += 1
		if failures < 8:
			printerr("FAIL: ",reason)

func ticks(n: int) -> void:
	for _i in n:
		await physics_frame

func verify() -> void:
	var level: Node2D = preload("res://training.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Alise")
	var rig = p.get_node("Rig")
	var hd = p.get_node("HDVisual")
	var kit = p.get_node("CrimsonSkills")
	var art = level.get_node("CrimsonArt")
	var boss := level.get_node("Golem") as Node2D
	boss.set_physics_process(false)
	boss.position.x = 3000.0
	await ticks(38)
	for direction in [1.0,-1.0]:
		p.position = Vector2(580,560)
		p.velocity = Vector2.ZERO
		p.touch_axis = 0.0
		kit.meter = 100.0
		if kit.burst_left <= 0.0 and kit.cooldown_left(&"burst") <= 0.0:
			check(kit.try_cast(&"burst"),"Burst refused at full meter")
		else:
			kit.burst_left = kit.BURST_DURATION
		await ticks(60)
		p.touch_axis = direction
		await ticks(8)
		p.touch_jump = true
		await ticks(3)
		var observed := {}
		var takeoff := false
		var apex := false
		var fall := false
		var second_apex := false
		var second_fall := false
		var shots: int = p.shot_count
		for i in range(75):
			if i == 27:
				p.touch_jump = true
			if i in [11, 30]:
				p.touch_attack = true
			await physics_frame
			if p.is_on_floor():
				continue
			var clip: String = rig.sprite_state
			if not clip.begins_with("salto") and not clip.begins_with("doble_salto"):
				continue
			observed[clip] = true
			check(rig.visible and not hd.body.visible and rig.burst_airborne(), "wrong visual owns the aerial pose")
			check(rig.material == rig.burst_material and rig.burst_material.get_shader_parameter("airborne") == 1.0,
				"aerial hair shader dropped from authored jump frame")
			check(art.air_flame >= 0.64 and art.entry >= 0.95 and rig.visual_facing == direction,
				"body fire disappeared midair or pointed the wrong way")
			if p.air_jump:
				takeoff = takeoff or p.velocity.y < -350.0
				apex = apex or absf(p.velocity.y) < 76.0
				fall = fall or p.velocity.y > 0.0
			else:
				second_apex = second_apex or absf(p.velocity.y) < 80.0
				second_fall = second_fall or p.velocity.y > 100.0
		check(takeoff and apex and fall and second_apex and second_fall and observed.size() == 4 and p.shot_count == shots + 2,
			"all air poses, both apexes, descent and shots must really happen")
		await ticks(14)
		check(p.is_on_floor() and art.air_flame < 0.02 and art.entry > 0.95,
			"ground hover should take over without restarting Burst")
		p.touch_axis = 0.0
	p.touch_jump = true
	await ticks(8)
	check(not p.is_on_floor() and art.air_flame >= 0.95, "expiry test did not begin midair")
	kit.burst_left = 0.018
	await ticks(14)
	check(not p.is_on_floor() and not rig.burst_airborne() and art.air_flame < 0.02 and art.entry < 0.02,
		"visual must actually turn off once Burst ends in the air")
	if failures == 0:
		print("PASS: visible fire throughout both jumps, four authored air clips, both facings, aerial shots, landing, and real expiry")
	quit(1 if failures else 0)
