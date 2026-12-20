extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",why)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func key(code: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(index: int, pos: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func drag(index: int, pos: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = pos
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func launch_on(motor: CharacterBody2D, ledge: StaticBody2D) -> void:
	motor.global_position = ledge.global_position - Vector2(0,64)
	motor.velocity = Vector2.ZERO
	motor.reset_physics_interpolation()
	await frames(15)

func verify() -> void:
	root.size = Vector2i(1280,720)
	var world = preload("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	world.play_map(2)
	world.boss.set_physics_process(false)
	var motor = world.alise
	var terrain := world.arena.get_node("WorldOneTerrain") as Node2D
	var upper := terrain.get_node("Ledge1") as StaticBody2D
	var lower := upper.duplicate() as StaticBody2D
	lower.name = "TestLowerLedge"
	lower.position.y += 47
	terrain.add_child(lower)
	var hud = world.arena.get_node("HUD/Touch")
	var kit = motor.get_node("CrimsonSkills")
	await launch_on(motor,upper)
	expect(motor.drop_through_floor()==upper,"stand on the real World One ledge")
	var initial: Vector2 = motor.global_position
	key(KEY_DOWN,true)
	await frames(4)
	expect(motor.is_crouching and motor.drop_through_floor()==upper,"Down crouches on real one-way support")
	key(KEY_UP,true)
	await frames(3)
	expect(motor.global_position.y>initial.y+2 and motor.velocity.y>0 and motor.get_collision_exceptions().has(upper),"down+jump starts one downward traversal")
	expect(not motor.get_collision_exceptions().has(lower) and motor.air_jump,"only the supporting actor excluded; aerial jump preserved")
	await frames(28)
	expect(motor.is_on_floor() and motor.drop_through_floor()==lower,"lower one-way catches the held combo")
	key(KEY_UP,true,true)
	await frames(16)
	expect(motor.drop_through_floor()==lower and not motor.get_collision_exceptions().has(upper),"held or echoed jump does not chain and bypass expires")
	key(KEY_UP,false)
	key(KEY_DOWN,false)
	await frames(4)

	var origin: Vector2 = hud.rest_origin()
	var jump: Vector2 = hud.action_rect(&"salto").get_center()
	tap(3,origin,true)
	drag(3,origin+Vector2(0,61))
	await frames(4)
	tap(4,jump,true)
	await frames(4)
	expect(motor.get_collision_exceptions().has(lower) and motor.velocity.y>0.0,"real multitouch drops the second platform")
	tap(4,jump,false)
	tap(3,origin,false)
	await frames(35)
	expect(motor.is_on_floor() and motor.drop_through_floor()==null and absf(motor.position.y-560.0)<2.0,"solid map floor catches the fall")
	# Standard floor combo still behaves like the ordinary jump; cannot bypass it.
	key(KEY_DOWN,true)
	await frames(4)
	key(KEY_UP,true)
	await frames(2)
	expect(motor.velocity.y < -690.0 and motor.get_collision_exceptions().is_empty(),"solid floor retains normal jump")
	key(KEY_UP,false)
	key(KEY_DOWN,false)
	await frames(55)
	await launch_on(motor,upper)
	kit.meter = 100.0
	expect(kit.try_cast(&"burst"),"enter genuine Crimson Burst")
	tap(5,origin,true)
	drag(5,origin+Vector2(0,65))
	await frames(4)
	tap(6,jump,true)
	await frames(4)
	expect(kit.burst_left>0.0 and motor.velocity.y>0 and motor.get_collision_exceptions().has(upper),"drop-through works during Burst")
	tap(6,jump,false)
	tap(5,origin,false)
	await frames(25)
	expect(motor.drop_through_floor()==lower,"Burst still lands safely on lower point")
	print("Selective platform drop: real World map, keyboard, two touch fingers, lower one-way support, solid floor, Burst, no held chain.")
	quit(1 if failed else 0)
