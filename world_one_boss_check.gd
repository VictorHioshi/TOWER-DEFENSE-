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
	expect(boss.is_in_group(&"training_boss") and boss.variant_name()=="LANCERO DE MARFIL" and boss.hp==350 and boss.encounter_role()==&"esbirro" and boss.health_bar.max_value==350.0 and not boss.health_bar.visible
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
	expect(boss.hp==350 and boss.max_health()==350 and boss.health_bar.max_value==350.0 and boss.variant_name()=="GRIFO DE ZAFIRO" and boss.mode==boss.PURSUE
		and boss.picture.texture.resource_path.ends_with("gryphon_11.jpg"), "Gryphon transition was incomplete.")
	p.health = 100
	p.hurt_left = 0.0
	await ticks(31)
	expect(boss.flight_height > 75.0 and boss.forecast_progress()<0.0,"Gryphon lacks a rising flight phase.")
	await ticks(56)
	expect(boss.mode == boss.CHARGE_READY and boss.forecast_progress() >= 0.0 and p.health==100, "Dive did not telegraph first.")
	expect(boss.aim_point().y < boss.global_position.y-110.0 and boss.picture.position.y<-130.0,"Gryphon wings and target still hover near the floor.")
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
	# Guard plates reduce frontal hits, but flanks and the recovery stay vulnerable.
	boss.position = p.position+Vector2(74,0)
	boss.configure_world_variant(2,500)
	boss.facing = -1.0
	expect(boss.hp==500 and boss.max_health()==500 and boss.armor_protecting()
		and boss.variant_name()=="GUARDIA ACORAZADO","Fifth fighter did not equip distinct 500 HP armor.")
	expect(boss.accept_damage(40) and boss.hp==478 and boss.guard_glint>0.0,"Frontal plate did not reduce a real hit.")
	boss.facing = 1.0
	expect(boss.accept_damage(40) and boss.hp==438,"Armor negated a rear hit.")
	boss.facing = -1.0
	boss.mode = boss.SLAM_RECOVER
	expect(boss.accept_damage(40) and boss.hp==398 and not boss.armor_protecting(),
		"Armor failed to open during recovery.")
	boss.mode = boss.PURSUE
	var shell: Vector2 = boss.global_position
	expect(boss.hit_segment(shell+Vector2(120,-36),shell+Vector2(-120,-36),40) and boss.hp==358,
		"Projectile origin behind the shell lost its full damage.")
	expect(boss.hit_segment(shell+Vector2(-120,-36),shell+Vector2(120,-36),40) and boss.hp==336,
		"Projectile origin on the guarded side failed to reduce damage.")
	p.position.y = 610.0
	p.velocity = Vector2.ZERO
	p.health = 100
	p.hurt_left = 0.0
	boss.position = p.position+Vector2(54,0)
	boss.configure_world_variant(1,500)
	boss.mode = boss.CHARGE_RECOVER
	boss.clock = 0.0
	expect(boss.empowered_dive() and boss.forecast_progress()>=0.0,"Veteran Gryphon did not telegraph its follow-up.")
	await ticks(14)
	expect(not boss.gust_resolved and p.health==100,"Veteran Gryphon gust hit before its warning.")
	await ticks(18)
	expect(boss.gust_resolved and p.health==93,"Veteran Gryphon gust failed to hit once within the ring.")
	await ticks(20)
	expect(p.health==93,"Veteran Gryphon gust repeatedly damaged on the same landing.")
	root.remove_child(stage)
	stage.queue_free()
	await verify_ledge_pursuit()
	print("World 1-1: light/heavy esbirros; reduced bodies and mirrored hits; directional lance; locked, jumpable Gryphon dive; campaign-owned defeat.")
	quit(1 if fails else 0)


func verify_ledge_pursuit() -> void:
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	for index in range(1,5):
		if index != 1:
			world.play_map(index)
		var hero = world.alise
		hero.set_physics_process(false)
		hero.position = Vector2(1220,610)
		await ticks(5)
		var foe: Node2D = null
		for entry in world.live_foes:
			var actor: Node2D = entry.node
			actor.set_physics_process(false)
			if actor.world_variant != actor.GRYPHON:
				foe = actor
				break
		expect(is_instance_valid(foe),"Stage %d did not spawn a grounded foe." % index)
		if not is_instance_valid(foe): continue
		for entry in world.live_foes:
			if entry.node != foe: entry.node.set_physics_process(false)
		var terrain := world.arena.get_node("WorldOneTerrain") as Node2D
		var ledge: Vector4 = terrain.route[2]
		var edge := ledge.x-ledge.z*0.5
		foe.configure_world_variant(foe.world_variant)
		foe.position = Vector2(edge-12.0,610)
		foe.set_roam_window(foe.position.x-32.0,edge)
		hero.position = Vector2(ledge.x+156.0,610)
		foe.set_physics_process(true)
		await ticks(50)
		expect(foe.position.x>edge+36.0 and is_equal_approx(foe.position.y,610),
			"Stage %d ground foe did not pass former limit under its real one-way ledge." % index)
		foe.position.x = ledge.x-24.0
		hero.position = Vector2(ledge.x,ledge.y-50)
		foe.mode = foe.PURSUE
		await ticks(65)
		expect(foe.mode==foe.PURSUE and not foe.moving,
			"Stage %d starts an unreachable attack or walks in place below the ledge." % index)
		hero.position.y = 560.0
		await ticks(5)
		expect(foe.mode==foe.SLAM_READY,"Stage %d ground foe did not re-engage on landing." % index)
		foe.mode = foe.PURSUE
		foe.position.x = foe.ground_max
		hero.position.x = foe.ground_max+170.0
		await ticks(3)
		expect(foe.position.x==foe.ground_max and not foe.moving and foe.approach_speed==0.0,
			"Stage %d ground foe walks against the true world boundary." % index)
	world.queue_free()
	print("World 1-1–1-4: real one-way ledges, grounded pursuit beyond the old leash, reachable lance windup and stable boundary idle.")
