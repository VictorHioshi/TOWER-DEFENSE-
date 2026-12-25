extends SceneTree
func _initialize()->void:run.call_deferred()
func ticks(n:int)->void:
	for i in n:await physics_frame
func capture(path:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func run()->void:
	var out:=OS.get_cmdline_user_args()[0]
	root.get_node("Progression").load_from("")
	var world=load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(30)
	world.play_map(2)
	await ticks(12)
	var hero=world.alise
	hero.set_physics_process(false)
	hero.position.x=world.roaming_patrol[2].x-210
	hero.reset_physics_interpolation()
	await ticks(12)
	for row in world.live_foes:
		if row.node.world_variant!=5:row.node.accept_damage(10000)
	await ticks(42)
	world.set_physics_process(false)
	var f:Node2D
	for row in world.live_foes:
		var actor=row.node;actor.set_physics_process(false)
		if actor.world_variant==5:f=actor
		else:actor.hp=0;actor.hide();actor.hud.hide();actor.boss_label.hide()
	assert(is_instance_valid(f))
	var x:float=clampf(f.position.x,f.ground_min+400,f.ground_max-400)
	var floor_y:float=f.position.y
	f.configure_world_variant(5);f.position.x=x;f.reset_physics_interpolation()
	hero.position=Vector2(x-75,floor_y-50);hero.reset_physics_interpolation()
	hero.health=100;hero.hurt_left=0.0
	f.hud.show();f.boss_label.show();f.set_physics_process(true)
	await ticks(32)
	assert(f.position.x>x+25 and f.moving)
	await capture(out+"/01_arquera_retroceso.png")
	f.set_physics_process(false);f.configure_world_variant(5);f.position.x=x;f.reset_physics_interpolation()
	hero.position=Vector2(x-230,floor_y-50);hero.reset_physics_interpolation()
	f._power_cooldown=0.0;f.set_physics_process(true)
	await ticks(25)
	assert(f.mode==f.SLAM_READY and hero.health==100)
	await capture(out+"/02_arquera_aviso.png")
	while f.mode!=f.SLAM_RECOVER:await physics_frame
	await ticks(8)
	assert(f._power_remaining>0 and f.arquera_picture.texture==f.ARQUERA_ATTACK and hero.health==100)
	await capture(out+"/03_arquera_flecha.png")
	await ticks(30)
	assert(hero.health==91 and f.resolved_swings==1)
	await capture(out+"/04_arquera_impacto.png")
	f.set_physics_process(false);f.configure_world_variant(5);f.position.x=x;f.reset_physics_interpolation()
	hero.position=Vector2(x-230,floor_y-50);hero.reset_physics_interpolation();hero.health=100;hero.hurt_left=0.
	f._power_cooldown=0.;f.set_physics_process(true)
	await ticks(16)
	assert(f.mode==f.SLAM_READY)
	hero.position.y-=160;hero.reset_physics_interpolation()
	while f.mode!=f.SLAM_RECOVER:await physics_frame
	await ticks(16)
	await capture(out+"/05_arquera_evasion.png")
	await ticks(45)
	assert(hero.health==100 and f.resolved_swings==1)
	print("Stage 1-2: retreat, warning, locked arrow, actual damage 100 -> 91, jump avoids hit.")
	quit()
