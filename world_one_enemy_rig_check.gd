extends SceneTree
const WORLD := preload("res://world_one_campaign.tscn")
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	var save = root.get_node_or_null("Progression")
	if save:
		save.load_from("")
	var world := WORLD.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	var hero = world.alise
	hero.set_physics_process(false)
	hero.position = Vector2(910.0,559.0)
	for item: Dictionary in world.live_foes:
		item.node.set_physics_process(false)
		item.node.hp = 0
	world.live_foes.clear()
	world._spawn_foe({"x":1260.0,"variant":0,"hp":350})
	var foe = world.live_foes[0].node
	await _ticks(8)
	var pose_a: Vector4 = foe.key_material.get_shader_parameter("grounded_pose")
	await _ticks(9)
	var pose_b: Vector4 = foe.key_material.get_shader_parameter("grounded_pose")
	ok(foe.picture is MeshInstance2D and foe.picture.mesh.get_surface_count() == 1,"one actual textured skin mesh, not a static Sprite2D")
	ok(pose_a.distance_to(pose_b)>0.15 and absf(pose_b.x-pose_b.y)>0.12,"actual pursuing walk sends distinct independent leg poses")
	foe.set_physics_process(false)
	foe.position.x = hero.position.x+55.0
	foe.configure_world_variant(0)
	hero.is_crouching = true
	hero.health = 100
	hero.hurt_left = 0.0
	foe.set_physics_process(true)
	await _ticks(10)
	ok(foe.attack_style==foe.LOW_SWEEP and foe.forecast_progress()>=0.0 and hero.health==100,"lancer reads crouch, telegraphs low sweep before damage")
	var thrust_cock: Vector4 = foe.grounded_pose()
	await _ticks(38)
	ok(hero.health==91 and foe.mode==foe.SLAM_RECOVER and foe.grounded_pose().z>thrust_cock.z+0.18,
		"lancer's weapon shifts independently and actual low sweep resolves once")
	hero.is_crouching = false
	hero.health = 100
	hero.hurt_left = 0.0
	foe.configure_world_variant(2,500)
	await _ticks(8)
	ok(foe.attack_style==foe.SHIELD_BASH and foe.mode==foe.SLAM_READY and foe.grounded_pose().w>0.0,
		"armored close-range decision braces off-hand for short bash, not the lancer motion")
	await _ticks(31)
	ok(hero.health==90 and foe.mode==foe.SLAM_RECOVER and not foe.armor_protecting(),"armored bash resolves and recovery opens armor")
	hero.health = 100
	hero.hurt_left = 0.0
	foe.configure_world_variant(1,350)
	foe.charge_cooldown = 0.0
	await _ticks(8)
	ok(foe.air_press and foe.forecast_progress()>=0.0 and hero.health==100 and foe.world_variant==foe.GRYPHON,
		"gryphon chooses a readable local gust instead of an overshooting dive")
	var tucked: Vector4 = foe.flight_pose()
	await _ticks(23)
	ok(hero.health==93 and foe.gust_resolved and tucked.distance_to(foe.flight_pose())>0.10,
		"real gryphon gust hits after readied wings and resolves only once")
	await _ticks(8)
	ok(hero.health==93,"gust does not repeat damage per frame")
	print("Enemy rig: actual walk joints, reactive sweep, close armor bash, wing-driven radial gust and unchanged world scene.")
	quit(1 if failed else 0)

func ok(condition: bool,note: String) -> void:
	if not condition:
		failed = true
		printerr("FAIL: "+note)

func _ticks(n: int) -> void:
	for _i in n:
		await physics_frame
