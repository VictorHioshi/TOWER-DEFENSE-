extends SceneTree
const Hand = preload("res://alise_hand_weapon.gd")
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, text: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",text)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func tap(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 8
	event.position = at
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func verify() -> void:
	root.size = Vector2i(1280,720)
	var fx = root.get_node("VFXManager")
	fx.set_visual_profile("fast")
	var world := load("res://training.tscn").instantiate() as Node2D
	root.add_child(world)
	var p = world.get_node("Alise")
	var g = world.get_node("Golem")
	var ink = world.get_node("CrimsonArt")
	var kit = p.get_node("CrimsonSkills")
	var rig = p.get_node("Rig")
	g.position.x = 1950
	g.set_physics_process(false)
	await ticks(30)
	kit.meter = 100.0
	check(kit.try_cast(&"burst"),"real Burst activates under mobile profile")
	await ticks(55)
	var axes: Array = rig.mobile_hover_axes()
	var full_cols := PackedFloat32Array([0,67,106,142,176])
	var full_rows := PackedFloat32Array([0,36,58,73,94,168])
	for cuts in [rig.COMMAND_REST_CUTS,rig.HOVER_MOTION_CUTS,rig.COMMAND_JOINTS_MESH]:
		full_cols = Hand.cut_axis(full_cols,cuts,0)
		full_rows = Hand.cut_axis(full_rows,cuts,1)
	check(axes[0].size()*axes[1].size() <= 169 and axes[0].size()*axes[1].size() < full_cols.size()*full_rows.size()*0.50,
		"mobile hover retains joint boundaries in less than half the full grid")
	var tex: Texture2D = rig.BURST_COMMAND
	var region: Rect2 = rig.atlas_cel_rect(tex,0)
	var no_masks: Array[Rect2] = []
	var cache_a: Dictionary = rig._cached_lattice(axes[1],axes[0],region,tex.get_size(),false,false,no_masks)
	var count: int = rig._body_lattice_cache.size()
	var cache_b: Dictionary = rig._cached_lattice(axes[1],axes[0],region,tex.get_size(),false,false,no_masks)
	check(cache_a.uv==cache_b.uv and rig._body_lattice_cache.size()==count,"topology and UV buffers reused")
	var events := [0,0]
	kit.cannon_volley.connect(func(_a: Vector2,_b: Vector2,_d: float):
		events[0]+=1
		if not ink.motifs.is_empty() and ink.motifs.back().id == &"canon_tiro" and ink.motifs.back().time < 0.01:
			events[1]+=1)
	p.weapon = 2
	p.facing = 1.0
	var hud = world.get_node("HUD/Touch")
	var attack: Vector2 = hud.action_rect(&"ataque").get_center()
	hud.set_process(false) # No render-time repeat; held finger must be physics-owned.
	tap(attack,true)
	await ticks(6)
	check(p.touch_attack_held,"physical touch ownership persists without rendered frames")
	check(kit.dorsal_channel_active(),"first held shot opens the sustained channel")
	var age: float = kit.dorsal_shot_age
	kit.dorsal_shot_age = 1.8
	check(kit.dorsal_channel_active(),"damage cadence delay cannot blink held visuals")
	kit.dorsal_shot_age = age
	var opened: float = kit.dorsal_gesture_age()
	await ticks(86)
	check(kit.dorsal_channel_active() and kit.dorsal_gesture_age()>=opened and events[0]>=2 and events[1]<=1,
		"multiple real support volleys keep one continuous visual and one opening flash")
	var nozzle: Vector2 = kit.cannon_nozzle(0,1.0)
	kit.dorsal_contact = nozzle+Vector2(120,50)
	var pose: Transform2D = kit.cannon_draw_pose(0,1.0)
	check((pose*Vector2(kit.cannon_width(0)*0.48,0)).distance_to(nozzle)<0.01 and absf(pose.x.angle_to(kit.dorsal_contact-nozzle))<0.12,
		"support barrel tracks beam while preserving real nozzle")
	tap(attack,false)
	await ticks(18)
	check(not kit.dorsal_channel_active() and not p.touch_attack_held,"release extinguishes the beams and clears finger ownership")
	fx.set_visual_profile("hd")
	if not failed:
		print("Mobile Burst: cached joint mesh, guided continuous channel, actual support damage pulse cadence, and release.")
	quit(int(failed))
