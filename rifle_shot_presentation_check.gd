extends SceneTree
const LOOK := preload("res://rifle_shot_presentation.gd")
const PROJECTILE := preload("res://training_shot.gd")
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, note: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",note)

func ticks(count: int) -> void:
	for _i in range(count):
		await physics_frame

func active_shots(stage: Node) -> Array:
	var found: Array = []
	for node in stage.get_children():
		if node.get_script() == PROJECTILE and not node.is_queued_for_deletion():
			found.append(node)
	return found

func verify() -> void:
	expect(LOOK.envelope(0.0).is_equal_approx(Vector2(1.0,0.0)), "compact flash starts on input")
	expect(LOOK.envelope(0.048).x == 0.0 and LOOK.envelope(0.048).y > 0.85, "smoke outlasts flash without a light beam")
	expect(LOOK.envelope(0.12) == Vector2.ZERO and LOOK.envelope(INF) == Vector2.ZERO, "presentation clears before next normal rifle round")
	var scene := preload("res://training.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Alise")
	var kit = player.get_node("CrimsonSkills")
	var boss = scene.get_node("Golem")
	boss.set_physics_process(false)
	boss.position.x = 3200.0
	await ticks(45)
	player.weapon = 1
	player.touch_attack = true
	await ticks(1)
	var normal := active_shots(scene)
	expect(normal.size() == 1 and player.shot_count == 1, "one accepted shot and one projectile")
	if normal.size() == 1:
		var round = normal[0]
		expect(round._base_rifle_look and round.kind == 1 and not round.infernal_round, "ordinary rifle receives compact appearance only")
		var previous_x: float = round.position.x
		kit.burst_left = 0.46
		await ticks(2)
		expect(is_equal_approx(round.position.x-previous_x,50.0) and round._base_rifle_look, "same collision travel and visual latched across a later Burst")
	await ticks(53)
	player.touch_attack = true
	await ticks(1)
	var standing: bool = player.get_node("HDVisual").stationary_canvas.visible
	expect(standing, "ordinary rifle still uses the planted standing presentation")
	await ticks(12)
	player.touch_axis = 1.0
	await ticks(17)
	player.touch_attack = true
	await ticks(1)
	expect(player.get_node("Rig").sprite_state == "carrera_ataque", "running fire retains gait")
	print("Rifle presentation: short warm flash, fading smoke, one projectile, unchanged collision travel and sustained/moving presentation.")
	quit(1 if failed else 0)
