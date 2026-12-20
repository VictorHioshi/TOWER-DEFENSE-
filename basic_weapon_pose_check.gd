extends SceneTree

const SHOT := preload("res://training_shot.gd")
var player
var visual
var rig
var boss
var stage
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, note: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", note)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func _first_projectile() -> Node2D:
	for node in stage.get_children():
		if node.get_script() == SHOT and not node.is_queued_for_deletion():
			return node
	return null

func verify() -> void:
	root.get_node("Progression").set("_crit_roll_for_test", 0.99)
	stage = load("res://training.tscn").instantiate()
	root.add_child(stage)
	player = stage.get_node("Alise")
	visual = player.get_node("HDVisual")
	rig = player.get_node("Rig")
	boss = stage.get_node("Golem")
	boss.set_physics_process(false)
	boss.position.x = 3100.0
	await ticks(40)
	player.weapon = 0
	player.touch_attack = true
	await ticks(1)
	var first: StringName = visual.body.animation
	await ticks(40)
	player.touch_attack = true
	await ticks(1)
	expect(first != visual.body.animation and visual.shot_weapon == 0, "Two pistol shoots did not alternate the authored aim drawings.")
	await ticks(40)

	player.weapon = 1
	var rifle_poses := {}
	var riffles_before: int = player.shot_count
	for i in range(26):
		player.touch_attack = true
		await physics_frame
		rifle_poses[visual.body.animation] = true
		expect(visual.body.frame == visual.UPRIGHT_AIM[1], "Rifle interrupted its braced frame during repeated fire.")
	expect(rifle_poses.size() == 1 and player.shot_count-riffles_before == 4, "Rifle aim flips or interval changed.")
	await ticks(44)

	player.weapon = 2
	player.touch_attack = true
	await ticks(1)
	expect(visual.body.frame == 3 and visual.shot_weapon == 2, "Magnum did not begin at its intended muzzle cel.")
	await ticks(3)
	var lifted: Transform2D = visual._hd_weapon_pose(visual.body.animation,visual.body.frame)
	expect(visual.body.frame == 3 and visual.body.animation == &"ataque_pistola",
		"Magnum recoil must retain the planted aim drawing.")
	await ticks(10)
	var settled: Transform2D = visual._hd_weapon_pose(visual.body.animation,visual.body.frame)
	expect(visual.body.frame == 3 and absf(lifted.x.angle_to(settled.x)) > 0.035,
		"Magnum must still show a visible wrist lift then settle, without switching the foot plant.")
	await ticks(32)

	for direction: float in [-1.0,1.0]:
		boss.position.x = 3100.0
		player.position.x = 640.0
		player.velocity.x = 0
		player.touch_axis = direction
		player.weapon = 1
		await ticks(12)
		boss.hp = 600
		boss.position.x = player.position.x + direction*201.0
		var previous_shots: int = player.shot_count
		player.touch_attack = true
		await ticks(1)
		var bullet := _first_projectile()
		expect(is_instance_valid(bullet) and rig.sprite_state == "carrera_ataque" and not visual.body.visible
			and player.shot_count == previous_shots+1, "Moving shot replaced leg animation or failed acceptance.")
		if is_instance_valid(bullet):
			var offset: Vector2 = bullet.visual_launch_offset
			expect(offset.length() > 0.25 and offset.length() < 28.0 and bullet.direction == direction, "Moving launch visual did not use a bounded rig muzzle.")
		player.touch_axis = 0.0
		await ticks(45)
		expect(boss.hp == 594, "Mirrored moving rifle did not preserve 6 damage.")
	print("Basic weapon poses: alternating pistols, stable rifle, Magnum wrist kick, moving body and actual hits mirrored.")
	quit(1 if failed else 0)
