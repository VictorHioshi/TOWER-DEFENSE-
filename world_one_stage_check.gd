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
		print("World 1-%d art, exit floor and one-way traversal checked" % index)
		scene.queue_free()
		await process_frame
	var original := SCENE.instantiate()
	_check(original.get_node("Cathedral").visible and original.get_node("Floor/Ground").visible, "original Cathedral changed")
	original.free()
	for msg in failures:
		printerr(msg)
	quit(0 if failures.is_empty() else 1)

func _ticks(count: int) -> void:
	for n in count:
		await physics_frame

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
