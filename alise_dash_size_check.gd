extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL: ", detail)
		failed = true

func ticks(count: int) -> void:
	for _i in count:
		await physics_frame

func solid_bounds(image: Image, region: Rect2i) -> Rect2i:
	var lo := region.size
	var hi := Vector2i.ZERO
	for y in region.size.y:
		for x in region.size.x:
			if image.get_pixelv(region.position + Vector2i(x, y)).a >= 150.0 / 255.0:
				lo = lo.min(Vector2i(x, y))
				hi = hi.max(Vector2i(x + 1, y + 1))
	return Rect2i(lo, hi - lo)

func verify() -> void:
	var stage: Node2D = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var motor = stage.get_node("Alise")
	var rig = motor.get_node("Rig")
	var skills = motor.get_node("CrimsonSkills")
	var boss := stage.get_node("Golem") as Node2D
	boss.set_physics_process(false)
	boss.position.x = 3200.0
	await ticks(30)
	var trace := {}
	for burst in [false, true]:
		var texture: Texture2D = rig.BURST_DASH if burst else rig.MOTION_ATLASES.dash
		var image := texture.get_image()
		var bounds: Array[Rect2i] = []
		for i in range(6):
			bounds.append(solid_bounds(image, Rect2i(rig.atlas_cel_rect(texture, i))))
		for direction in [1.0, -1.0]:
			motor.position = Vector2(600, 560)
			motor.velocity = Vector2.ZERO
			motor.touch_axis = 0.0
			skills.burst_left = 6.0 if burst else 0.0
			await ticks(26)
			var x0: float = motor.position.x
			motor.touch_axis = direction
			motor.touch_dash = true
			var all_cels := {}
			var telemetry := []
			var peak_crown := 0.0
			var peak_width := 0.0
			for _step in range(14):
				await physics_frame
				if rig.sprite_state != "dash":
					continue
				var frame: int = rig.sprite_frame
				var recipe: Dictionary = rig.burst_dash_echo() if burst else rig.base_dash_echo()
				var other: Dictionary = rig.base_dash_echo() if burst else rig.burst_dash_echo()
				check(rig.visual_facing == direction and signf(rig.global_transform.x.x) == direction,
					"dash and its recorded echo remain mirrored together")
				check(not recipe.is_empty() and other.is_empty() and recipe.texture == texture,
					"each form keeps its own atlas for body and afterimage")
				if recipe.is_empty():
					continue
				var source: Rect2 = recipe.source
				var dest: Rect2 = recipe.dest
				check(source == rig.atlas_cel_rect(texture, frame) and dest == rig.dash_visual_destination(),
					"afterimage shares the rendered source cel and fitted destination")
				var body := bounds[frame]
				var crest := dest.position.y + (float(body.position.y) / source.size.y) * dest.size.y
				var feet := dest.position.y + (float(body.end.y) / source.size.y) * dest.size.y
				var width := float(body.size.x) / source.size.x * dest.size.x
				var boot_plane := dest.position.y + 320.0 / source.size.y * dest.size.y
				check(absf(boot_plane - 50.0) < 0.01 and absf(feet - 50.0) < 1.5,
					"dash artwork keeps the original boot-plane anchor")
				if frame == 0:
					check(50.0 - crest > 83.0 and 50.0 - crest < 89.0, "loading crouch was enlarged or flattened")
				peak_crown = maxf(peak_crown, 50.0 - crest)
				peak_width = maxf(peak_width, width)
				all_cels[frame] = true
				telemetry.append([absf(float(motor.position.x) - x0), absf(motor.velocity.x), motor.dash_left, frame])
			check(all_cels.size() == 6, "all six original dash cels remain visible")
			check(peak_crown < 95.0 and peak_width < 111.0, "oversized dash body escaped the fit")
			if not trace.has(direction):
				trace[direction] = telemetry
			else:
				check(telemetry.size() == trace[direction].size(), "dash duration changed")
				for index in mini(telemetry.size(), trace[direction].size()):
					for key in range(4):
						check(is_equal_approx(telemetry[index][key], trace[direction][index][key]),
							"normal/Burst dash kinetics or playback timeline changed")
			print("Dash ", "Burst" if burst else "normal", " facing ", direction, ": ", all_cels.size(),
				" cels, crown ", snappedf(peak_crown, 0.1), " px, width ", snappedf(peak_width, 0.1), " px")
	if not failed:
		print("PASS: fitted dash size, stable boots, exact body/echo crop and mirrored dash kinetics")
	quit(1 if failed else 0)
