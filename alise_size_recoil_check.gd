extends SceneTree
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, msg: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",msg)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func alpha_metrics(im: Image) -> Vector4:
	var low := im.get_height()
	var high := 0
	var feet_left := im.get_width()
	var feet_right := 0
	for y in im.get_height():
		for x in im.get_width():
			if im.get_pixel(x,y).a >= 0.50:
				low = mini(low,y)
				high = maxi(high,y+1)
				if y >= im.get_height()-29:
					feet_left = mini(feet_left,x)
					feet_right = maxi(feet_right,x+1)
	return Vector4(low,high,feet_left,feet_right)

func pose_metrics(v: Node) -> Vector3:
	var atlas: AtlasTexture = v.frames.get_frame_texture(v.body.animation,v.body.frame)
	var rect := Rect2i(atlas.region)
	var a := alpha_metrics(atlas.atlas.get_image().get_region(rect))
	var x_axis: float = -1.0 if v.body.flip_h else 1.0
	var boot_x: float = v.body.position.x + ((a.z+a.w)*0.5-float(rect.size.x)*0.5)*v.body.scale.x*x_axis
	var y_floor: float = v.body.position.y - (float(rect.size.y)-a.y)*v.body.scale.y
	var tall: float = (a.y-a.x)*v.body.scale.y
	return Vector3(boot_x, y_floor, tall)

func verify() -> void:
	var stage: Node2D = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var p = stage.get_node("Alise")
	var b = stage.get_node("Golem")
	var r = p.get_node("Rig")
	var v = p.get_node("HDVisual")
	b.set_physics_process(false)
	b.position.x = 1900.0
	await ticks(38)
	var idle := pose_metrics(v)
	var wtex: Texture2D = r.body_atlas_for("caminata")
	var runtex: Texture2D = r.body_atlas_for("carrera")
	var wa := alpha_metrics(wtex.get_image().get_region(Rect2i(r.atlas_cel_rect(wtex,0))))
	var ra := alpha_metrics(runtex.get_image().get_region(Rect2i(r.atlas_cel_rect(runtex,0))))
	var walk_h: float = (wa.y-wa.x)*r.RUN_ART_SCALE*.5
	var run_h: float = (ra.y-ra.x)*r.RUN_ART_SCALE*.5
	expect(absf(idle.z-walk_h)<1.4 and absf(idle.z-run_h)<1.6, "shipped scene has a shared upright height at the start of a stride")
	expect(r._ground_clip(0.64,false)=="caminata" and r._ground_clip(0.66,false)=="caminata"
		and r._ground_clip(0.71,false)=="carrera" and r._ground_clip(0.64,true)=="carrera_ataque"
		and r._ground_clip(0.58,false)=="caminata", "analog crossover does not flicker between strides")
	var original_x: float = p.position.x
	var camera: Camera2D = p.get_node("Camera2D")
	var original_cam := camera.offset
	var shots: int = p.shot_count
	p.facing = 1.0
	p.fire()
	var shot_a := pose_metrics(v)
	var a_first: int = v.body.frame
	await ticks(7)
	expect(v.body.frame != a_first and is_zero_approx(v.body.skew) and absf(pose_metrics(v).x) < 0.3, "first pistol advances to a planted recovery without moving the torso")
	await ticks(12)
	p.facing = -1.0
	p.fire()
	var shot_b := pose_metrics(v)
	var b_first: int = v.body.frame
	await ticks(7)
	expect(is_zero_approx(v.body.skew) and absf(pose_metrics(v).x) < 0.3, "alternate pistol stays planted without whole-body recoil")
	expect(a_first==3 and b_first==5 and absf(shot_a.z-shot_b.z)<1.5 and absf(shot_a.z-idle.z)<1.5, "no standing height bounce between two real shots")
	expect(absf(shot_a.x)<0.1 and absf(shot_b.x)<0.1 and absf(shot_a.y-shot_b.y)<0.35, "stable mid-feet in both directions")
	expect(camera.offset.is_equal_approx(original_cam) and is_equal_approx(p.position.x,original_x) and p.shot_count==shots+2,
		"base fire doesn't shove body or camera, accepted count unchanged")
	for kind in 3:
		r.shot_visual_weapon=kind
		var muzzle := Vector2(144.0,65.0)
		var kick: Vector2 = r._weapon_recoil_at(muzzle,1.0,94.0)
		expect(kick.length()<=2.0 and kick.length()>0.5 and r._weapon_recoil_at(Vector2(62,51),1.0,94.0)==Vector2.ZERO,
			"forearm recoil stays below 2 source px and doesn't propagate to face")
	print("Height idle/walk/run [%.2f, %.2f, %.2f]; both upright pistol silhouettes [%.2f, %.2f]; planted boot and camera tests." % [idle.z,walk_h,run_h,shot_a.z,shot_b.z])
	quit(1 if failed else 0)
