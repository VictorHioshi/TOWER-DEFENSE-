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
	hero.position.x=world.roaming_patrol[2].x-280;hero.reset_physics_interpolation()
	await ticks(12)
	for row in world.live_foes:
		if row.node.world_variant!=6:row.node.accept_damage(10000)
	await ticks(30)
	world.set_physics_process(false)
	var f:Node2D
	for row in world.live_foes:
		var actor=row.node;actor.set_physics_process(false)
		if actor.world_variant==6:f=actor
		else:actor.hp=0;actor.hide();actor.hud.hide();actor.boss_label.hide()
	assert(is_instance_valid(f))
	var x:float=clampf(f.position.x,f.ground_min+260,f.ground_max-260)
	var y:float=f.position.y
	f.hud.show();f.boss_label.show();f._update_hud()
	assert(f.arrival_left>0 and absf(f.position.x-hero.position.x)<=211.)
	await capture(out+"/01_segadora_aparicion.png")
	f.configure_world_variant(6);f.position.x=x;f.reset_physics_interpolation()
	hero.position=Vector2(x-64,y-50);hero.reset_physics_interpolation();hero.health=100;hero.hurt_left=0.0
	f.set_physics_process(true);await ticks(65)
	assert(f.mode==f.SLAM_READY and hero.health==100)
	await capture(out+"/02_segadora_aviso.png")
	while f.mode!=f.SLAM_RECOVER:await physics_frame
	await ticks(5)
	assert(hero.health==88 and f.segadora_picture.texture==f.SEGADORA_ATTACK)
	await capture(out+"/03_segadora_barrido_impacto.png")
	await ticks(34)
	assert(f.segadora_picture.texture==f.SEGADORA_IDLE)
	await capture(out+"/04_segadora_recuperacion.png")
	f.set_physics_process(false);f.configure_world_variant(6);f.position.x=x;f.reset_physics_interpolation()
	hero.position=Vector2(x-63,y-50);hero.reset_physics_interpolation();hero.health=100;hero.hurt_left=0.
	f.set_physics_process(true);await ticks(65)
	assert(f.mode==f.SLAM_READY)
	hero.position.y-=135;hero.reset_physics_interpolation()
	while f.mode!=f.SLAM_RECOVER:await physics_frame
	await ticks(4)
	assert(hero.health==100 and f.resolved_swings==1)
	await capture(out+"/05_segadora_salto_evadido.png")
	print("Actual stage 1-3: manifestation, warning, sweep 100 -> 88, recovery, jump evades 100/100.")
	quit()
