extends SceneTree

var stage
var player
var rig
var skills
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func require(value: bool, message: String) -> void:
	if not value:
		printerr(message)
		failed = true

func dash_sample() -> Dictionary:
	player.touch_dash = true
	for i in range(2):
		await physics_frame
	var born := {"speed": absf(player.velocity.x), "left": player.dash_left, "echo": rig.burst_dash_echo(), "atlas": rig.body_atlas_for("dash")}
	return born

func verify() -> void:
	stage = load("res://training.tscn").instantiate()
	root.add_child(stage)
	player = stage.get_node("Alise")
	rig = player.get_node("Rig")
	skills = player.get_node("CrimsonSkills")
	stage.get_node("Golem").set_physics_process(false)
	stage.get_node("Golem").global_position.x = 1500.0
	for i in range(42):
		await physics_frame
	var standard: Dictionary = await dash_sample()
	require(standard.left > 0.0 and standard.echo.is_empty(), "Ordinary dash unexpectedly has an echo.")
	for i in range(34):
		await physics_frame
	require(rig.body_atlas_for("idle") == rig.ANIME.idle, "Base idle was replaced outside Burst.")
	skills.meter = 100.0
	require(skills.try_cast(&"burst"), "Burst did not activate.")
	for i in range(4):
		await physics_frame
	require(rig.body_atlas_for("idle") == rig.HOVER_CELS, "Burst did not switch idle appearance.")
	player.touch_axis = -1.0
	for i in range(17):
		await physics_frame
	require(rig.body_atlas_for("carrera") == rig.HOVER_CELS and rig.visual_facing < 0.0, "Running must keep the Burst color when mirrored.")
	player.touch_axis = 0.0
	for i in range(14):
		await physics_frame
	var crimson: Dictionary = await dash_sample()
	var fx: Dictionary = crimson.echo
	require(crimson.atlas == rig.BURST_DASH and not fx.is_empty(), "Crimson normal dash must use its own art and echo.")
	require(is_equal_approx(standard.speed, crimson.speed) and is_equal_approx(standard.left, crimson.left), "Cosmetics changed ordinary dash physics.")
	require(is_zero_approx(skills.cooldown_left(&"embestida")), "Normal dash consumed the special ability.")
	require(fx.get("texture") == rig.BURST_DASH, "Afterimage does not use new artwork.")
	require(rig.BURST_DASH.get_size() == Vector2(2112,336), "Burst dash atlas has wrong resolution.")
	require(rig.BURST_IDLE.get_size() == Vector2(1408,336), "Burst idle atlas has wrong resolution.")
	skills.burst_left = 0.02
	for i in range(16):
		await physics_frame
	require(not rig.is_burst_form and rig.material == null and rig.body_atlas_for("dash") == rig.ANIME.dash, "Burst skin lingered after expiration.")
	print("Burst form: HD idle and dash, palette in motion and mirrored, shared echo, equal dash physics, separate Embestida, base appearance at expiry.")
	quit(1 if failed else 0)
