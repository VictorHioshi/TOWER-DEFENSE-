extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, detail: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",detail)

func ticks(count: int) -> void:
	for _i in range(count):
		await physics_frame

func verify() -> void:
	var scene := preload("res://training.tscn").instantiate()
	root.add_child(scene)
	var player = scene.get_node("Alise")
	var hd = player.get_node("HDVisual")
	var boss = scene.get_node("Golem")
	boss.set_physics_process(false)
	boss.position.x = 2600.0
	await ticks(40)
	expect(hd.get_node_or_null("AttackPoseBlend") == null, "no duplicate silhouette when entering the shot")
	var sole_uv := Vector2(0.32,0.98)
	var hair_uv := Vector2(0.21,0.37)
	var cloak_uv := Vector2(0.29,0.76)
	var chest_uv := Vector2(0.54,0.42)
	expect(hd.idle_motion(sole_uv,0.0).is_zero_approx() and hd.idle_motion(sole_uv,1.1).is_zero_approx(),
		"Idle motion does not lift a planted sole.")
	var hair: Vector2 = hd.idle_motion(hair_uv,1.1)-hd.idle_motion(hair_uv,0.0)
	var cape: Vector2 = hd.idle_motion(cloak_uv,1.1)-hd.idle_motion(cloak_uv,0.0)
	var breath: Vector2 = hd.idle_motion(chest_uv,1.1)-hd.idle_motion(chest_uv,0.0)
	expect(hair.length()>0.45 and cape.length()>0.45 and (hair-cape).length()>0.5 and breath.y < -0.35,
		"Idle chest, hair, and cape have separately readable motion.")
	expect(hd.skill_body_beat(&"ascuas",0.63).y < -2.0
		and hd.skill_body_beat(&"ejecucion",0.55).y > 2.0
		and hd.skill_body_beat(&"escudo",1.0).is_zero_approx(),
		"Ascuas rises, Ejecución drops, and Escudo settles without holding a displaced pose.")
	var first_rifle_peak := 0.0
	for facing: float in [1.0,-1.0]:
		for weapon: int in [0,1,2]:
			player.facing = facing
			player.weapon = weapon
			var start: Vector2 = player.position
			var shots: int = player.shot_count
			player.touch_attack = true
			await ticks(1)
			expect(player.shot_count == shots+1 and hd.stationary_canvas.visible, "actual shot enters standing presentation")
			await ticks(1)
			var size: Vector2 = hd.frames.get_frame_texture(hd.body.animation,hd.body.frame).get_size()
			var reach := Vector2(size.x*0.49*facing,-size.y*0.77)
			var chest := Vector2(0,-size.y*0.70)
			var sole := Vector2(-size.x*0.19*facing,-size.y*0.025)
			var base: Transform2D = hd.body.transform
			var kick: Vector2 = hd.standing_shot_point(reach,size)-(base*reach)
			var chest_kick: Vector2 = hd.standing_shot_point(chest,size)-(base*chest)
			expect(kick.x*facing < -4.0 and absf(kick.x)<9.0, "clearly visible bounded kick on every weapon and facing")
			expect(kick.length()>chest_kick.length()*2.0 and chest_kick.length()<3.0, "arm leads a small torso reaction")
			expect(hd.standing_shot_point(sole,size).is_equal_approx(base*sole), "feet do not move inside the mesh")
			expect(player.position.is_equal_approx(start), "real body stays planted")
			if weapon == 1 and facing > 0.0:
				first_rifle_peak=kick.length()
			if weapon == 2:
				expect(kick.length() > first_rifle_peak*1.4, "Magnum reacts more than a braced rifle")
			await ticks(37)
			expect(hd.stationary_canvas.visible and is_equal_approx(hd.body.self_modulate.a,0.0), "animation returns to the planted idle mesh")
	player.facing = 1.0
	player.weapon = 1
	var shots: int = player.shot_count
	for i in range(30):
		player.touch_attack = true
		await physics_frame
		expect(hd.stationary_canvas.visible, "rifle stays braced but pulses per round while held")
	expect(player.shot_count==shots+4, "rifle cadence retains original four shots in thirty ticks")
	player.touch_axis = 1.0
	await ticks(16)
	expect(not hd.stationary_canvas.visible and player.get_node("Rig").visible, "moving exits standing mesh and keeps gait")
	if not failed:
		print("Standing fire: visible shoulders/forearm kick by weapon, mirrored, feet planted, stable rifle cadence and moving exit.")
	quit(1 if failed else 0)
