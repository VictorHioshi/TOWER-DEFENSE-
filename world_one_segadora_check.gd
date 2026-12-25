extends SceneTree
var checks:=0
var failures:=0
func _initialize()->void:verify.call_deferred()
func ck(ok:bool,note:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",note)
func ticks(n:int)->void:
	for i in n:await physics_frame
func verify()->void:
	root.get_node("Progression").load_from("")
	var world=load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(30)
	ck(world.roaming_patrol.all(func(row):return row.variant!=6),"no Segadora stage 1")
	world.play_map(2);await ticks(3)
	ck(world.roaming_patrol.all(func(row):return row.variant!=6),"no Segadora stage 2")
	world.play_map(3);await ticks(10)
	var hero=world.alise
	hero.set_physics_process(false)
	ck(world.roaming_patrol.size()==5 and world.roaming_patrol[2].variant==6 and world.roaming_patrol[2].hp==150,"third real patrol")
	hero.position.x=world.roaming_patrol[2].x-280
	await ticks(10)
	for row in world.live_foes:
		if row.node.world_variant!=6:row.node.accept_damage(10000)
	await ticks(30)
	world.set_physics_process(false)
	var f:Node2D
	for row in world.live_foes:
		var actor=row.node;actor.set_physics_process(false)
		if actor.world_variant==6:f=actor
		else:actor.hp=0;actor.hide()
	ck(is_instance_valid(f),"real Segadora spawned")
	if not is_instance_valid(f):quit(1);return
	ck(f.hp==150 and f.variant_name()=="SEGADORA DE CAMPANAS" and not f.armor_protecting(),"health/name no inherited shield")
	ck(absf(f.position.x-hero.position.x)<=211.0 and f.arrival_left>0 and f.segadora_picture.modulate.a<1,"near manifestation with visible arrival")
	ck(f.segadora_picture.visible and not f.picture.visible and f.segadora_picture.texture==f.SEGADORA_IDLE,"source idle")
	ck(f.SEGADORA_IDLE.get_size()==Vector2(1000,780) and f.SEGADORA_ATTACK.get_size()==Vector2(1000,780) and f.segadora_picture.offset==-f.SEGADORA_ANCHOR,"same scale/base")
	var y:float=f.position.y
	var x:float=clampf(f.position.x,f.ground_min+260,f.ground_max-260)
	f.position.x=x
	hero.position=Vector2(x-60,y-50);hero.health=100;hero.hurt_left=0.
	f.configure_world_variant(6);f.hud.show();f.boss_label.show();f.set_physics_process(true)
	await ticks(22)
	ck(f.mode==f.PURSUE and hero.health==100 and f.boss_label.text.contains("PREPÁRATE"),"arrival without surprise hit")
	await ticks(38)
	ck(f.mode==f.SLAM_READY and f.forecast_progress()>=0 and f.boss_label.text.contains("BARRIDO DE CAMPANAS"),"separate sweep warning")
	ck(hero.health==100 and f.facing<0 and f.forecast_span().y==-f.SEGADORA_REACH,"locked direction and marked range")
	await ticks(50)
	ck(f.mode==f.SLAM_RECOVER and f.segadora_picture.texture==f.SEGADORA_ATTACK and hero.health==88 and f.resolved_swings==1,"actual sweep hits once")
	await ticks(38)
	ck(hero.health==88 and f.segadora_picture.texture==f.SEGADORA_IDLE,"returns to same idle no duplicate hit")
	# Rightward mirror and jump evade. Do not manipulate the enemy mode.
	f.set_physics_process(false);f.configure_world_variant(6);f.position.x=x
	hero.position=Vector2(x+62,y-50);hero.health=100;hero.hurt_left=0.
	f.set_physics_process(true);await ticks(60)
	ck(f.mode==f.SLAM_READY and f.facing>0 and f.segadora_picture.transform.x.x<0,"rightward mirror")
	hero.position.y-=135
	await ticks(55)
	ck(f.mode==f.SLAM_RECOVER and f.resolved_swings==1 and hero.health==100,"jump evades")
	f.set_physics_process(false);f.configure_world_variant(6);f.position.x=x
	hero.position=Vector2(x-63,y-50);hero.health=100;hero.hurt_left=0.
	f.set_physics_process(true);await ticks(62)
	hero.position.x=x+120
	await ticks(55)
	ck(f.facing<0 and f.resolved_swings==1 and hero.health==100,"crossing behind after the warning evades")
	f.set_physics_process(false);f.configure_world_variant(5)
	ck(f.arquera_picture.visible and not f.segadora_picture.visible,"prior portrait restored")
	f.configure_world_variant(0)
	ck(f.picture.visible and not f.segadora_picture.visible and not f.arquera_picture.visible,"legacy lancer restored")
	world.play_map(4);await ticks(3)
	ck(world.roaming_patrol.all(func(row):return row.variant!=6),"no Segadora stage 4")
	root.remove_child(world);world.queue_free();await ticks(2)
	print("Segadora: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
