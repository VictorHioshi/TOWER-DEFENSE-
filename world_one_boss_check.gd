extends SceneTree
const ENCOUNTER := preload("res://world_one_boss.gd")
var fails := 0

func _initialize() -> void:
	verify.call_deferred()

func expect(condition: bool, what: String) -> void:
	if not condition:
		fails += 1
		printerr("FAIL: ",what)

func ticks(n: int) -> void:
	for _i in n: await physics_frame

func verify() -> void:
	var stage: Node2D = load("res://training.tscn").instantiate()
	var boss = stage.get_node("Golem")
	boss.set_script(ENCOUNTER)
	boss.configure_world_variant(0)
	root.add_child(stage)
	var p = stage.get_node("Alise")
	await ticks(24)
	boss.position.x = p.position.x + 80.0
	boss.clock = 0.0
	boss.mode = boss.PURSUE
	var hero_hp: int = p.health
	await ticks(4)
	expect(boss.is_in_group(&"training_boss") and boss.variant_name()=="LANCERO DE MARFIL" and boss.hp==72 and boss.encounter_role()==&"esbirro" and boss.health_bar.max_value==72.0 and not boss.health_bar.visible
		and boss.picture.texture.resource_path.ends_with("knight_11.jpg"),"Knight not installed as the actual combat boss.")
	expect(boss.mode == boss.SLAM_READY and boss.forecast_progress() >= 0.0 and p.health==hero_hp,
		"Pressure before the Knight's telegraph.")
	await ticks(57)
	expect(p.health == hero_hp-8 and boss.mode == boss.SLAM_RECOVER,"Knight did not land the grounded hit after the forecast.")
	var center: Vector2 = boss.global_position
	expect(absf(boss.picture.scale.y)*1024.0 < 159.0 and
		not boss.hit_segment(center+Vector2(46,-95),center+Vector2(46,-10),20),
		"Lancero still has an oversized boss body.")
	expect(boss.hit_segment(center+Vector2(-100,-29),center+Vector2(100,-29),20)
		and boss.hit_segment(center+Vector2(100,-29),center+Vector2(-100,-29),20),
		"Lancero should accept shots from both sides.")
	expect(boss.accept_damage(600) and boss.hp==0,"Knight could not be defeated.")
	await ticks(205)
	expect(boss.hp==0,"A campaign boss respawned itself after defeat.")
	boss.position = p.position + Vector2(340.0,0.0)
	boss.configure_world_variant(1)
	expect(boss.hp==86 and boss.max_health()==86 and boss.health_bar.max_value==86.0 and boss.variant_name()=="GRIFO DE ZAFIRO" and boss.mode==boss.PURSUE
		and boss.picture.texture.resource_path.ends_with("gryphon_11.jpg"), "Gryphon transition was incomplete.")
	p.health = 100
	p.hurt_left = 0.0
	await ticks(31)
	expect(boss.flight_height > 18.0 and boss.forecast_progress()<0.0,"Gryphon lacks a rising flight phase.")
	await ticks(56)
	expect(boss.mode == boss.CHARGE_READY and boss.forecast_progress() >= 0.0 and p.health==100, "Dive did not telegraph first.")
	var finish: float = boss.charge_finish
	await ticks(21)
	expect(is_equal_approx(boss.charge_finish,finish),"Gryphon dive followed the target after locking.")
	await ticks(63)
	expect(boss.mode==boss.CHARGE_RECOVER and p.health==91 and boss.flight_height < 11.0,"Gryphon pass/recovery was not distinct.")
	expect(boss.hit_segment(boss.global_position+Vector2(-90,-29),boss.global_position+Vector2(90,-29),10),
		"Grounded Gryphon could not be hit during the opening.")
	# Reset into a second live pass; Alise's ordinary jump clears the swept lane.
	boss.position = p.position+Vector2(245.0,0.0)
	boss.configure_world_variant(1)
	boss.charge_cooldown = 0.05
	p.health = 100
	p.hurt_left = 0.0
	await ticks(38)
	expect(boss.mode == boss.CHARGE_READY,"Second dive did not warn.")
	p.touch_jump = true
	await ticks(31)
	expect(p.health==100 and not boss.charge_contact,"Jump failed to clear the Gryphon's low sweep.")
	print("World 1-1: 72/86 HP esbirros; reduced bodies and mirrored hits; directional lance; locked, jumpable Gryphon dive; campaign-owned defeat.")
	quit(1 if fails else 0)
