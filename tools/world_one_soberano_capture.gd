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
	world.play_map(4);await ticks(12)
	var hero=world.alise;hero.set_physics_process(false)
	# Traverse and clear the real seal and patrol sequence, not synthetic totals.
	for seal in world.seals:
		hero.position=seal.position;hero.reset_physics_interpolation();await ticks(3)
	for entry in world.roaming_patrol:
		hero.position=Vector2(entry.x-220,world.gate.position.y-50);hero.reset_physics_interpolation();await ticks(4)
		assert(not world.live_foes.is_empty())
		world.live_foes[0].node.accept_damage(10000)
		await ticks(30)
	assert(world.picked==3 and world.defeated==4 and world.live_foes.is_empty())
	hero.position=world.gate.position-Vector2(300,50);hero.reset_physics_interpolation()
	await ticks(7)
	var golem=world.final_golem
	assert(is_instance_valid(golem) and not is_instance_valid(world.soberano))
	await capture(out+"/01_golem_previo.png")
	golem.accept_damage(10000);await ticks(50);golem.accept_damage(10000)
	await ticks(5)
	assert(world.final_golem_defeated and not world.gate.unlocked)
	await capture(out+"/02_transicion_soberano.png")
	await ticks(55)
	var f:Node2D=world.soberano
	assert(is_instance_valid(f))
	var x:float=clampf(f.position.x,f.ground_min+250,f.ground_max-250)
	var y:float=f.position.y
	f.set_physics_process(false);f.configure_world_variant(8);f.position.x=x;f.reset_physics_interpolation()
	hero.position=Vector2(x-215,y-50);hero.reset_physics_interpolation();hero.health=100;hero.hurt_left=0.
	f.hud.show();f.boss_label.show();f._update_hud()
	await ticks(8)
	await capture(out+"/03_soberano_reposo.png")
	hero.position.x=x-90;hero.reset_physics_interpolation();f.set_physics_process(true)
	await ticks(35)
	assert(f.mode==f.SLAM_READY and hero.health==100)
	await capture(out+"/04_soberano_aviso.png")
	while f.mode!=f.SLAM_RECOVER:await physics_frame
	await ticks(5)
	assert(hero.health==83 and f.soberano_picture.texture==f.SOBERANO_ATTACK)
	await capture(out+"/05_soberano_corte.png")
	await ticks(25)
	f.accept_damage(10000)
	assert(f.hp==480 and f.soberano_picture.texture==f.SOBERANO_FURY)
	await ticks(10)
	await capture(out+"/06_soberano_furia.png")
	hero.position=Vector2(x-110,y-50);hero.reset_physics_interpolation();hero.health=100;hero.hurt_left=0.0
	while f.mode!=f.SLAM_READY:await physics_frame
	await ticks(16)
	assert(f.soberano_furious_attack and hero.health==100)
	await capture(out+"/07_soberano_aviso_furioso.png")
	while f.mode!=f.SLAM_RECOVER:await physics_frame
	await ticks(4)
	assert(hero.health==76 and f.soberano_picture.texture==f.SOBERANO_ATTACK)
	await capture(out+"/08_soberano_impacto_furioso.png")
	await ticks(35)
	f.accept_damage(10000);await ticks(5)
	assert(world.soberano_defeated and world.gate.unlocked)
	await capture(out+"/09_salida_abierta.png")
	print("Real 1-4 sequence: Golem then Soberano, 17 and 24 HP hits, fury at 480, gate only after both.")
	quit()
