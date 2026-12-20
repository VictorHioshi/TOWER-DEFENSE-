extends SceneTree

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", message)

func ticks(n: int) -> void:
	for _i in range(n):
		await physics_frame

func verify() -> void:
	var stage: Node = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var player = stage.get_node("Alise")
	var kit = player.get_node("CrimsonSkills")
	var ink = stage.get_node("CrimsonArt")
	var boss = stage.get_node("Golem")
	boss.set_physics_process(false)
	var pool_ids := {}
	for particle in ink.particle_pool:
		pool_ids[particle.get_instance_id()] = true
	expect(pool_ids.size() == ink.MAX_PARTICLES, "Crimson particles must be allocated before combat.")
	await ticks(36)
	boss.global_position.x = player.global_position.x + 230.0
	player.fire()
	expect(is_zero_approx(ink.cannon_kick()), "Normal shot outside Burst moved the phantom cannons.")
	player.touch_dash = true
	await ticks(5)
	expect(player.state == &"dash" and ink.dash_wake.is_empty(), "An ordinary dash outside Burst gained a comet trail.")
	await ticks(20)
	# A shot has a known origin; move existing shells away to keep the following
	# Retícula test independent of projectile collision timing.
	for node in stage.get_children():
		if node.get_script() == preload("res://training_shot.gd"):
			node.queue_free()
	await ticks(1)
	boss.global_position.x = player.global_position.x + 230.0
	expect(kit.try_cast(&"reticula"), "Could not start the reticle lock.")
	await ticks(10)
	expect(ink.motifs.back().id == &"reticula", "Lock emitted a fake hit before firing.")
	await ticks(9)
	expect(ink.particles.size() >= 10 and ink.motifs.back().id == &"reticula_tiro" and ink.motifs.back().hit, "First confirmed round lacked ignition and impact.")
	await ticks(30)
	expect(kit.try_cast(&"ascuas"), "Ascuas could not cast in the live scene.")
	var ash: Dictionary = ink.motifs.back()
	expect(ash.id == &"ascuas" and ash.active_pulses == 0, "Ascuas particles started before the warning.")
	await ticks(66)
	expect(ash.active_pulses == 4, "Ascuas did not emit four impact beats.")
	await ticks(8)
	var at: Vector2 = player.global_position
	for _i in range(48):
		ink._effect(&"danza", at, at, 1.0)
	expect(ink.particles.size() == ink.MAX_PARTICLES and ink.particle_pool.is_empty(),
		"The reusable particle budget was not bounded exactly.")
	for particle in ink.particles:
		expect(pool_ids.has(particle.get_instance_id()), "Repeated casts allocated a fresh particle.")
	expect(ink.BURN_MARK.get_size() == Vector2(96,52), "The shared burn texture is missing.")
	expect(ink.motifs.size() == ink.MAX_MOTIFS, "Transient motifs exceeded their bounded queue.")
	kit.meter = 100.0
	expect(kit.try_cast(&"burst") and is_zero_approx(ink.entry), "Burst appeared with no charge phase.")
	var burst: Dictionary = ink.motifs.back()
	await ticks(8)
	expect(burst.active_pulses == 0 and is_zero_approx(ink.entry), "Cannon aura appeared before Burst release.")
	await ticks(29)
	expect(burst.active_pulses == 1 and ink.entry > 0.85, "Burst release did not become the persistent aura.")
	var lift: Variant = player.get_node("Rig").get("burst_hover_offset")
	expect(lift != null and float(lift) >= 8.0 and absf(float(lift)-ink.hover_lift) < 2.0,
		"Character-bound Burst FX were not following the levitating body.")
	var last_width := 0.0
	var last_height := 0.0
	var form_at: int = ink.cannon_generation
	for form in range(3):
		if form > 0:
			player.switch_weapon()
		await ticks(2)
		expect(kit.cannon_form() == form and ink.drawn_cannon_form == form,
			"Floating pair didn't follow the real weapon switch.")
		if form > 0:
			expect(ink.cannon_generation == form_at + form and ink.morph_age < ink.MORPH_TIME,
				"Switching during Burst didn't light a new pair.")
			expect(not is_equal_approx(kit.cannon_width(0), last_width)
				and not is_equal_approx(kit.cannon_height(0), last_height),
				"Floating weapon variants must have distinct proportions.")
		last_width = kit.cannon_width(0)
		last_height = kit.cannon_height(0)
		var texture: Texture2D = ink.CANNONS[form]
		expect(texture.get_width() > 100 and texture.get_height() > 50, "Burst weapon texture didn't import.")
		for direction in [1.0, -1.0]:
			player.facing = direction
			var first: Vector2 = kit.cannon_nozzle(0, direction)
			var second: Vector2 = kit.cannon_nozzle(1, direction)
			player.fire()
			var volley: Dictionary = ink.motifs.back()
			var first_at: Vector2 = volley.from
			var second_at: Vector2 = volley.to
			expect(volley.id == &"canon_tiro" and first_at.is_equal_approx(ink.to_local(first))
				and second_at.is_equal_approx(ink.to_local(second)), "A Burst shooting flash did not originate at each shared nozzle.")
			expect(is_equal_approx(ink.cannon_kick(), 1.0), "An accepted volley did not kick the drawn cannon bodies.")
			await ticks(15)
			expect(is_zero_approx(ink.cannon_kick()), "Cannon recoil persisted after its short visual window.")
	for direction in [1.0, -1.0]:
		player.facing = direction
		player.touch_dash = true
		await ticks(6)
		expect(player.state == &"dash" and not ink.dash_wake.is_empty(), "An ordinary Burst dash did not leave a trail.")
		if not ink.dash_wake.is_empty():
			var wake: Dictionary = ink.dash_wake.back()
			expect(wake.dir == direction and wake.pose.x.x * direction > 0.0,
				"The wake was recorded in the wrong direction.")
			var echo: Dictionary = wake.echo
			expect(not echo.is_empty() and echo.texture.resource_path.ends_with("alise_burst_dash_strip.png"),
				"The afterimage did not capture the transformed dash body.")
			var old_at: Vector2 = wake.at
			await ticks(5)
			expect(wake.at == old_at and wake.at.distance_to(player.global_position) > 25.0,
				"The wake followed Alise instead of staying at her old world position.")
		expect(ink.dash_wake.size() <= ink.DASH_WAKE_LIMIT, "The wake queue was not bounded.")
		await ticks(35)
		expect(ink.dash_wake.is_empty(), "Ordinary Burst dash wake did not expire.")
	expect(kit.try_cast(&"embestida"), "Embestida could not start.")
	await ticks(5)
	expect(player.state == &"dash" and ink.skill_dash and ink.dash_wake.is_empty(),
		"Embestida incorrectly used the ordinary Burst dash wake.")
	var raised_special := false
	for fx in ink.motifs:
		if fx.id == &"embestida":
			var special_lift: float = fx.get("lift", 0.0)
			raised_special = special_lift >= 23.0 and special_lift <= 36.0
	expect(raised_special, "The separate Embestida ribbon must follow the lifted body.")
	expect(kit.try_cast(&"escudo"), "Shield did not open.")
	var shield_center: Vector2 = player.global_position
	expect(kit.absorb_hit(shield_center+Vector2(-140,-12)), "Shield did not absorb a hit from the left.")
	expect(not kit.absorb_hit(shield_center+Vector2(140,-12)), "The same shield absorbed twice.")
	await ticks(3)
	var breaks := 0
	var shattered_at: Vector2 = Vector2.INF
	for fx in ink.motifs:
		if fx.id == &"escudo_impact":
			breaks += 1
			shattered_at = fx.to
			expect(fx.dir == -1.0 and ink.to_global(shattered_at).x < shield_center.x-40.0,
				"Shield shatter did not start at the struck side of the shell.")
	expect(breaks == 1 and shattered_at.is_finite(), "Shield did not leave one world-anchored break motif.")
	for fx in ink.motifs:
		if fx.id == &"escudo_impact":
			var anchor: Vector2 = fx.to
			player.global_position.x += 24.0
			await ticks(6)
			expect(fx.to == anchor, "The broken shield moved with Alise.")
	kit.burst_left = 0.0
	await ticks(80)
	expect(ink.motifs.is_empty() and ink.particles.is_empty() and is_zero_approx(ink.entry) and is_zero_approx(ink.cannon_kick()) and is_zero_approx(ink.hover_lift),
		"Canceled Burst or rapid casts left stale particles or elevated effects.")
	# A live shell renders for more than a frame, then a natural expiration is
	# distinct from the impact shatter tested above.
	await ticks(620)
	expect(kit.try_cast(&"escudo"), "Could not open the shield for sustained shell rendering.")
	await ticks(30)
	expect(kit.shield_left > 0.0 and ink.previous_shield > 0.0, "The sustained shell ended early.")
	await ticks(245)
	expect(is_zero_approx(kit.shield_left) and ink.motifs.is_empty(), "Expiring the shield left lingering shell or break visuals.")
	expect(kit.try_cast(&"recarga"), "Could not start the reload seal.")
	var seal: Dictionary = ink.motifs.back()
	expect(seal.id == &"recarga" and seal.time <= 0.001, "The reload seal did not start on cast.")
	await ticks(12)
	expect(kit.try_cast(&"ejecucion"), "Could not start Execution.")
	var fracture: Dictionary = ink.motifs.back()
	await ticks(8)
	expect(fracture.id == &"ejecucion" and fracture.active_pulses == 0, "Execution showed impact during the warning.")
	await ticks(24)
	expect(fracture.active_pulses == 1, "Execution did not show its single impact after the warning.")
	await ticks(220)
	expect(ink.motifs.is_empty() and ink.particles.is_empty(), "Reload seal or Execution fracture did not clear.")
	print("Crimson art: staggered impact beats, distinct charge/release, 3 reactive silhouettes, aligned left/right nozzles, recoil decay, bounded world-space Burst dash wake, distinct Embestida, sustained shield and anchored shatter, full cleanup.")
	quit(1 if failed else 0)
