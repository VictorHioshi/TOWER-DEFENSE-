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
	var hero=world.alise
	hero.set_physics_process(false)
	ck(world.roaming_patrol.all(func(row):return row.variant!=5),"no Arquera in stage 1")
	world.play_map(2)
	await ticks(10)
	hero=world.alise
	hero.set_physics_process(false)
	ck(world.roaming_patrol.size()==3 and world.roaming_patrol[2].variant==5 and world.roaming_patrol[2].hp==145,"Arquera in third real patrol")
	hero.position.x=world.roaming_patrol[2].x-210
	await ticks(10)
	for row in world.live_foes:
		if row.node.world_variant!=5: row.node.accept_damage(10000)
	await ticks(42)
	world.set_physics_process(false)
	var f:Node2D
	for row in world.live_foes:
		var actor=row.node
		actor.set_physics_process(false)
		if actor.world_variant==5:f=actor
		else:actor.hp=0;actor.hide()
	ck(is_instance_valid(f),"live stage 2 Arquera spawned")
	if not is_instance_valid(f):quit(1);return
	ck(f.variant_name()=="ARQUERA DE BRUMA" and f.hp==145 and not f.armor_protecting(),"health/name and no shield")
	ck(f.arquera_picture.visible and not f.picture.visible and f.arquera_picture.texture==f.ARQUERA_IDLE,"original idle source")
	ck(f.ARQUERA_IDLE.get_size()==Vector2(1000,768) and f.ARQUERA_ATTACK.get_size()==Vector2(1000,768) and f.arquera_picture.offset==-f.ARQUERA_ANCHOR,"identical scale and foot anchor")
	var floor_y:float=f.position.y
	var x:float=clampf(f.position.x,f.ground_min+400,f.ground_max-400)
	f.position.x=x
	hero.position=Vector2(x-75,floor_y-50)
	hero.health=100;hero.hurt_left=0.0
	f.configure_world_variant(5)
	f.hud.show();f.boss_label.show()
	f.set_physics_process(true)
	await ticks(35)
	ck(f.position.x>x+30 and f.moving and f.facing<0 and f.arquera_picture.texture==f.ARQUERA_IDLE,"retreats away from actual approaching hero")
	f.set_physics_process(false)
	f.configure_world_variant(5)
	f.position.x=x
	hero.position=Vector2(x-230,floor_y-50)
	f._power_cooldown=0.0
	f.set_physics_process(true)
	await ticks(12)
	ck(f.mode==f.SLAM_READY and f.forecast_progress()>=0 and f.boss_label.text.contains("FLECHA DE BRUMA") and hero.health==100,"visible warning no early damage")
	var locked:Vector2=f._power_aim
	await ticks(34)
	ck(f.mode==f.SLAM_RECOVER and f._power_remaining>0 and f.arquera_picture.texture==f.ARQUERA_ATTACK,"released real arrow with pose")
	ck(f._power_aim==locked and hero.health==100,"arrow travels along fixed aim")
	await ticks(35)
	ck(hero.health==91 and f._power_remaining==0 and f.resolved_swings==1,"actual arrow hits once")
	await ticks(20)
	ck(hero.health==91 and f.arquera_picture.texture==f.ARQUERA_IDLE,"returns to idle no duplicate damage")
	f.set_physics_process(false);f.configure_world_variant(5);f.position.x=x;f._power_cooldown=0.0
	hero.position=Vector2(x+230,floor_y-50);hero.health=100;hero.hurt_left=0.0
	f.set_physics_process(true)
	await ticks(10)
	locked=f._power_aim
	ck(f.mode==f.SLAM_READY and locked.x>0 and f.arquera_picture.transform.x.x<0,"mirrored attack")
	hero.position.y-=160
	await ticks(80)
	ck(f._power_aim==locked and f.resolved_swings==1 and hero.health==100,"jump evades fixed shot")
	f.set_physics_process(false);f.configure_world_variant(0)
	ck(f.picture.visible and not f.arquera_picture.visible,"original lancer remains")
	for stage in [3,4]:
		world.play_map(stage);await ticks(3)
		ck(world.roaming_patrol.all(func(row):return row.variant!=5),"Arquera only stage 2")
	root.remove_child(world);world.queue_free();await ticks(2)
	print("Arquera: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
