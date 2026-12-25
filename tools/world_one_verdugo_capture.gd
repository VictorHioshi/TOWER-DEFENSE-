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
	root.add_child(world);await ticks(30)
	world.play_map(3);await ticks(12)
	var hero=world.alise;hero.set_physics_process(false)
	hero.position.x=world.roaming_patrol[4].x-180;hero.reset_physics_interpolation()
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
		else:actor.hp=0;actor.hide();actor.hud.hide();actor.boss_label.hide()
	assert(is_instance_valid(f))
	var x:float=clampf(f.position.x,f.ground_min+260,f.ground_max-260)
	var y:float=f.position.y
	f.configure_world_variant(7);f.position.x=x;f.reset_physics_interpolation()
	hero.position=Vector2(x-220,y-50);hero.reset_physics_interpolation();hero.health=100;hero.hurt_left=0.
	f.hud.show();f.boss_label.show();f._update_hud()
	await ticks(5)
	await capture(out+"/01_verdugo_elite.png")
	hero.position.x=x-76;hero.reset_physics_interpolation();f.set_physics_process(true)
	await ticks(40)
	assert(f.mode==f.SLAM_READY and hero.health==100 and f.verdugo_picture.texture==f.VERDUGO_ATTACK)
	await capture(out+"/02_verdugo_aviso.png")
	while f.mode!=f.SLAM_RECOVER:await physics_frame
	await ticks(7)
	assert(hero.health==77 and f.verdugo_picture.texture==f.VERDUGO_IDLE)
	await capture(out+"/03_verdugo_tajo.png")
	await ticks(48)
	assert(f.mode==f.SLAM_RECOVER and hero.health==77)
	await capture(out+"/04_verdugo_abertura.png")
	f.set_physics_process(false);f.configure_world_variant(7);f.position.x=x;f.reset_physics_interpolation()
	hero.position=Vector2(x-75,y-50);hero.reset_physics_interpolation();hero.health=100;hero.hurt_left=0.
	f.set_physics_process(true);await ticks(26)
	assert(f.mode==f.SLAM_READY)
	hero.position.y-=140;hero.reset_physics_interpolation()
	while f.mode!=f.SLAM_RECOVER:await physics_frame
	await ticks(7)
	assert(hero.health==100 and f.resolved_swings==1)
	await capture(out+"/05_verdugo_esquiva.png")
	print("Actual elite encounter in 1-3: warned heavy hit 100 -> 77, recovery, jump evade 100/100.")
	quit()
