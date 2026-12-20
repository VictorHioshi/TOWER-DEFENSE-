extends SceneTree
## Exercises the actual projectile, VFX label, shield order and Burst math.

var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", message)

func ticks(n: int) -> void:
	for _i in range(n):
		await physics_frame

func verify() -> void:
	var progression = root.get_node("Progression")
	var stage := preload("res://training.tscn").instantiate()
	root.add_child(stage)
	var alise = stage.get_node("Alise")
	var boss = stage.get_node("Golem")
	var kit = alise.get_node("CrimsonSkills")
	var vfx = root.get_node("VFXManager")
	boss.set_physics_process(false)
	await ticks(42)
	boss.position.x = alise.position.x + 125.0
	var original: int = boss.hp
	progression.set("_crit_roll_for_test", 0.099)
	alise.fire()
	await ticks(13)
	check(boss.hp == original - 17, "ordinary pistol: 12 × 1.40, rounded once")
	var critical_label := false
	for item in vfx._numbers:
		if item.age >= 0.0 and item.label.text == "17!":
			critical_label = true
	check(critical_label, "critical hit is visibly distinct in the existing number pool")
	await ticks(45)
	progression.set("_crit_roll_for_test", 0.10)
	boss.hp = original
	alise.fire()
	await ticks(12)
	check(boss.hp == original - 12, "strict 10% boundary does not crit")
	await ticks(45)

	kit.meter = 100.0
	check(kit.try_cast(&"burst"), "activate real Burst")
	kit.shield_left = 3.0
	alise.hurt_left = 0.0
	alise.receive_hit(40)
	check(alise.health == 100 and is_zero_approx(kit.shield_left), "shield takes precedence over class defense")
	alise.receive_hit(40)
	var defended: int = progression.incoming_damage(40, true)
	check(defended < 40 and alise.health == 100 - defended, "unguarded incoming damage uses class defense only during Burst")
	kit.burst_left = 0.0
	alise.hurt_left = 0.0
	alise.receive_hit(10)
	check(alise.health == 90 - defended, "class Burst defense ends immediately")

	await ticks(45)
	kit.burst_left = 1.0
	progression.set("_crit_roll_for_test", 0.99)
	boss.hp = original
	alise.fire()
	kit.burst_left = 0.0
	await ticks(16)
	var burst_hit: int = progression.outgoing_damage(12, &"physical", true, false)
	var support_hit: int = progression.outgoing_damage(3, &"physical", true, false)
	check(burst_hit > 12 and boss.hp == original - burst_hit - 2 * support_hit,
		"live normal and support shots keep Burst damage after launch")
	print("Progression combat: class modifier, 10% critical threshold, actual pooled cue, Burst snapshot, shield and defense.")
	quit(1 if failed else 0)
