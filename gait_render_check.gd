extends SceneTree

const STEP := 1.0 / 60.0
const CASES := [[0.42, false], [-0.42, false], [1.0, false], [-1.0, false], [1.0, true], [-1.0, true]]
var stage: Node
var player
var rig
var frames := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	stage = load("res://training.tscn").instantiate()
	root.add_child(stage)
	player = stage.get_node("Alise")
	rig = player.get_node("Rig")
	for i in range(36):
		await physics_frame
	for values in CASES:
		await run_case(float(values[0]), bool(values[1]))
	print("render-path checks: %d cases, %d failures" % [CASES.size(), failures])
	quit(1 if failures else 0)

func run_case(axis: float, firing: bool) -> void:
	player.global_position.x = 640
	player.velocity.x = 0
	var max_slide := 0.0
	var max_ground_error := 0.0
	var checks := 0
	var start_shots: int = player.shot_count
	var last := [Vector2.INF, Vector2.INF]
	var was_planted := [false, false]
	for frame in range(64):
		player.touch_axis = axis
		player.touch_attack = firing
		await physics_frame
		if frame < 14: continue
		if not rig.walk_active or rig.visual_facing != signf(axis):
			failures += 1
			break
		for i in range(2):
			var offset := 0.5 * i
			var at := fposmod(rig.gait.phase + offset, 1.0)
			var planted: bool = at < rig.gait.stance_ratio
			var hip := Vector2(6.0 if i == 0 else -6.0, 8.0)
			var local: Vector2 = rig.foot_at(hip, rig.pose[2*i], rig.pose[2*i+1], rig.phase+offset*TAU)
			if local.distance_to(hip) > 47.05:
				failures += 1
			var world: Vector2 = rig.to_global(local + Vector2(0.0, rig.crouch + rig.run_bob))
			if planted:
				max_ground_error = maxf(max_ground_error, absf(world.y + 3.0 - 610.0))
				if was_planted[i]:
					max_slide = maxf(max_slide, absf(world.x-last[i].x))
					checks += 1
			last[i] = world
			was_planted[i] = planted
	var shots: int = player.shot_count - start_shots
	print("axis=%+.2f fire=%s stance samples=%d slip=%.4fpx floor=%.4fpx shots=%d stride=%.1fpx" % [axis, firing, checks, max_slide, max_ground_error, shots, rig.gait.stride_px])
	if max_slide > 0.05 or max_ground_error > 0.15 or checks < 10 or (firing and shots < 3):
		failures += 1
