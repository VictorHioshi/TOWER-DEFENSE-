extends SceneTree
## Runtime evidence at the ordinary campaign camera, using only the game.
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
	await ticks(42)
	var hero=world.alise
	hero.set_physics_process(false)
	for row in world.live_foes:row.node.accept_damage(10000)
	await ticks(75)
	await capture(out+"/01_pantera_con_oleada.png")
	world.set_physics_process(false)
	var f:Node2D
	for row in world.live_foes:
		var actor=row.node;actor.set_physics_process(false)
		if actor.world_variant==actor.PANTERA:f=actor
		else:actor.hp=0;actor.hide();actor.hud.hide();actor.boss_label.hide()
	assert(is_instance_valid(f))
	f.configure_world_variant(f.PANTERA);f.position=Vector2(1080,610);f.reset_physics_interpolation()
	hero.position=Vector2(820,560);hero.reset_physics_interpolation();hero.health=100;hero.hurt_left=0.
	f.hud.show();f.boss_label.show();f.set_physics_process(true)
	await ticks(26)
	assert(f.moving and f.pantera_picture.texture==f.PANTERA_IDLE)
	await capture(out+"/02_pantera_carrera_real.png")
	f.set_physics_process(false);f.position=Vector2(945,610);f.reset_physics_interpolation()
	f.mode=f.PURSUE;f.clock=0.;f.approach_speed=0.;f.facing=-1.
	f.set_physics_process(true)
	await ticks(22)
	assert(f.mode==f.CHARGE_READY and hero.health==100)
	await capture(out+"/03_pantera_aviso.png")
	while f.mode!=f.CHARGE:await physics_frame
	await ticks(9)
	assert(f.mode==f.CHARGE and f.flight_height>20.0)
	await capture(out+"/04_pantera_salto.png")
	while not f.charge_contact and f.mode==f.CHARGE:await physics_frame
	assert(f.charge_contact and hero.health==90)
	await capture(out+"/05_pantera_golpe.png")
	await ticks(22)
	assert(f.flight_height==0 and f.pantera_picture.texture==f.PANTERA_IDLE)
	await capture(out+"/06_pantera_aterrizaje.png")
	# A second genuine windup, followed by retreat outside the locked lane.
	f.set_physics_process(false);f.configure_world_variant(f.PANTERA);f.position=Vector2(945,610);f.reset_physics_interpolation()
	hero.position=Vector2(820,560);hero.health=100;hero.hurt_left=0.;hero.reset_physics_interpolation()
	f.facing=-1.;f.set_physics_process(true);await ticks(18)
	assert(f.mode==f.CHARGE_READY)
	hero.position.x=720;hero.reset_physics_interpolation()
	while f.mode!=f.CHARGE:await physics_frame
	await ticks(16)
	assert(hero.health==100 and f.pantera_picture.texture==f.PANTERA_ATTACK and f.flight_height>0.)
	await capture(out+"/07_pantera_salto_evadido.png")
	while f.mode==f.CHARGE:await physics_frame
	assert(hero.health==100 and not f.charge_contact)
	print("Actual wave, run, warning, airborne claws, health 100 -> 90, landing, evasion 100/100.")
	quit()
