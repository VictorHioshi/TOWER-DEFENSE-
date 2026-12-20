extends SceneTree

var player
var rig
var hd
var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: Node = load("res://training.tscn").instantiate()
	root.add_child(scene)
	player = scene.get_node("Alise")
	rig = player.get_node("Rig")
	hd = player.get_node_or_null("HDVisual")
	var boss := get_first_node_in_group(&"training_boss")
	boss.set_physics_process(false)
	boss.position.x = 3200.0
	for i in range(36):
		await physics_frame
	for a in [0.45, -0.45, 1.0, -1.0]:
		await moving(float(a))
	player.touch_axis = 0
	for i in range(20):
		await physics_frame
	player.touch_jump = true
	player.touch_attack = true
	var air := {}
	var previous_age := 0.0
	var jump_ages_in_order := true
	for i in range(35):
		player.touch_attack = true
		if i == 13:
			player.touch_jump = true
			previous_age = 0.0
		await physics_frame
		if rig.sprite_state in ["salto_ataque", "doble_salto_ataque"]:
			_assert_visible_moving_sprite()
			air[rig.sprite_state] = int(air.get(rig.sprite_state, 0)) + 1
			if rig.air_motion_age + 0.001 < previous_age:
				jump_ages_in_order = false
			previous_age = rig.air_motion_age
	print("Aerial fire kept: ", air, "; each jump continued through shots: ", jump_ages_in_order)
	failed = failed or not air.has("salto_ataque") or not air.has("doble_salto_ataque") or not jump_ages_in_order
	quit(1 if failed else 0)

func moving(axis: float) -> void:
	player.global_position.x = 640.0
	player.velocity.x = 0.0
	player.weapon = 1
	player.attack_left = 0.0
	player.touch_axis = axis
	var expected := "carrera_ataque" if absf(axis) > 0.7 else "caminata_ataque"
	var frames := {}
	var got := 0
	var prior_x := 0.0
	var prior_phase := -1.0
	var prior_contact := false
	var max_slip := 0.0
	var contacts := 0
	var first_shot: int = player.shot_count
	for i in range(44):
		player.touch_attack = true
		await physics_frame
		if i < 9 or rig.sprite_state != expected:
			continue
		_assert_visible_moving_sprite()
		got += 1
		var frame: int = rig.sprite_frame
		frames[frame] = true
		if expected == "carrera_ataque":
			var half_phase := fposmod(rig.gait.phase, 0.5)
			var stance: bool = frame % rig.RUN_HALF_CELS < rig.RUN_SUPPORT_CELS
			var contact: float = rig.run_foot_offset() + (rig.RUN_AIM_CONTACT_X[frame] - 88.0) * rig.RUN_ART_SCALE
			var x: float = rig.to_global(Vector2(contact, 50.0)).x
			if prior_contact and stance and half_phase > prior_phase and is_equal_approx(absf(player.velocity.x), player.SPRINT_SPEED):
				max_slip = maxf(max_slip, absf(x - prior_x))
				contacts += 1
			prior_x = x
			prior_contact = stance
			prior_phase = half_phase
	var shots: int = player.shot_count - first_shot
	failed = failed or got < 20 or frames.size() < 5 or shots < 4 or rig.visual_facing != signf(axis)
	if expected == "carrera_ataque":
		failed = failed or contacts < 10 or max_slip > 0.12
	print(expected, " ", axis, ": ", frames.size(), " leg poses, ", shots, " shots, ", contacts, " planted pairs, ", max_slip, " px drift")

func _assert_visible_moving_sprite() -> void:
	if not rig.visible or (is_instance_valid(hd) and hd.body.visible):
		if not failed:
			printerr("FAIL: stationary HD sprite hides the moving legs.")
		failed = true
