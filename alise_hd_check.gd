extends SceneTree

var failed := false
var alise
var rig
var seen := {}

func _initialize() -> void:
	verify.call_deferred()

func record_for(frames: int, axis: float = 0.0) -> void:
	alise.touch_axis = axis
	for i in range(frames):
		await physics_frame
		var state: String = rig.sprite_state
		var frame: int = rig.sprite_frame
		if frame < 0 or frame >= rig.COUNTS[state]:
			failed = true
		seen[state] = true

func verify() -> void:
	var scene = load("res://training.tscn").instantiate()
	root.add_child(scene)
	alise = scene.get_node("Alise")
	rig = alise.get_node("Rig")
	for clip in rig.COUNTS:
		var atlas: Texture2D = rig.ANIME[clip]
		var expected := Vector2(352 * int(rig.COUNTS[clip]), 336)
		if atlas.get_size() != expected:
			printerr("Incorrect atlas size for ", clip, ": ", atlas.get_size(), " expected ", expected)
			failed = true
	await record_for(36)
	await record_for(26, 0.45)
	await record_for(26, 1.0)
	await record_for(14)
	alise.touch_jump = true
	await record_for(9)
	alise.touch_jump = true
	await record_for(9)
	alise.touch_dash = true
	await record_for(11, 1.0)
	await record_for(33)
	alise.touch_attack = true
	await record_for(6)
	await record_for(32)
	alise.touch_crouch = true
	await record_for(9)
	alise.touch_attack = true
	await record_for(6)
	alise.touch_crouch = false
	for expected_state in rig.COUNTS:
		if str(expected_state).ends_with("_ataque") and expected_state != "crouch_attack":
			continue # Simultaneous input is exercised in moving_attack_check.
		if not seen.has(expected_state):
			printerr("Did not reach ", expected_state)
			failed = true
	print("Alise HD: ", seen.keys(), " atlas and real controller states checked.")
	quit(1 if failed else 0)
