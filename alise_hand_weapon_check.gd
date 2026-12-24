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
	expect(Hand.HD_RIFLE_AIM.x <= Hand.HD_B[5].x - 18.0, "Stationary receiver must be pulled inward")
	expect(Hand.RIFLE_FOREGRIP.x - Hand.RIFLE_REARGRIP.x > 15.0 and
		Hand.RIFLE_FOREGRIP.y < Hand.RIFLE_REARGRIP.y and Hand.RIFLE_FOREGRIP.x < Hand.MUZZLES[1],
		"The raised rifle draws separated rear and front hands, both behind the muzzle.")
	expect(Hand.is_masked(Vector2(140,29),Hand.HD_RIFLE_MASK), "Old stationary pistol must not be drawn")
	expect(not Hand.is_masked(Vector2(108,24),Hand.HD_RIFLE_MASK), "Stationary face remains authored")
	expect(Hand.is_masked(Vector2(137,69),Hand.RUN_RIFLE_MASK), "Old running pistol must not be drawn")
	expect(not Hand.is_masked(Vector2(112,57),Hand.RUN_RIFLE_MASK), "Running face remains authored")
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
			expect(hd.rifle_idle_support.visible == (selected == 1), "Idle support is unique to the rifle")
			if selected == 1:
				expect(hd.body.animation == &"ataque_pistola_b" and hd.body.frame == 1, "Rifle should use a low-ready cel")
				var low: PackedVector2Array = hd.hd_rifle_support_points(false)
				var receiver: Vector2 = hd.held_weapon.to_global(Hand.on_sprite(hd.held_weapon,1,Hand.RIFLE_FOREGRIP))
				expect(hd.to_global(low[2]).distance_to(receiver) < 0.01, "Idle hand missed mirrored rifle receiver")
				expect((low[2].x - low[0].x) * direction > 5.0 and low[1].y > low[0].y, "Idle lacks a bent support arm")
			if selected > 0:
				var held: Sprite2D = hd.held_weapon
				expect(held.texture == Hand.TEXTURES[selected] and signf(held.transform.x.x) == direction, "HD held silhouette has wrong texture or facing")
		motor.weapon = 1
		var shots: int = motor.shot_count
		motor.touch_attack = true
		await ticks(2)
		var held: Sprite2D = hd.held_weapon
		var end: Vector2 = held.to_global(Hand.on_sprite(held,1,Vector2(Hand.MUZZLES[1],0.0)))
		expect(motor.shot_count == shots + 1 and end.distance_to(hd.muzzle.global_position) < 0.01, "Rifle flash not attached to emitted shot")
		var high: PackedVector2Array = hd.hd_rifle_support_points(true)
		expect(hd.to_global(high[2]).distance_to(held.to_global(Hand.on_sprite(held,1,Hand.RIFLE_FOREGRIP))) < 0.01, "Aimed support hand separated")
		expect((high[2].x - high[0].x) * direction > 10.0 and high[1].y > high[0].y, "Aim support did not brace in facing direction")
		expect(not hd.rifle_idle_support.visible and hd.stationary_canvas.visible, "Idle and aimed arms rendered at the same time")
		await ticks(35)
	print("Held weapon: mirrored rifle low-ready and aim with attached second hand; original gait and flash alignment.")
	quit(1 if failures > 0 else 0)
