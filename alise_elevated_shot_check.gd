extends SceneTree

const Shot := preload("res://training_shot.gd")
var failed := false

class Target extends Node2D:
	var hp := 100
	var shape: Rect2
	func projectile_hitbox() -> Rect2:
		return shape
	func hit_segment(a: Vector2,b: Vector2,damage: int) -> bool:
		if not shape.has_point(a) and not shape.has_point(b):
			return false
		hp -= damage
		return true

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, text: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",text)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func shift(down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SHIFT
	event.keycode = KEY_SHIFT
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func find_round(scene: Node) -> Node2D:
	for c in scene.get_children():
		if c.get_script() == Shot and not c.is_queued_for_deletion():
			return c
	return null

func verify() -> void:
	root.get_node("Progression").set("_crit_roll_for_test", 0.99)
	root.size = Vector2i(1280,720)
	var scene = preload("res://training.tscn").instantiate()
	var bird = scene.get_node("Golem")
	bird.set_script(load("res://world_one_boss.gd"))
	bird.configure_world_variant(1,500)
	root.add_child(scene)
	bird.set_physics_process(false)
	bird.position.x = 3100.0
	var motor = scene.get_node("Alise")
	var hud = scene.get_node("HUD/Touch")
	var hd = motor.get_node("HDVisual")
	motor.weapon = 1
	await ticks(42)
	var origin: Vector2 = hud.rest_origin()
	var button: Vector2 = hud.action_rect(&"ataque").get_center()
	touch(1,origin,true)
	drag(1,origin + Vector2(42,-59))
	await ticks(3)
	check(motor.touch_aim_high and motor.touch_axis > 0.45 and motor.is_on_floor() and not motor.is_crouching,"diagonal touch aims and steers, does not jump")
	touch(1,origin,false)
	await ticks(15)
	check(not motor.touch_aim_high,"release clears pitch")
	for side: float in [1.0,-1.0]:
		bird.hp = 500
		bird.position = Vector2(motor.position.x+side*185.0,610.0)
		bird.flight_height = 178.0
		motor.facing = side
		motor.attack_left = 0.0
		if side > 0.0:
			shift(true)
			motor.touch_attack = true
		else:
			touch(2,origin,true)
			drag(2,origin + Vector2(0,-65))
			touch(3,button,true)
			touch(3,button,false)
		await ticks(1)
		var round := find_round(scene)
		check(is_instance_valid(round) and round.shot_pitch > 0.0 and motor.is_on_floor(),"deliberate angled shot while grounded")
		if is_instance_valid(round):
			check(round.direction == side and round.visual_launch_offset == Vector2.ZERO,"both facings fly from the rendered muzzle")
			check(round.global_position.distance_to(hd.muzzle.global_position) < 26.0,"first segment begins at visible muzzle")
			var at: Vector2 = round.global_position
			await ticks(2)
			if is_instance_valid(round):
				check((round.global_position.x-at.x)*side > 10.0 and round.global_position.y < at.y - 10.0,"mirrored shot climbs")
		shift(false)
		if side < 0.0:
			touch(2,origin,false)
		await ticks(55)
		check(bird.hp == 494,"elevated rifle hits the genuine airborne gryphon for original six")
	# Flat ordinary shots do not automatically go after the airborne actor.
	bird.hp = 500
	bird.position.x = motor.position.x + 180.0
	motor.facing = 1.0
	motor.attack_left = 0.0
	motor.touch_attack = true
	await ticks(1)
	var flat := find_round(scene)
	check(is_instance_valid(flat) and flat.shot_pitch == 0.0,"ordinary rifle remains flat")
	var flat_y: float = flat.global_position.y if is_instance_valid(flat) else 0.0
	await ticks(5)
	check(is_instance_valid(flat) and is_equal_approx(flat.global_position.y,flat_y) and bird.hp == 500,"base shot doesn't seek the gryphon")
	await ticks(42)
	bird.remove_from_group(&"training_boss")
	motor.get_node("Camera2D").set_physics_process(false)
	# Far target enters the tree first but a shared swept segment hits the
	# nearer boundary and consumes only one ordinary round.
	var far := Target.new()
	var near := Target.new()
	far.shape = Rect2(1014,600,53,45)
	near.shape = Rect2(1009,600,53,45)
	for actor in [far,near]:
		scene.add_child(actor)
		actor.add_to_group(&"training_boss")
	var test_round := Shot.new()
	test_round.kind = 1
	scene.add_child(test_round)
	test_round.global_position = Vector2(1000,620)
	await ticks(1)
	check(near.hp == 94 and far.hp == 100,"only nearest of two intersecting targets receives damage")
	print("Elevated shots: PC and real multitouch, both directions, grounded Gryphon hits, unchanged normal lane, one nearest unit.")
	quit(1 if failed else 0)
