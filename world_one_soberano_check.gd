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
	var progression=root.get_node("Progression")
	progression.load_from("")
	var world=load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world);await ticks(30)
	world.play_map(4);await ticks(10)
	var hero=world.alise;hero.set_physics_process(false)
	ck(world.roaming_patrol.size()==4 and world.roaming_patrol.all(func(row):return row.variant in [0,1,2]),"original 1-4 patrol")
	ck(not is_instance_valid(world.final_golem) and not is_instance_valid(world.soberano) and not world.gate.unlocked,"no early bosses")
	# Traverse and clear the real seal and patrol sequence, not synthetic totals.
	for seal in world.seals:
		hero.position=seal.position;hero.reset_physics_interpolation();await ticks(3)
	for entry in world.roaming_patrol:
		hero.position=Vector2(entry.x-220,world.gate.position.y-50);hero.reset_physics_interpolation();await ticks(4)
		if world.live_foes.is_empty():quit(1);return
		world.live_foes[0].node.accept_damage(10000)
		await ticks(30)
	ck(world.picked==3 and world.defeated==4 and world.live_foes.is_empty(),"real seals and entire original patrol cleared")
	hero.position=world.gate.position-Vector2(300,50)
	await ticks(6)
	var golem=world.final_golem
	ck(is_instance_valid(golem) and world.boss==golem and not is_instance_valid(world.soberano),"Golem first unchanged")
	if not is_instance_valid(golem):quit(1);return
	golem.accept_damage(10000)
	ck(golem.phase==2 and golem.hp==golem.PHASE_THRESHOLD,"first boss phase remains")
	await ticks(50)
	golem.accept_damage(10000)
	await ticks(5)
	ck(world.final_golem_defeated and not world.gate.unlocked and not is_instance_valid(world.soberano) and not progression.finale_defeated,"Golem alone cannot complete; transition")
	var xp:int=progression.total_xp
	await ticks(55)
	var f:Node2D=world.soberano
	ck(is_instance_valid(f) and world.boss==f and not world.gate.unlocked,"Soberano spawned after Golem")
	if not is_instance_valid(f):quit(1);return
	ck(f.hp==960 and f.is_boss and f.encounter_role()==&"jefe" and f.variant_name()=="SOBERANO DEL ARCO SOLAR","boss health and title")
	ck(f.soberano_picture.visible and not f.picture.visible and f.soberano_picture.offset==-f.SOBERANO_ANCHOR,"source portrait and anchor")
	ck(f.SOBERANO_IDLE.get_size()==Vector2(900,720) and f.SOBERANO_ATTACK.get_size()==Vector2(900,720) and f.SOBERANO_FURY.get_size()==Vector2(900,720),"three same-sized original poses")
	var x:float=clampf(f.position.x,f.ground_min+250,f.ground_max-250)
	var y:float=f.position.y
	f.set_physics_process(false);f.configure_world_variant(8);f.position.x=x
	hero.position=Vector2(x-90,y-50);hero.health=100;hero.hurt_left=0.0
	f.set_physics_process(true);await ticks(25)
	ck(f.mode==f.SLAM_READY and f.forecast_progress()>=0 and f.boss_label.text.contains("DOBLE CORTE SOLAR") and hero.health==100,"normal warned and fixed direction")
	await ticks(45)
	ck(f.mode==f.SLAM_RECOVER and f.soberano_picture.texture==f.SOBERANO_ATTACK and hero.health==83 and f.resolved_swings==1,"actual normal 17 damage and second pose")
	await ticks(30)
	ck(f.soberano_picture.texture==f.SOBERANO_IDLE and hero.health==83,"returns to idle and no duplicate hit")
	f.accept_damage(10000)
	ck(f.hp==480 and f.raging() and f.soberano_awaken_left>0 and f.soberano_picture.texture==f.SOBERANO_FURY,"threshold cannot be skipped, third pose")
	ck(not f.accept_damage(500) and f.hp==480,"brief refuge protects phase")
	hero.position=Vector2(x-110,y-50);hero.health=100;hero.hurt_left=0.0
	await ticks(65)
	ck(f.mode==f.SLAM_READY and f.soberano_furious_attack and f.boss_label.text.contains("FURIOSO") and f.forecast_span().y==-f.SOBERANO_FURY_REACH,"furious warning and greater reach")
	await ticks(40)
	ck(f.mode==f.SLAM_RECOVER and hero.health==76 and f.resolved_swings==2 and f.soberano_picture.texture==f.SOBERANO_ATTACK,"actual furious 24 damage and attack pose")
	await ticks(75)
	# Reposition just as a new warning begins after recovery.
	f.set_physics_process(false);f.mode=f.PURSUE;f.clock=0.
	hero.position=Vector2(x+95,y-50);hero.health=100;hero.hurt_left=0.
	f.set_physics_process(true);await ticks(15)
	ck(f.mode==f.SLAM_READY and f.facing>0 and f.soberano_picture.transform.x.x<0,"mirror and locked furious warning")
	hero.position.y-=140
	await ticks(45)
	ck(hero.health==100 and f.mode==f.SLAM_RECOVER and f.facing>0,"jump evades furious strike")
	f.accept_damage(10000);await ticks(5)
	ck(f.hp==0 and world.soberano_defeated and world.gate.unlocked and progression.finale_defeated,"both bosses open gate and unlock finale")
	ck(progression.total_xp==xp+progression.dungeon_clear_xp(4),"XP only once after second boss")
	await ticks(10)
	ck(progression.total_xp==xp+progression.dungeon_clear_xp(4) and world.boss==f,"no duplicate reward or boss respawn")
	world.play_map(2);await ticks(5)
	ck(not is_instance_valid(world.soberano) and not world.soberano_defeated,"reset on departure")
	root.remove_child(world);world.queue_free();await ticks(2)
	print("Soberano: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)
