extends SceneTree

const STAGE = preload("res://world_one_stage.gd")
const SCENE = preload("res://training.tscn")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for index in range(1, 5):
		var scene := SCENE.instantiate() as Node2D
		STAGE.install(scene, index)
		root.add_child(scene)
		var terrain := scene.get_node_or_null("WorldOneTerrain")
		var hero := scene.get_node("Alise") as CharacterBody2D
		var camera := hero.get_node("Camera2D") as Camera2D
		scene.get_node("Golem").process_mode = Node.PROCESS_MODE_DISABLED
		_check(terrain != null and terrain.get_node_or_null("Panorama") != null, "stage %d art" % index)
		_check(not scene.get_node("Cathedral").visible and not scene.get_node("Floor/Ground").visible, "stage %d duplicate cathedral" % index)
		if terrain == null:
			quit(1)
			return
		var ledge := terrain.get_node("Ledge1") as StaticBody2D
		var collision := ledge.get_node("Collision") as CollisionShape2D
		_check(collision.one_way_collision and (collision.shape as RectangleShape2D).size.x > 90, "stage %d ledge shape" % index)
		_check(camera.enabled and scene.get_node_or_null("Golem") != null, "stage %d lost inherited play scene" % index)
		hero.position = Vector2(STAGE.EXIT_X, 595)
		hero.velocity = Vector2.ZERO
		await _ticks(30)
		_check(hero.is_on_floor(), "stage %d floor at route exit" % index)
		hero.position = Vector2(ledge.position.x, 595)
		hero.velocity = Vector2.ZERO
		await _ticks(20)
		hero.touch_jump = true
		var reached_above := false
		var landed_ledge := false
		for beat in 100:
			await physics_frame
			reached_above = reached_above or hero.position.y < ledge.position.y-8.0
			if beat > 8 and hero.is_on_floor() and hero.position.y < STAGE.FLOOR_Y-40:
				landed_ledge = true
				break
		_check(reached_above and landed_ledge, "stage %d one-way jump through + land" % index)
		await _follow_route(terrain,hero,index)
		await _check_framing(terrain,hero,camera,index)
		print("World 1-%d: 16:9/20:9 framing, all %d ledges, and ground exit checked" % [index,STAGE.LEDGES[index-1].size()])
		scene.queue_free()
		await process_frame
	var original := SCENE.instantiate()
	_check(original.get_node("Cathedral").visible and original.get_node("Floor/Ground").visible, "original Cathedral changed")
	original.free()
	for msg in failures:
		printerr(msg)
	quit(0 if failures.is_empty() else 1)

func _follow_route(terrain: Node, hero, index: int) -> void:
	var route: Array = STAGE.LEDGES[index-1]
	var feet_offset := ((hero.get_node("Collision") as CollisionShape2D).shape as CapsuleShape2D).height*0.5
	_check(route.size() >= 10, "stage %d expanded ledge count" % index)
	for i in range(1,route.size()):
		var prev: Vector4 = route[i-1]
		var target: Vector4 = route[i]
		var ledge := terrain.get_node("Ledge%d" % (i+1))
		_check(ledge.get_node("Collision").one_way_collision, "stage %d ledge %d collision" % [index,i+1])
		# Try each real transition in isolation if a prior failed; a failure still
		# fails the suite. Physics, jump input and collision are the normal motor.
		if absf(hero.position.y+feet_offset-prev.y) > 2.0:
			hero.position = Vector2(prev.x,prev.y-feet_offset-5.0)
			hero.velocity = Vector2.ZERO
			await _ticks(18)
		hero.touch_jump = true
		var landed := false
		for beat in range(90):
			var aim: float = target.x - hero.position.x - hero.velocity.x*0.118
			hero.touch_axis = signf(aim) if absf(aim)>13.0 else 0.0
			await physics_frame
			if beat >= 15 and hero.is_on_floor():
				landed = absf(hero.position.y+feet_offset-target.y)<2.0 and absf(hero.position.x-target.x) < target.z*0.51
				break
		hero.touch_axis = 0.0
		_check(landed,"stage %d one-jump link %d→%d (%s at %s)" % [index,i,i+1,hero.position,target])
		await _ticks(7)

func _check_framing(terrain: Node2D, hero, camera: Camera2D, index: int) -> void:
	hero.set_physics_process(false)
	var panorama := terrain.get_node("Panorama") as Sprite2D
	var saved_size := root.size
	for resolution in [Vector2i(1280,720),Vector2i(1600,720)]:
		root.size = resolution
		await _ticks(5)
		var visited: Array[Rect2] = []
		for focus in [Vector2(-220,610),Vector2(400,365),Vector2(1160,610),Vector2(2030,378),Vector2(2360,610)]:
			hero.position = focus
			hero.reset_physics_interpolation()
			camera.reset_smoothing()
			await _ticks(12)
			await process_frame
			var view := terrain.get_global_transform_with_canvas().affine_inverse() * terrain.get_viewport_rect()
			var texture_size := panorama.texture.get_size()
			var art := Rect2(panorama.position,texture_size*panorama.scale)
			_check(absf(view.size.aspect()-Vector2(resolution).aspect()) < 0.02, "stage %d actual camera aspect %s" % [index,view.size])
			_check(art.grow(1.0).encloses(view), "stage %d backdrop has gutters at %s (%s)" % [index,focus,resolution])
			_check(is_equal_approx(panorama.scale.x,panorama.scale.y) and panorama.scale.x < 1.5, "stage %d original proportions, lower scale" % index)
			var uv := Rect2((view.position-art.position)/art.size,view.size/art.size)
			visited.append(uv)
		_check(visited.front().position.x < 0.06 and visited.back().end.x > 0.94, "stage %d explores panorama ends at %s" % [index,resolution])
		_check(visited[2].position.x < 0.59 and visited[2].end.x > 0.48, "stage %d middle landmarks visible" % index)
	root.size = saved_size
	hero.set_physics_process(true)

func _ticks(count: int) -> void:
	for n in count:
		await physics_frame

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
