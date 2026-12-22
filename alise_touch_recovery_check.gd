extends SceneTree
## Exercises the real mobile input route and actual World One platform shapes.

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func require(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", reason)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func tap(index: int, at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func drag(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func verify() -> void:
	root.size = Vector2i(1280,720)
	var world = preload("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	for map in [1,2]:
		world.play_map(map)
		world.boss.set_physics_process(false)
		var motor = world.alise
		var hud = world.arena.get_node("HUD/Touch")
		var kit = motor.get_node("CrimsonSkills")
		var ledge: Vector4 = world.arena.get_node("WorldOneTerrain").route[0]
		await ticks(44)
		motor.position.x = ledge.x
		motor.reset_physics_interpolation()
		await ticks(3)
		require(motor.is_on_floor(), "stand on the actual floor beneath first platform in 1-%s" % map)
		var origin: Vector2 = hud.rest_origin()
		tap(1,origin,true)
		drag(1,origin + Vector2(1,66))
		await ticks(4)
		require(hud.finger == 1 and motor.is_crouching,"real touch lowers capsule below the one-way lip")
		if map == 1:
			kit.meter = 100.0
			require(kit.try_cast(&"burst") and kit.burst_left > 0.0,"same state during Crimson Burst")
		tap(1,origin + Vector2(1,66),false,true)
		await ticks(9)
		require(hud.finger == -1 and not motor.touch_crouch and not motor.is_crouching,"cancel below one-way platform stands in 1-%s" % map)
		require(absf(motor.position.x - ledge.x) < 1.0,"standing should not teleport from the lip")
		var before: float = motor.position.x
		tap(2,origin,true)
		drag(2,origin + Vector2(74,3))
		await ticks(14)
		require(motor.position.x - before > 30.0,"move right after cancellation under the actual platform in 1-%s" % map)
		tap(2,origin + Vector2(74,3),false)
		await ticks(12)

	var motor = world.alise
	var hud = world.arena.get_node("HUD/Touch")
	var origin: Vector2 = hud.rest_origin()
	var attack: Vector2 = hud.action_rect(&"ataque").get_center()
	tap(3,origin,true)
	drag(3,origin + Vector2(67,9))
	tap(4,attack,true)
	require(hud.finger == 3 and hud.attack_finger == 4,"two real mobile touches registered")
	world.toggle_menu()
	await ticks(2)
	require(hud.finger == -1 and hud.attack_finger == -1 and not motor.touch_attack_held and is_zero_approx(motor.touch_axis),
		"opening map menu releases touches even when the arena is disabled")
	tap(3,origin,false)
	tap(4,attack,false)
	world.toggle_menu()
	var current: float = motor.position.x
	tap(7,origin,true)
	drag(7,origin + Vector2(-74,8))
	await ticks(17)
	require(hud.finger == 7 and motor.position.x < current-30.0,"fresh Android press steers after the map menu")
	tap(7,origin,false)
	await ticks(15)

	# A real solid fixture still blocks expansion, but cannot lock all
	# horizontal motion after the player asks to leave it.
	motor.position.x = 965.0
	motor.reset_physics_interpolation()
	await ticks(5)
	tap(8,origin,true)
	drag(8,origin + Vector2(0,63))
	await ticks(4)
	var tunnel := StaticBody2D.new()
	var cap := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(82,12)
	cap.shape = rect
	tunnel.position = motor.position + Vector2(0,-30.0)
	tunnel.add_child(cap)
	world.arena.add_child(tunnel)
	await ticks(2)
	tap(8,origin,false)
	await ticks(3)
	require(motor.is_crouching, "genuine solid overhead clearance still enforced")
	var crawl_start: float = motor.position.x
	tap(9,origin,true)
	drag(9,origin+Vector2(74,2))
	await ticks(7)
	require(motor.is_crouching and motor.position.x > crawl_start + 5.0,"short capsule steers out rather than freezing")
	await ticks(35)
	require(not motor.is_crouching and motor.position.x > crawl_start + 70.0, "standing resumes once clear of solid ceiling")
	tap(9,origin,false)
	print("Actual mobile touch route: both first lips, Burst crouch release, menu touch cleanup and solid overhang escape.")
	quit(1 if failed else 0)
