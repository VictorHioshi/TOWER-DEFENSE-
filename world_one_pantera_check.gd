extends SceneTree
## Actual second-wave actor: running, locked leap, real swept claws and reset.
var failures:=0
var checks:=0
func _initialize()->void:verify.call_deferred()
func ck(ok:bool,note:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",note)
func ticks(n:int)->void:
	for i in n:await physics_frame
func verify()->void:
	var stats=root.get_node("Progression");stats.load_from("")
	var world=load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(42)
	var hero=world.alise
	hero.set_physics_process(false)
	ck(world.current_map==1 and world.live_foes.size()==5 and world.roaming_patrol.size()==20 and world.live_foes.all(func(row):return row.node.world_variant in [0,1,2]),"original first wave unchanged")
	for row in world.live_foes:row.node.accept_damage(10000)
	await ticks(75)
	world.set_physics_process(false)
	var f:Node2D
	var pans:=0
	var cent:=0
	var kinds:={}
	for row in world.live_foes:
		var actor=row.node
		actor.set_physics_process(false)
		kinds[actor.world_variant]=true
		if actor.world_variant==actor.PANTERA:f=actor;pans+=1
		else:
			if actor.world_variant==actor.CENTINELA:cent+=1
			actor.hp=0
	ck(world.wave_number==2 and world.live_foes.size()==6 and pans==1 and cent==1 and kinds.has(0) and kinds.has(1) and kinds.has(2),"one Pantera and Centinela, old species retained")
	if not is_instance_valid(f):quit(1);return
	ck(f.hp==350 and f.variant_name()=="PANTERA SOLAR" and f.encounter_role()==&"esbirro","health and name")
	ck(f.pantera_picture is Sprite2D and f.pantera_picture.visible and not f.picture.visible and f.pantera_picture.texture==f.PANTERA_IDLE,"source idle displayed")
	ck(f.PANTERA_IDLE.get_size()==Vector2(900,744) and f.PANTERA_ATTACK.get_size()==Vector2(900,744) and f.pantera_picture.offset==-f.PANTERA_ANCHOR,"same source canvases and foot anchor")
	var p:Vector2=f.global_position
	f.facing=-1.0
	ck(not f.armor_protecting() and f.hit_segment(p+Vector2(-90,-45),p+Vector2(90,-45),40) and f.hp==310,"no inherited shield; frontal damage full")
	# Real approach begins far away.
	f.configure_world_variant(f.PANTERA);f.position=Vector2(1100,610)
	hero.position=Vector2(820,560);hero.health=100;hero.hurt_left=0.0
	f.set_physics_process(true);await ticks(26)
	ck(f.moving and f.position.x<1080 and f.pantera_picture.texture==f.PANTERA_IDLE and f.flight_height==0.0 and f._power_remaining==0.0,"sprint uses original idle and no rune attack")
	# Begin within lunge distance, do not manually set windup.
	f.set_physics_process(false);f.position=Vector2(945,610);f.mode=f.PURSUE;f.clock=0.0;f.approach_speed=0.0;f.facing=-1.0
	f.hud.show();f.boss_label.show()
	f.set_physics_process(true);await ticks(6)
	ck(f.mode==f.CHARGE_READY and f.forecast_progress()>=0.0 and hero.health==100 and f.boss_label.text.contains("SALTO DE GARRAS"),"warning before jump")
	var finish:float=f.charge_finish
	ck(finish<945 and finish>=f.ground_min and finish<=f.ground_max and f.forecast_span().y<0.,"locked bounded leftward lane")
	hero.position.x=816.0
	await ticks(18)
	ck(is_equal_approx(f.charge_finish,finish) and f.position.x==945 and hero.health==100 and f.pantera_picture.texture==f.PANTERA_IDLE,"warning does not home or damage")
	await ticks(24)
	ck(f.mode==f.CHARGE and f.flight_height>5.0 and f.position.x<945 and f.pantera_picture.texture==f.PANTERA_ATTACK,"real jump with attack pose")
	ck(f.projectile_hitbox().position.y<f.global_position.y-113 and is_equal_approx(f.pantera_picture.position.y,-f.flight_height),"air hitbox follows visual arc")
	await ticks(26)
	ck(f.resolved_swings==1 and f.mode==f.SLAM_RECOVER and f.charge_contact and hero.health==90,"swept claws deal 10 exactly once")
	ck(f.flight_height==0.0 and is_equal_approx(f.position.x,finish) and f.pantera_picture.texture==f.PANTERA_IDLE and f.pantera_picture.offset==-f.PANTERA_ANCHOR,"landed on original baseline, unchanged scale and pose")
	await ticks(25)
	ck(hero.health==90 and f.resolved_swings==1,"recovery no duplicate hits")
	# Retreat from warned lane; never track. Mirror right as well.
	f.set_physics_process(false);f.configure_world_variant(f.PANTERA);f.position=Vector2(900,610)
	hero.position=Vector2(1015,560);hero.health=100;hero.hurt_left=0.0;f.facing=1.0
	f.set_physics_process(true);await ticks(8)
	var locked:float=f.charge_finish
	ck(f.mode==f.CHARGE_READY and f.forecast_span().y>0 and is_equal_approx(f.pantera_picture.transform.x.x,-f.PANTERA_SCALE),"right-facing mirrored anchor and warning")
	hero.position=Vector2(1220,560)
	await ticks(65)
	ck(f.resolved_swings==1 and not f.charge_contact and hero.health==100 and is_equal_approx(f.position.x,locked),"real retreat evades locked jump")
	# Toss cancels the leap, clearing the arc; original variant selectors still work.
	f.set_physics_process(false);f.configure_world_variant(f.PANTERA);f.mode=f.CHARGE;f.flight_height=35.
	f.toss(1.,-1.)
	ck(f.mode==f.PURSUE and f.flight_height==0.0 and f.toss_left>0.,"toss cancels dedicated arc without inherited double lift")
	f.configure_world_variant(f.CENTINELA)
	ck(f.centinela_picture.visible and not f.pantera_picture.visible and f.centinela_picture.texture==f.CENTINELA_IDLE,"approved Centinela visual remains")
	f.configure_world_variant(f.KNIGHT)
	ck(f.picture.visible and not f.centinela_picture.visible and not f.pantera_picture.visible and f.picture.texture.resource_path.ends_with("knight_11.jpg"),"old lancer restored unchanged")
	for stage in [2,3,4]:
		world.play_map(stage)
		await ticks(3)
		ck(world.roaming_patrol.all(func(row):return row.variant in [0,1,2]),"Pantera limited to 1-1, stage %d"%stage)
	root.remove_child(world);world.queue_free();await ticks(2)
	print("Pantera: ",checks-failures,"/",checks," passed; sprint, fixed leap, actual 10 damage, escape, two poses and scope.")
	quit(1 if failures else 0)
