extends SceneTree

const Hand := preload("res://alise_hand_weapon.gd")
const Shot := preload("res://training_shot.gd")
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, reason: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",reason)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func draw_height(rig: Node2D, clip: String, cell: int, dest: Rect2) -> float:
	var sheet: Image = rig.body_atlas_for(clip).get_image()
	var area := Rect2i(rig.atlas_cel_rect(rig.body_atlas_for(clip),cell))
	return float(sheet.get_region(area).get_used_rect().size.y) / float(area.size.y) * dest.size.y

func verify() -> void:
	var scene := preload("res://training.tscn").instantiate()
	root.add_child(scene)
	var motor = scene.get_node("Alise")
	var rig = motor.get_node("Rig")
	var hd = motor.get_node("HDVisual")
	var boss = scene.get_node("Golem")
	boss.set_physics_process(false)
	boss.position.x = 3100.0
	await ticks(32)
	var stand := motor_height(motor)
	for side: float in [-1.0,1.0]:
		motor.touch_axis = side
		await ticks(18)
		expect(is_equal_approx(absf(motor.velocity.x),312.0) and is_equal_approx(motor.SPRINT_SPEED,312.0),"full directional run reduced to 312")
		motor.touch_axis = 0.0
		await ticks(12)
		motor.touch_crouch = true
		await ticks(18)
		var dest: Rect2 = rig.crouch_visual_destination()
		expect(motor.is_crouching and rig.visible and not hd.body.visible and rig.sprite_state == "crouch","one low visual family while grounded")
		expect(is_equal_approx(dest.position.y+dest.size.y*160.0/168.0,50.0),"crouch and rifle plant on world boot anchor")
		var rest := draw_height(rig,"crouch",1,dest)
		var attack := draw_height(rig,"crouch_attack",0,dest)
		expect(attack<stand and absf(rest-attack)<5.0,"firing does not jump into a different vertical scale")
		for weapon: int in [0,1,2]:
			motor.weapon = weapon
			await ticks(5)
			var low: Vector4 = rig.hand_weapon_pair("crouch",rig.sprite_frame,Vector2.ZERO)
			expect(low != Vector4.ZERO and rig._hand_weapon_index() == weapon,"each selected weapon remains attached at rest")
			var expected: Vector2 = rig.crouch_hand_muzzle(side,weapon,(motor.attack_combo+1)%2)
			motor.touch_attack = true
			await ticks(1)
			var round := find_round(scene)
			expect(rig.visible and not hd.body.visible and rig.sprite_state == "crouch_attack" and rig._hand_weapon_index()==weapon,"same planted presenter and selected weapon during fire")
			if is_instance_valid(round):
				expect(round.direction == side and round.kind == weapon and round.shot_pitch == 0.0,"crouch preserves original flat selected shot")
				var anchor: Vector2 = round.global_position + round.visual_launch_offset
				expect(anchor.distance_to(expected) < 2.0,"tracer begins on the selected crouch muzzle")
			else:
				expect(false,"crouch fires one actual projectile")
			await ticks(47)
		motor.touch_crouch = false
		await ticks(7)
		expect(not motor.is_crouching and hd.body.visible and absf(motor_height(motor)-stand)<1.0,"standing restores its original size")
	print("Crouch consistency: stable soles and size, three weapons, mirrored launch and slower ground run.")
	quit(1 if failed else 0)

func find_round(scene: Node) -> Node:
	for c in scene.get_children():
		if c.get_script() == Shot and not c.is_queued_for_deletion():
			return c
	return null

func motor_height(motor: Node2D) -> float:
	return (motor.get_node("Collision").shape as CapsuleShape2D).height
