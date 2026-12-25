extends SceneTree
## Actual game capture at its ordinary camera scale. Fixture isolates the new
## actor after capturing first and second-wave formations.
func _initialize() -> void: run.call_deferred()
func ticks(n:int)->void:
	for i in n:await physics_frame
func capture(path:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func run()->void:
	var out:=OS.get_cmdline_user_args()[0]
	var progress:=root.get_node("Progression")
	progress.load_from("")
	var world=load("res://world_one_campaign.tscn").instantiate()
	root.add_child(world)
	await ticks(45)
	await capture(out+"/01_oleada_original_intacta.png")
	var hero=world.alise
	hero.set_physics_process(false)
	for row in world.live_foes:
		row.node.accept_damage(10000)
	await ticks(75)
	await capture(out+"/01b_segunda_oleada_con_centinela.png")
	world.set_physics_process(false)
	var f:Node2D
	for row in world.live_foes:
		var actor= row.node
		actor.set_physics_process(false)
		if actor.world_variant==actor.CENTINELA:f=actor
		else:actor.hp=0;actor.hide();actor.hud.hide();actor.boss_label.hide()
	assert(is_instance_valid(f))
	f.position=Vector2(900,610);f.reset_physics_interpolation()
	hero.position=Vector2(820,560);hero.reset_physics_interpolation()
	hero.health=100;hero.hurt_left=0.0
	f.facing=-1.0;f.arrival_left=0.0;f.mode=f.PURSUE;f.clock=0.0;f.approach_speed=0.0
	f.hud.show();f.boss_label.show()
	f._update_hud();f._update_visual(0.0)
	await ticks(24)
	await capture(out+"/02_centinela_reposo.png")
	var p:Vector2=f.global_position
	f.hit_segment(p+Vector2(-90,-45),p+Vector2(90,-45),40)
	f.queue_redraw()
	await capture(out+"/03_bloqueo_frontal.png")
	f.set_physics_process(true)
	await ticks(27)
	assert(f.mode==f.SLAM_READY and hero.health==100)
	await capture(out+"/04_aviso_antes_estocada.png")
	while f.resolved_swings<1: await physics_frame
	await ticks(3)
	assert(hero.health==89 and f.centinela_picture.texture==f.CENTINELA_ATTACK)
	await capture(out+"/05_estocada_real.png")
	await ticks(22)
	assert(f.centinela_picture.texture==f.CENTINELA_IDLE)
	await capture(out+"/06_recuperacion.png")
	print("First impact health 100 -> ",hero.health,", one hit ",f.resolved_swings)
	f.set_physics_process(false);f.configure_world_variant(f.CENTINELA)
	f.position=Vector2(900,610);f.reset_physics_interpolation()
	hero.position=Vector2(820,560);hero.reset_physics_interpolation()
	hero.health=100;hero.hurt_left=0.0
	f.facing=-1.0;f.mode=f.PURSUE;f.clock=0.0
	f.set_physics_process(true)
	await ticks(15)
	assert(f.mode==f.SLAM_READY)
	hero.position.x=740;hero.reset_physics_interpolation()
	while f.resolved_swings<1:await physics_frame
	await ticks(3)
	assert(hero.health==100 and f.centinela_picture.texture==f.CENTINELA_ATTACK)
	await capture(out+"/07_estocada_evadida.png")
	print("Second thrust evaded; health remains ",hero.health)
	quit()
