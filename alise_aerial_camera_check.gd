extends SceneTree

const FOCUS := preload("res://alise_focus_camera.gd")
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", what)

func ticks(n: int) -> void:
	for _i in n:
		await physics_frame

func verify() -> void:
	var plan := FOCUS.aerial_framing(720.0, 1.56, 278.0, -260.0)
	var half := 360.0 / plan.y
	expect(plan.y >= FOCUS.AIR_MIN_ZOOM and plan.y < 1.56 and plan.x + half >= 329.9,
		"planned rise gives the landing floor space at a modest zoom")
	var stage: Node2D = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var p = stage.get_node("Alise")
	var b = stage.get_node("Golem")
	var kit = p.get_node("CrimsonSkills")
	var c: Camera2D = p.get_node("Camera2D")
	b.set_physics_process(false)
	b.position = Vector2(820.0, 610.0)
	b.mode = b.CHARGE_RECOVER
	b._update_hud()
	expect("ABERTURA" in b.boss_label.text, "actual vulnerable encounter cue is active")

	for burst in [false, true]:
		root.size = Vector2i(1600 if burst else 1280, 720)
		p.position = Vector2(400.0, 560.0)
		p.velocity = Vector2.ZERO
		kit.burst_left = 4.0 if burst else 0.0
		c.position = Vector2(0.0, FOCUS.Y_ANCHOR)
		c.reset_smoothing()
		await ticks(60)
		expect(p.is_on_floor() and absf(c.position.y - FOCUS.Y_ANCHOR) < 0.5, "ground camera starts at the original frame")
		expect(root.get_visible_rect().size.x >= (1580.0 if burst else 1270.0), "expected landscape viewport is in use")
		var original_y: float = p.position.y
		c.offset = Vector2(3.0, -4.0)
		p.touch_jump = true
		var min_floor := INF
		var min_head := INF
		var min_boss := INF
		var min_zoom := c.zoom.x
		var min_y := original_y
		var samples := 0
		var second_start := original_y
		var first_launch := 0.0
		var second_launch := 0.0
		for i in range(108):
			if i == 23:
				second_start = p.position.y
				p.touch_jump = true
			await physics_frame
			if i == 0:
				first_launch = -p.velocity.y
			elif i == 23:
				second_launch = -p.velocity.y
			if p.is_on_floor() or i < 4:
				continue
			# The viewport canvas transform includes Camera2D's own
			# smoothing, not merely the script's goal or local position.
			var view := root.get_visible_rect().size
			var screen := root.get_canvas_transform()
			var landing: Vector2 = screen * Vector2(p.position.x, b.position.y)
			var alise_head: Vector2 = screen * Vector2(p.position.x, p.position.y - 60.0)
			var boss_feet: Vector2 = screen * b.position
			var boss_head: Vector2 = screen * (b.position - Vector2(0.0, 151.0))
			min_floor = minf(min_floor, view.y - landing.y)
			min_head = minf(min_head, alise_head.y)
			min_boss = minf(min_boss, minf(minf(boss_feet.x-50.0*c.zoom.x, view.x-boss_feet.x-50.0*c.zoom.x),
				minf(boss_head.y, view.y-boss_feet.y)))
			min_zoom = minf(min_zoom, c.zoom.x)
			min_y = minf(min_y, p.position.y)
			samples += 1

		expect(samples > 40 and absf(first_launch - 760.0) < 0.1 and absf(second_launch - 402.0) < 0.1,
			"both distinct real impulses were seen by the camera, including in Burst")
		expect(absf(second_start - min_y - 45.93) < 0.6 and original_y - min_y > 201.0,
			"actual double jump reaches the revised useful apex, not just the first jump")
		expect(min_floor > 10.0 and min_head > 10.0 and min_boss > 10.0,
			"actual smoothed viewport keeps Alise, complete boss and landing floor visible")
		expect(min_zoom < 1.49 and min_zoom >= FOCUS.AIR_MIN_ZOOM, "widens during climb, but never to a distant view")
		expect(c.offset == Vector2(3.0, -4.0), "camera leaves CombatFX offset untouched")
		await ticks(42)
		expect(p.is_on_floor() and absf(c.position.y - FOCUS.Y_ANCHOR) < 0.5, "camera settles back to original framing")
		print("Aerial camera ", "20:9/Burst" if burst else "16:9/base", ": sample count ", samples,
			", minimum floor/head/boss margins %.1f / %.1f / %.1f, min zoom %.3f" % [min_floor, min_head, min_boss, min_zoom])
	if not failed:
		print("PASS: original ground and warning composition, aerial double-jump floor/boss visible, with Burst and camera offset parity")
	quit(1 if failed else 0)
