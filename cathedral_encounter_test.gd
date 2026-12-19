extends SceneTree

var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, label: String) -> void:
	if not valid:
		printerr("FAIL: ", label)
		failed = true

func run() -> void:
	var arena: Node2D = load("res://training.tscn").instantiate()
	root.add_child(arena)
	var player = arena.get_node("Alise")
	var boss = arena.get_node("Golem")
	# Keep the simulation driven below independent of real frame timing.
	player.set_physics_process(false)
	boss.set_physics_process(false)
	player.global_position = Vector2(820, 560)
	boss.global_position = Vector2(900, 610)
	var floor_shape: RectangleShape2D = arena.get_node("Floor/Collision").shape
	check(arena.get_node("Floor").position.y - floor_shape.size.y * 0.5 == 610.0, "unchanged floor surface")
	check(arena.get_node("DreariaSky").scroll_scale.x < arena.get_node("Cathedral").scroll_scale.x, "independent depth layers")
	check(arena.get_node("Floor/Ground").texture.get_width() == 2400, "floor texture spans collision")
	var pristine_health: int = player.health
	boss._physics_process(0.01)
	check(boss.mode == 1 and not boss.boss_label.text.is_empty(), "telegraph before damage")
	boss._physics_process(0.79)
	check(player.health == pristine_health, "no early damage")
	boss._physics_process(0.02)
	check(boss.mode == 2 and player.health == pristine_health - 20, "original attack damage and timing")
	check(boss.boss_label.text.is_empty(), "telegraph clears on strike")
	boss._physics_process(0.70)
	check(boss.mode == 0, "original recovery time")
	check(boss.hit_segment(Vector2(800, 520), Vector2(1010, 520), 31), "projectile segment collision")
	boss._physics_process(0.01)
	check(boss.health_bar.value == 569, "health bar reflects confirmed hit")
	check(boss.hit_segment(Vector2(800, 520), Vector2(1010, 520), 600), "lethal hit")
	check(not boss.hit_segment(Vector2(800, 520), Vector2(1010, 520), 600), "no second hit on defeated boss")
	boss._physics_process(3.01)
	check(boss.health_bar.value == 600 and boss.mode == 0, "encounter resets")
	if not failed:
		print("PASS: Cathedral floor, parallax, wind-up, strike, recovery, hit HUD and reset")
	quit(1 if failed else 0)
