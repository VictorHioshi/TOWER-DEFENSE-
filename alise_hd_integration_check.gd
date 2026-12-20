extends SceneTree
var failed := false
var visited := {}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	if not ok:
		printerr("FAIL: ", msg)
		failed = true

func ticks(n: int, v: Node = null) -> void:
	for i in n:
		await physics_frame
		if is_instance_valid(v):
			visited[v.pose] = true

func run() -> void:
	root.get_node("Progression").set("_crit_roll_for_test", 0.99)
	var level = load("res://training.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Alise")
	var v = p.get_node("HDVisual")
	var boss = level.get_node("Golem")
	var kit = p.get_node("CrimsonSkills")
	boss.set_physics_process(false)
	await ticks(40)
	var ids := [&"correr", &"salto", &"doble_salto", &"dash", &"esquiva",
		&"ataque_pistola", &"ataque_pistola_b", &"muerte", &"habilidades_poses"]
	var fps := [14,10,12,16,14,14,14,10,8]
	if v.frames == null:
		check(false, "missing SpriteFrames pack")
		quit(1)
		return
	var full_pack := load("res://assets/alise/alise_hd_sprite_frames.tres") as SpriteFrames
	for i in ids.size():
		check(full_pack.get_frame_count(ids[i]) == 8 and full_pack.get_animation_speed(ids[i]) == fps[i], "atlas frame count/FPS for %s" % ids[i])
		var sample = full_pack.get_frame_texture(ids[i], 0)
		check(sample.atlas.get_image().has_mipmaps(), "no imported mipmaps for %s" % ids[i])
	check(not v.frames.has_animation(&"correr") and not v.frames.has_animation(&"dash"), "unused locomotion textures not pinned by active profile")
	check(not v.frames.get_animation_loop(&"muerte") and not v.frames.get_animation_loop(&"habilidades_poses"), "one-shot resources must not loop")
	for clip in [&"ataque_pistola", &"ataque_pistola_b"]:
		check(v._source_density(clip).y >= 1.49, "key clip ships higher-density source: %s" % clip)
	check(v.pose == v.Pose.IDLE and v.body.visible and not p.get_node("Rig").visible, "placeholder idle and one rendered body")
	check(is_equal_approx(v.body.offset.y, -v.frames.get_frame_texture(v.body.animation, v.body.frame).get_height() * 0.5) and v.body.position.y == 50.0, "fixed centered feet")

	p.touch_axis = 1.0
	await ticks(10)
	var rig = p.get_node("Rig")
	check(v.pose == v.Pose.RUN and rig.visible and not v.body.visible, "original grounded locomotion owns presentation")
	var run_frames := {}
	for _i in 39:
		await ticks(1)
		if rig.sprite_state == "carrera":
			run_frames[rig.sprite_frame] = true
	check(run_frames.size()==12 and is_equal_approx(p.velocity.x, p.SPRINT_SPEED), "all twelve original run cels at full pace")
	p.touch_jump = true
	await ticks(57, v)
	for state in [v.Pose.RISE, v.Pose.APEX, v.Pose.FALL]:
		check(visited.has(state), "jump omitted state %s" % state)
	p.touch_axis = 0.0
	await ticks(15)
	p.touch_jump = true
	await ticks(13)
	p.touch_jump = true
	await ticks(4)
	check(v.pose == v.Pose.DOUBLE_JUMP and rig.sprite_state == "doble_salto" and v.body.visible and v.body.animation == &"doble_salto" and not rig.visible and not p.air_jump, "accepted double jump activates the supplied clean art")
	await ticks(60)
	p.touch_dash = true
	await ticks(5)
	check(v.pose == v.Pose.DASH and v.motion_fx.active_counts().x > 0, "afterimages from new dash")
	await ticks(10)
	check(v.pose != v.Pose.DODGE and p.dash_left == 0.0, "no stationary dodge pose while still sliding")
	await ticks(20)

	p.facing = 1.0
	var start_shots: int = p.shot_count
	var hp: int = boss.hp
	boss.global_position.x = p.global_position.x + 190.0
	p.fire()
	var right: Vector2 = v.muzzle.position
	check(v.body.animation == &"ataque_pistola" and v.body.frame == 3, "first shot uses planted extension cel 04")
	await ticks(33)
	check(boss.hp == hp-12, "original swept damage")
	p.facing = -1.0
	p.fire()
	check(v.body.animation == &"ataque_pistola_b" and v.body.frame == 5, "alternate shot uses the upright extension")
	var reverse: float = v.muzzle.position.x
	v.begin_shot(0, 0, 0.24, 1, p.global_position)
	check(reverse < 0.0 and is_equal_approx(reverse, -v.muzzle.position.x) and right.x > 0.0, "true mirrored muzzle")
	check(p.shot_count == start_shots+2, "visual selection does not create extra rounds")
	await ticks(25)
	check(kit.try_cast(&"recarga"), "buff activation accepted")
	await ticks(3)
	check(v.pose == v.Pose.SKILL and v.body.animation == &"habilidades_referencia" and v.body.frame == 2 and kit.reload_left > 3.0,
		"reuse supplied loading pose and original active buff")
	await ticks(18)
	var pos: Vector2 = p.global_position
	p.receive_hit(20, pos + Vector2.RIGHT * 50)
	check(v.body.animation == &"golpe_recibido" and v.body.frame == 0 and v.body.material != null and p.health == 80,
		"hurt presentation and single damage")
	await ticks(58)
	p.receive_hit(900, pos + Vector2.RIGHT * 50)
	check(p.health==100 and p.position==Vector2(400,500) and v.death_sprite.visible,
		"death visual is independent of same-tick gameplay reset")
	await ticks(62)
	check(v.death_sprite.visible and v.death_sprite.frame == 7 and not v.death_sprite.is_playing(), "death holds final static cel")
	await ticks(28)
	check(not v.death_sprite.visible, "death fades and returns to pool")
	print("Alise HD: full asset pack preserved; original 12-cel gait plus restored jump and dash art; stationary HD muzzle and damage; skill pose, hurt and death.")
	quit(1 if failed else 0)
