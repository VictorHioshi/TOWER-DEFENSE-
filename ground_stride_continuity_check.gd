extends SceneTree

var failed := false
var player: CharacterBody2D
var rig: Node2D

func _initialize() -> void:
	verify.call_deferred()

func require(ok: bool, why: String) -> void:
	if not ok and not failed:
		printerr("FAIL: ", why)
		failed = true

func ticks(count: int) -> void:
	for _i in count:
		await physics_frame

func verify() -> void:
	var scene := preload("res://training.tscn").instantiate()
	root.add_child(scene)
	player = scene.get_node("Alise")
	rig = player.get_node("Rig")
	var boss := scene.get_node("Golem") as Node2D
	boss.set_physics_process(false)
	boss.position.x = 2800.0
	await ticks(36)
	for form in [false, true]:
		for direction in [-1.0, 1.0]:
			player.position = Vector2(610.0, 560.0)
			player.velocity = Vector2.ZERO
			player.touch_axis = 0.0
			player.touch_attack = false
			player.weapon = 1
			await ticks(32)
			await case(direction, form)
	require(not failed, "ground artwork regression")
	if not failed:
		print("Continuous torso, measured planted walking feet, both facings, aimed gait, and preserved eight/twelve cels.")
	quit(1 if failed else 0)

func case(direction: float, fire: bool) -> void:
	var seen_walk := {}
	var seen_run := {}
	var last_half := -1
	var last_world := INF
	var peak_heel_error := 0.0
	var torso_step := 0.0
	var peak_slip := 0.0
	var last_torso := INF
	var count := 0
	var snap_count := 0
	var old_walk_cycles := 0.0
	var walk_cycles := 0.0
	var last_original_phase := 0.0
	var last_walk_phase := 0.0
	var tracked_walk := false
	for i in range(155):
		var speed := (0.50 + 0.055 * sin(i * 0.12)) if i < 86 else 1.0
		player.touch_axis = speed * direction
		player.touch_attack = fire
		await physics_frame
		if i < 8:
			continue
		var walking: bool = rig._is_walk_clip()
		var running: bool = rig._is_run_clip()
		if not walking and not running:
			last_half = -1
			continue
		var cell: int = rig.sprite_frame
		if walking:
			seen_walk[cell] = true
			if tracked_walk:
				old_walk_cycles += fposmod(rig.gait.phase - last_original_phase, 1.0)
				walk_cycles += fposmod(rig._walk_phase - last_walk_phase, 1.0)
			last_original_phase = rig.gait.phase
			last_walk_phase = rig._walk_phase
		else:
			seen_run[cell] = true
			require(cell == int(rig.gait.phase * rig.COUNTS.carrera), "running no longer follows its original phase")
		tracked_walk = walking
		# The same vertex map used by the shipped atlas draw: top body
		# moves continuously; at ankle height horizontal correction is zero.
		var neck: Vector2 = rig.gait_mesh_offset(Vector2(92.0, 45.0))
		var torso: float = rig._stance_shift + neck.x * rig.RUN_ART_SCALE
		if is_finite(last_torso):
			torso_step = maxf(torso_step, absf(torso-last_torso))
			snap_count += 1
		last_torso = torso
		require(rig.visual_facing == direction and rig.visible, "drawn gait facing does not match move direction")
		var half: int = rig._planted_walk_half if walking else -1
		if half < 0:
			last_half = -1
			continue
		var soles: Array = rig.WALK_AIM_SOLES if fire else rig.WALK_SOLES
		var ankle: Vector2 = rig.gait_mesh_offset(Vector2(90.0, float(soles[cell])))
		var contact: float = rig._walk_contact_x() + rig.walk_foot_offset() + ankle.x * rig.RUN_ART_SCALE
		var world: float = rig.to_global(Vector2(contact, 50.0)).x
		peak_heel_error = maxf(peak_heel_error, absf((float(soles[cell]) - 160.0 + ankle.y) * rig.RUN_ART_SCALE))
		if half == last_half:
			peak_slip = maxf(peak_slip, absf(world - last_world))
			count += 1
		last_half = half
		last_world = world
	require(seen_walk.size() == 8 and seen_run.size() == 12, "not all authored cels were displayed")
	require(walk_cycles > 1.0 and walk_cycles < old_walk_cycles * 0.85, "walk is not clearly slower than the old visual cadence")
	require(count > 25 and peak_slip < 0.10 and peak_heel_error < 0.12, "walking heel slides or floats")
	require(torso_step < 2.7 and snap_count > 100, "torso jumps horizontally during gait or at crossover")
	print("direction ",direction," fire ",fire," contacts ",count,", peak heel slip ",peak_slip,
		" px, peak torso step ",torso_step," px; ",seen_walk.size(),"/",seen_run.size()," walk/run cels; ",
		snappedf(100.0 * (1.0 - walk_cycles / maxf(old_walk_cycles, 0.001)), 0.1), "% fewer walking steps.")
