extends SceneTree
## The new creature is tested through the real campaign actor and damage resolver.
var failures := 0
var count := 0
func _initialize() -> void: verify.call_deferred()
func check(ok: bool,note: String) -> void:
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",note)
func ticks(n: int) -> void:
	for _i in n: await physics_frame

func verify() -> void:
	var world = load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(42)
	var hero = world.alise
	hero.set_physics_process(false)
	check(world.current_map==1 and world.live_foes.size()==5 and world.roaming_patrol.size()==20 and world.live_foes.all(func(row):return row.node.world_variant in [0,1,2]),"first-wave original composition preserved")
	for row in world.live_foes:
		row.node.accept_damage(10000)
	await ticks(75)
	world.set_physics_process(false)
	var centinela: Node2D = null
	var kinds := {}
	var added := 0
	for row in world.live_foes:
		var actor = row.node
		kinds[actor.world_variant] = true
		actor.set_physics_process(false)
		if actor.world_variant==actor.CENTINELA:
			centinela = actor
			added += 1
		else:
			actor.hp = 0
	check(world.current_map==1 and added==1 and world.wave_number==2 and world.live_foes.size()==6 and world.roaming_patrol.size()==20,"one Centinela within existing second-wave six/20 slots")
	check(kinds.has(0) and kinds.has(1) and kinds.has(2),"existing lancer, gryphon, armored remain")
	if not is_instance_valid(centinela):
		quit(1)
		return
	var f = centinela
	check(f.variant_name()=="CENTINELA DEL ALBA" and f.hp==350 and f.encounter_role()==&"esbirro" and not f.is_boss,"regular named foe, 350 HP")
	check(f.centinela_picture is Sprite2D and f.centinela_picture.visible and not f.picture.visible and f.centinela_picture.texture==f.CENTINELA_IDLE,"new PNG pose actually rendered")
	check(f.CENTINELA_IDLE.get_size()==Vector2(960,768) and f.CENTINELA_ATTACK.get_size()==Vector2(960,768) and f.centinela_picture.offset==-f.CENTINELA_ANCHOR,"same canvas and feet anchor")
	f.position = Vector2(900,610)
	hero.position = Vector2(820,560)
	hero.health = 100
	hero.hurt_left = 0.0
	f.arrival_left = 0.0
	f.facing = -1.0
	f.mode = f.PURSUE
	f.clock = 0.0
	f.approach_speed = 0.0
	f._power_cooldown = 0.0
	f.hud.show()
	f.boss_label.show()
	f._update_visual(0.0)
	check(f.centinela_picture.scale==Vector2(f.CENTINELA_SCALE,f.CENTINELA_SCALE),"both original textures face left with positive scale")
	var center: Vector2 = f.global_position
	check(f.hit_segment(center+Vector2(-95,-45),center+Vector2(95,-45),40) and f.hp==328 and f.guard_glint>0.0,"front shield reduces 40 to 22")
	check(f.hit_segment(center+Vector2(95,-45),center+Vector2(-95,-45),40) and f.hp==288,"rear shot does full damage")
	f.accept_burn_damage(10)
	check(f.hp==278,"burn damage unaltered")
	f.set_physics_process(true)
	await ticks(6)
	check(f.mode==f.SLAM_READY and f.forecast_progress()>=0.0 and hero.health==100 and f.boss_label.text.contains("ESTOCADA DEL ALBA"),"visible warning, no premature hit")
	await ticks(35)
	check(hero.health==100 and f.centinela_picture.texture==f.CENTINELA_IDLE,"windup remains safe and idle pose")
	await ticks(18)
	check(hero.health==89 and f.resolved_swings==1 and f.mode==f.SLAM_RECOVER and f.centinela_picture.texture==f.CENTINELA_ATTACK,"actual one 11-HP thrust, attack texture")
	check(f.centinela_picture.offset==-f.CENTINELA_ANCHOR and f.centinela_picture.scale==Vector2(f.CENTINELA_SCALE,f.CENTINELA_SCALE),"same scale and anchored feet when attacking")
	check(not f.armor_protecting() and f.hit_segment(center+Vector2(-95,-45),center+Vector2(95,-45),40) and f.hp==238,"recovery opens front shield")
	await ticks(26)
	check(hero.health==89 and f.resolved_swings==1 and f.centinela_picture.texture==f.CENTINELA_IDLE,"no repeated damage, return to rest")
	f.set_physics_process(false)
	f.configure_world_variant(f.CENTINELA)
	f.position = Vector2(900,610)
	hero.position = Vector2(1100,560)
	f.facing = 1.0
	f._update_visual(0.0)
	check(is_equal_approx(f.centinela_picture.transform.x.x,-f.CENTINELA_SCALE) and is_equal_approx(f.centinela_picture.transform.y.y,f.CENTINELA_SCALE) and f.centinela_picture.offset==-f.CENTINELA_ANCHOR,"runtime turn mirrors the same anchor")
	f._power_cooldown = 0.0
	f.set_physics_process(true)
	await ticks(16)
	check(f.mode==f.PURSUE and f.moving and f.centinela_picture.texture==f.CENTINELA_IDLE and f._power_remaining==0.0,"real movement uses rest pose, no rune projectile")
	f.set_physics_process(false)
	f.configure_world_variant(f.KNIGHT)
	check(f.picture.visible and not f.centinela_picture.visible and f.picture.texture.resource_path.ends_with("knight_11.jpg"),"legacy model restored on existing variant")
	for stage in [2,3,4]:
		world.play_map(stage)
		await ticks(3)
		check(world.roaming_patrol.all(func(row):return row.variant in [0,1,2]),"no new Centinela in stage %d"%stage)
	root.remove_child(world)
	world.queue_free()
	await ticks(2)
	print("Centinela: ",count-failures,"/",count," checks passed; two genuine source poses, shield, windup, real damage and scope.")
	quit(1 if failures else 0)
