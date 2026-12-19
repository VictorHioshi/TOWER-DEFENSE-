extends SceneTree
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, detail: String) -> void:
	if not valid:
		printerr("FAIL: ", detail)
		failures += 1

func run() -> void:
	root.size = Vector2i(1600, 720)
	var stage: Node2D = load("res://training.tscn").instantiate()
	root.add_child(stage)
	await process_frame
	await process_frame
	check(root.get_visible_rect().size.x > 1280.0, "headless run uses an expanded 20:9 logical viewport")
	var floor := stage.get_node("Floor") as StaticBody2D
	var physical := floor.get_node("Collision") as CollisionShape2D
	var body := physical.shape as RectangleShape2D
	var decorations := floor.get_node_or_null("PavingRelief") as Node2D
	var architecture := stage.get_node_or_null("Cathedral/ArchitectureRelief") as Node2D
	check(body.size == Vector2(2400, 80) and physical.global_position.y - body.size.y * 0.5 == 610.0,
		"arena collisions stay exactly at their original geometry")
	check(is_instance_valid(decorations) and is_instance_valid(architecture), "actual wide scene loads both relief layers")
	if is_instance_valid(decorations):
		var next_x := -560.0
		var shared_texture: Texture2D = null
		check(decorations.get_child_count() == 4, "four lightweight shared stone tiles cover the floor")
		for child in decorations.get_children():
			var tile := child as Sprite2D
			check(tile.scale == Vector2(0.5, 0.5) and tile.texture.get_size() == Vector2(1200, 350),
				"paving uses 2× native textures at its original world scale")
			check(tile.global_position == Vector2(next_x, 610), "paving has no visible gaps and follows ground surface")
			check(shared_texture == null or shared_texture == tile.texture, "stone tiles reuse a single texture")
			shared_texture = tile.texture
			next_x += tile.texture.get_width() * tile.scale.x
		check(is_equal_approx(next_x, 1840.0), "paving covers full wide arena")
	if is_instance_valid(architecture):
		var west := architecture.get_node("WestArches") as Sprite2D
		check(west.region_enabled and west.region_rect.size.x == 2744.0, "widescreen left edge has a seamless architecture extension")
		check(architecture.get_child_count() == 5, "four masonry relief tiles and a shared west wall")
		for child in architecture.get_children():
			if child == west:
				continue
			var tile := child as Sprite2D
			check(tile.texture.get_size() == Vector2(2058, 1930) and tile.scale == Vector2(0.5, 0.5),
				"cathedral relief retains true doubled source resolution")
	if failures == 0:
		print("PASS: UHD cathedral and floor relief, shared textures, expanded western background, unchanged collisions")
	quit(1 if failures > 0 else 0)
