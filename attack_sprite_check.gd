extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: Node = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Alise")
	var rig = player.get_node("Rig")
	for _i in range(36):
		await physics_frame
	player.weapon = 2
	var firing := {}
	var first_frame := -1
	var first_shot: int = player.shot_count
	player.touch_attack = true
	for _i in range(42):
		await physics_frame
		if rig.sprite_state != "ataque":
			continue
		var frame: int = rig.sprite_frame
		if first_frame == -1:
			first_frame = frame
		firing[frame] = true
	var good: bool = first_frame == 4 and firing.size() == 12 and player.shot_count == first_shot + 1 and rig.ANIME.ataque.get_size() == Vector2(4224, 336)
	print("Attack: first cel %d, unique cels %d, shots %d" % [first_frame, firing.size(), player.shot_count - first_shot])
	quit(0 if good else 1)
