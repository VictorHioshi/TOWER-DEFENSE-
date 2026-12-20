extends SceneTree
var errors := 0
var theatre: Node
var alise: CharacterBody2D
var view: Node
var kit: Node
var enemy: Node

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ",label)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func seen(clip: StringName, n: int) -> Dictionary:
	var result := {}
	for i in n:
		await physics_frame
		if view.body.animation == clip and view.body.visible:
			result[view.body.frame] = true
	return result

func verify() -> void:
	root.get_node("Progression").set("_crit_roll_for_test",0.99)
	theatre = load("res://training.tscn").instantiate()
	root.add_child(theatre)
	alise = theatre.get_node("Alise")
	view = alise.get_node("HDVisual")
	kit = alise.get_node("CrimsonSkills")
	enemy = theatre.get_node("Golem")
	enemy.set_physics_process(false)
	enemy.position.x = 1500
	await frames(46)
	var stand: Vector2 = alise.global_position
	alise.facing = -1.0
	var hp: int = alise.health
	alise.receive_hit(8,stand+Vector2.RIGHT*50)
	check(view.body.animation == &"golpe_recibido" and view.body.frame == 0 and view.body.flip_h,"hurt starts on supplied impact and mirrors")
	var hurt: Dictionary = await seen(&"golpe_recibido",27)
	for cell in 4:
		check(hurt.has(cell),"hurt phase %s plays" % cell)
	check(alise.health == hp-8 and alise.global_position.distance_to(stand) <= 1.0,"one damage event, no new displacement")
	await frames(35)
	for entry: Array in [[&"ejecucion",0,1,38],[&"recarga",2,3,30],[&"reticula",4,5,54],[&"burst",6,7,34]]:
		if entry[0] == &"burst":
			kit.meter = 100.0
		check(kit.try_cast(entry[0]),"accepted actual cast "+String(entry[0]))
		var poses: Dictionary = await seen(&"habilidades_referencia",entry[3])
		check(poses.has(entry[1]) and poses.has(entry[2]),"visible two-stage cast "+String(entry[0]))
	check(alise.is_on_floor() and kit.burst_left > 0.0 and alise.global_position.distance_to(stand) <= 1.0,"Burst transformation preserves collision")
	alise.touch_jump = true
	await frames(6)
	check(not alise.is_on_floor() and alise.velocity.y < 0.0,"jump still takes priority during Burst")
	if errors == 0:
		print("Reference poses: four hit frames, four two-stage skills, no combat or movement changes.")
	quit(int(errors > 0))
