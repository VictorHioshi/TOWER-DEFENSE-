extends SceneTree

const Hand := preload("res://alise_hand_weapon.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, note: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", note)

func ticks(amount: int) -> void:
	for i in amount:
		await physics_frame

func run() -> void:
	var stage := preload("res://training.tscn").instantiate()
	root.add_child(stage)
	var motor = stage.get_node("Alise")
	var hd = motor.get_node("HDVisual")
	var rig = motor.get_node("Rig")
	var golem = stage.get_node("Golem")
	golem.set_physics_process(false)
	golem.position.x = 3100.0
	await ticks(45)
	for direction: float in [1.0, -1.0]:
		motor.touch_axis = direction
		await ticks(18)
		expect(rig.sprite_state == "carrera", "Held weapon did not preserve running")
		var old_cell: int = rig.sprite_frame
		var run_grip: Vector4 = rig.hand_weapon_pair(rig.sprite_state, old_cell, Vector2.ZERO)
		expect(run_grip.x >= 118.0 and run_grip.y < 90.0, "Carried grip isn't in front hand")
		for selected: int in [0,1,2]:
			motor.weapon = selected
			await ticks(2)
			expect(rig._hand_weapon_index() == selected and not hd.held_weapon.visible, "Running weapon selected on wrong presenter")
		motor.touch_axis = 0.0
		await ticks(28)
		for selected: int in [0,1,2]:
			motor.weapon = selected
			await ticks(2)
			expect(hd.held_weapon.visible == (selected != 0), "Idle did not replace original pistol as appropriate")
			if selected > 0:
				var held: Sprite2D = hd.held_weapon
				expect(held.texture == Hand.TEXTURES[selected] and signf(held.transform.x.x) == direction, "HD held silhouette has wrong texture or facing")
		motor.weapon = 1
		var shots: int = motor.shot_count
		motor.touch_attack = true
		await ticks(2)
		var held: Sprite2D = hd.held_weapon
		var end: Vector2 = held.to_global(Vector2(Hand.MUZZLES[1] * 2.0, 0.0))
		expect(motor.shot_count == shots + 1 and end.distance_to(hd.muzzle.global_position) < 0.01, "Rifle flash not attached to emitted shot")
		await ticks(35)
	print("Held weapon: matched selected texture, unchanged gait, both directions, and shot flash aligned.")
	quit(1 if failures > 0 else 0)
