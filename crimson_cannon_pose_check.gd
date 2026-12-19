extends SceneTree

var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func ticks(count: int) -> void:
	for _i in range(count):
		await physics_frame

func verify_pose(kit: Node) -> void:
	for side in [-1.0, 1.0]:
		for i in range(2):
			var pose: Transform2D = kit.cannon_draw_pose(i, side)
			var nozzle: Vector2 = kit.cannon_nozzle(i, side)
			expect((pose * Vector2(kit.cannon_width(i)*0.48, 0)).is_equal_approx(nozzle),
				"Presentation moved the origin off the live barrel.")

func verify() -> void:
	var scene: Node = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Alise")
	var kit: Node = player.get_node("CrimsonSkills")
	var boss: Node = scene.get_node("Golem")
	boss.set_physics_process(false)
	await ticks(35)
	boss.position.x = 1800
	expect(is_zero_approx(kit.cannon_recoil(0)) and is_zero_approx(kit.cannon_recoil(1)),
		"Idle barrels are recoiling before any shot.")
	kit.meter = 100.0
	expect(kit.try_cast(&"burst"), "Real Burst did not activate.")
	for weapon in range(3):
		player.weapon = weapon
		verify_pose(kit)
		var idle: Transform2D = kit.cannon_draw_pose(0, 1.0)
		await ticks(8)
		var anim: Transform2D = kit.cannon_draw_pose(0, 1.0)
		expect(not idle.x.is_equal_approx(anim.x), "Idle barrel orientation is static.")
		player.facing = -1.0 if weapon%2 == 1 else 1.0
		player.fire()
		var lead: float = kit.cannon_recoil(0)
		var far: float = kit.cannon_recoil(1)
		expect(lead > 0.9 and far > 0.45 and lead > far, "The two real spawn-tick reactions did not differ.")
		verify_pose(kit)
		await ticks(3)
		expect(kit.cannon_recoil(1) > far, "Far barrel did not show delayed visual follow-through.")
		verify_pose(kit)
		await ticks(28)
		expect(is_zero_approx(kit.cannon_recoil(0)) and is_zero_approx(kit.cannon_recoil(1)),
			"Barrels did not return to calm idle.")
		expect(kit.burst_left > 0.0, "The passive shots shortened Burst.")
	player.facing = -1.0
	expect(kit.try_cast(&"rafaga"), "Manual volley did not cast.")
	expect(kit.cannon_recoil(0) > 1.1 and kit.cannon_recoil(1) > 0.6 and kit.rafaga_nozzles.size() == 2,
		"Manual volley lacked a stronger twin reaction on the launch beat.")
	verify_pose(kit)
	for j in range(kit.rafaga_nozzles.size()):
		expect(kit.rafaga_nozzles[j].is_equal_approx(kit.cannon_nozzle(j, -1.0)),
			"Manual volley changed mechanical firing origin.")
	print("Cannon presentation: idle sway, two spawn-tick recoil curves, manual pulse, invariant actual nozzles.")
	quit(1 if failures else 0)
