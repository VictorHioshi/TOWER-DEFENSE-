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
		var frame_count: int = rig.COUNTS[clip]
		var expected := Vector2(2112, 672) if frame_count == 12 else Vector2(352 * frame_count, 336)
		if atlas.get_size() != expected or atlas.get_width() > 4096:
			printerr("Incorrect or oversized atlas for ", clip, ": ", atlas.get_size(), " expected ", expected)
			failed = true
		var last: Rect2 = rig.atlas_cel_rect(atlas, frame_count - 1)
		var selected_area := Rect2(Vector2.ZERO, atlas.get_size())
		if last.size != Vector2(352,336) or not selected_area.encloses(last):
			printerr("Incorrect source rectangle for ", clip, ".")
			failed = true
		if frame_count == 12:
			var first_in_row_2: Rect2 = rig.atlas_cel_rect(atlas, 6)
			if first_in_row_2.position != Vector2(0,336) or last.position != Vector2(1760,336):
				printerr("Incorrect row-major order for ", clip, ".")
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
