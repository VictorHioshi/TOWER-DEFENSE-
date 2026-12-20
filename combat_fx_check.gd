extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", message)

func ticks(count: int) -> void:
	for _i in count:
		await physics_frame

func spawn_shot(stage: Node2D, at: Vector2, kind: int) -> void:
	var shot = preload("res://training_shot.gd").new()
	shot.kind = kind
	stage.add_child(shot)
	shot.global_position = at

func verify() -> void:
	root.get_node("Progression").set("_crit_roll_for_test", 0.99)
	var stage: Node2D = load("res://training.tscn").instantiate()
	root.add_child(stage)
	await ticks(36)
	var alise = stage.get_node("Alise")
	var boss = stage.get_node("Golem")
	var fx = get_first_node_in_group(&"aod_combat_fx")
	if fx == null:
		expect(false, "Combat FX did not register in the scene.")
		quit(1)
		return
	var camera: Camera2D = alise.get_node("Camera2D")
	var camera_origin := camera.offset

	var initial_hp: int = boss.hp
	spawn_shot(stage, boss.global_position + Vector2(-120, -320), 2)
	await ticks(16)
	expect(fx.confirmed_hits == 0 and boss.hp == initial_hp, "A miss advanced hit effects or damage.")

	alise.touch_axis = -1.0
	await ticks(13)
	spawn_shot(stage, boss.global_position + Vector2(-54, -80), 2)
	await ticks(1)
	var frozen_at: Vector2 = alise.global_position
	var frozen_boss_at: Vector2 = boss.global_position
	var frozen_boss_clock: float = boss.clock
	await ticks(2)
	expect(fx.confirmed_hits == 1 and boss.hp == initial_hp - 28, "A real magnum hit must damage and trigger exactly once.")
	expect(fx.is_hitstopped() and alise.global_position.is_equal_approx(frozen_at), "A heavy hit did not briefly freeze player movement.")
	expect(boss.global_position.is_equal_approx(frozen_boss_at) and is_equal_approx(boss.clock, frozen_boss_clock), "The boss did not freeze during the heavy hit.")
	expect(fx.impacts.size() == 1 and not camera.offset.is_equal_approx(camera_origin), "Impact particles or shake were missing.")
	expect(is_equal_approx(Engine.time_scale, 1.0), "A local impact improperly changed global time scale.")
	await ticks(28)
	expect(not fx.is_hitstopped() and fx.impacts.is_empty(), "Hitstop or particles failed to expire.")
	expect(not alise.global_position.is_equal_approx(frozen_at) and camera.offset.is_equal_approx(camera_origin), "Motion or camera did not recover.")

	alise.touch_axis = 1.0
	alise.touch_dash = true
	await ticks(4)
	var motion = alise.get_node("HDVisual").motion_fx
	expect(alise.state == &"dash" and is_instance_valid(motion) and motion.active_counts().x > 0 and fx.trail.is_empty(), "An actual dash did not draw one HD trail owner.")
	await ticks(28)
	expect(motion.active_counts().x == 0 and fx.trail.is_empty(), "Dash trail did not fade after the dash.")
	expect(fx.confirmed_hits == 1, "Dash itself counted as an impact.")
	alise.receive_hit(20)
	alise.receive_hit(20)
	expect(fx.confirmed_hits == 2 and alise.health == 80, "Damage immunity did not suppress the rejected hit's effects.")
	print("Combat FX checks: projectile miss/hit; local freeze; camera/particle recovery; dash trail; damage immunity.")
	quit(1 if failed else 0)
