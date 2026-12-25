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
	root.add_child(world);await ticks(30)
	ck(world.roaming_patrol.all(func(row):return row.variant!=7),"no Verdugo stage 1")
	world.play_map(2);await ticks(3)
	ck(world.roaming_patrol.all(func(row):return row.variant!=7),"no Verdugo stage 2")
	world.play_map(3);await ticks(10)
	var hero=world.alise;hero.set_physics_process(false)
	var variants:Array=world.roaming_patrol.map(func(row):return row.variant)
	ck(variants==[1,0,6,2,7] and world.roaming_patrol[4].hp==420,"four approved patrols retained and fifth is elite")
	hero.position.x=world.roaming_patrol[4].x-180
	for i in range(3):
		await ticks(10)
		for row in world.live_foes:
			if row.node.world_variant!=7:row.node.accept_damage(10000)
		await ticks(30)
	world.set_physics_process(false)
	var f:Node2D
	for row in world.live_foes:
		var actor=row.node;actor.set_physics_process(false)
		if actor.world_variant==7:f=actor
		else:actor.hp=0;actor.hide()
	ck(is_instance_valid(f),"real elite spawned after earlier patrols")
	if not is_instance_valid(f):quit(1);return
	ck(f.hp==420 and f.elite and f.encounter_role()==&"especial" and f.variant_name()=="VERDUGO DEL PUENTE","elite role and name")
	ck(not f.armor_protecting(),"no inherited shield")
	f.toss(1.,1.)
	ck(f.toss_left==0,"elite resists toss")
	ck(f.verdugo_picture.visible and not f.picture.visible and f.verdugo_picture.texture==f.VERDUGO_IDLE,"original lowered blade source")
	ck(f.VERDUGO_IDLE.get_size()==Vector2(1000,790) and f.VERDUGO_ATTACK.get_size()==Vector2(1000,790) and f.verdugo_picture.offset==-f.VERDUGO_ANCHOR,"same pixel scale and foot pivot")
	var y:float=f.position.y
	var x:float=clampf(f.position.x,f.ground_min+260,f.ground_max-260)
	f.configure_world_variant(7);f.position.x=x
	hero.position=Vector2(x-76,y-50);hero.health=100;hero.hurt_left=0.
	f.hud.show();f.boss_label.show();f.set_physics_process(true)
	await ticks(30)
	ck(f.mode==f.SLAM_READY and f.boss_label.text.contains("TAJO DEL VERDUGO") and f.verdugo_picture.texture==f.VERDUGO_ATTACK,"raised blade and visible warning")
	ck(hero.health==100 and f.forecast_span().y==-f.VERDUGO_REACH and f.facing<0,"locked range and no early damage")
	await ticks(35)
	ck(hero.health==100 and f.mode==f.SLAM_READY,"slow warning remains fair")
	await ticks(25)
	ck(f.mode==f.SLAM_RECOVER and f.verdugo_picture.texture==f.VERDUGO_IDLE and hero.health==77 and f.resolved_swings==1,"real 23HP strike once with lowered blade")
	await ticks(65)
	ck(hero.health==77 and f.mode==f.SLAM_RECOVER and f.resolved_swings==1,"extended counterattack opening")
	f.set_physics_process(false);f.configure_world_variant(7);f.position.x=x
	hero.position=Vector2(x+75,y-50);hero.health=100;hero.hurt_left=0.
	f.set_physics_process(true);await ticks(25)
	ck(f.mode==f.SLAM_READY and f.facing>0 and f.verdugo_picture.transform.x.x<0,"rightward mirrored warning")
	hero.position.y-=140
	await ticks(70)
	ck(f.mode==f.SLAM_RECOVER and f.resolved_swings==1 and hero.health==100,"evade by jump")
	f.set_physics_process(false);f.configure_world_variant(7);f.position.x=x
	hero.position=Vector2(x-74,y-50);hero.health=100;hero.hurt_left=0.
	f.set_physics_process(true);await ticks(26)
	hero.position.x=x+160
	await ticks(70)
	ck(hero.health==100 and f.resolved_swings==1 and f.facing<0,"fixed direction; escape behind")
	f.set_physics_process(false);f.configure_world_variant(6)
	ck(f.segadora_picture.visible and not f.verdugo_picture.visible,"Segadora preserved")
	f.configure_world_variant(2)
	ck(f.picture.visible and not f.verdugo_picture.visible and not f.segadora_picture.visible and f.armor_protecting(),"old acorazado intact")
	world.play_map(4);await ticks(3)
	ck(world.roaming_patrol.all(func(row):return row.variant!=7),"no Verdugo stage 4")
	root.remove_child(world);world.queue_free();await ticks(2)
	print("Verdugo: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
