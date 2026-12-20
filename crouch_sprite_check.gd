extends SceneTree

func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	var scene: Node = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Alise")
	var rig = player.get_node("Rig")
	var hd = player.get_node("HDVisual")
	for i in range(40):
		await physics_frame
	player.touch_crouch = true
	var crouch_cels := {}
	for i in range(32):
		await physics_frame
		if hd.pose == hd.Pose.CROUCH and not hd.body.visible and rig.visible and rig.sprite_state == "crouch":
			crouch_cels[rig.sprite_frame] = true
	player.weapon = 2
	player.touch_attack = true
	var attack_cels := {}
	for i in range(22):
		await physics_frame
		if rig.sprite_state == "crouch_attack" and rig.visible and not hd.body.visible:
			attack_cels[rig.sprite_frame] = true
	var stayed_low: bool = player.is_crouching
	player.touch_crouch = false
	for i in range(35):
		await physics_frame
	var up_again: bool = not player.is_crouching and rig.sprite_state == "idle"
	var passed: bool = (crouch_cels.size() == 3 and crouch_cels.has(0) and crouch_cels.has(1) and crouch_cels.has(2) and attack_cels.size() == 2 and attack_cels.has(0) and attack_cels.has(2) and stayed_low and up_again)
	print("Crouch visual: entry+breathing %s, fire+controlled recovery %s, grounded while firing %s, returned to idle %s" % [crouch_cels.keys(), attack_cels.keys(), stayed_low, up_again])
	quit(0 if passed else 1)
