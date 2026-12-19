extends SceneTree
var failed := false
func _initialize() -> void:
	verify.call_deferred()

func expect(ok: bool, msg: String) -> void:
	if not ok:
		printerr("FAIL: ", msg)
		failed = true

func clear_scenario(p: Node2D, b: Node2D, from_x: float, player_x: float, ground: bool) -> void:
	b.hp = 439
	b.mode = b.PURSUE
	b.clock = 0.0
	b.charge_cooldown = 0.0
	b.global_position = Vector2(from_x, 610)
	p.health = 100
	p.hurt_left = 0.0
	p.dash_left = 0.0
	p.global_position = Vector2(player_x, 560 if ground else 502)
	if is_instance_valid(p.combat_fx):
		p.combat_fx.hitstop_left = 0.0

func verify() -> void:
	var stage: Node2D = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var p = stage.get_node("Alise")
	var b = stage.get_node("Golem")
	p.set_physics_process(false)
	b.set_physics_process(false)
	await process_frame
	clear_scenario(p,b,560,860,true)
	b.hp = 600
	b._physics_process(0.01)
	expect(b.mode == b.PURSUE, "opening fight remains familiar; no charge at full HP")
	clear_scenario(p,b,560,860,true)
	b._physics_process(0.01)
	expect(b.mode == b.CHARGE_READY and "SALTA" in b.boss_label.text and p.health == 100,
		"directional attack is announced before movement or damage")
	var locked: float = b.charge_finish
	p.position.x = 1050.0
	b._physics_process(b.CHARGE_WINDUP_SECONDS - 0.02)
	expect(b.mode == b.CHARGE_READY and p.health == 100 and b.charge_finish == locked and b.position.x == 560.0,
		"warned route locks and no early damage")
	p.position.x = 860.0
	b._physics_process(0.03)
	expect(b.mode == b.CHARGE and p.health == 100, "danger begins only after visible anticipation")
	for i in range(25):
		b._physics_process(0.02)
		p.hurt_left = 0.0 # prove the charge itself cannot deal repeat damage.
		p.combat_fx.hitstop_left = 0.0
	expect(p.health == 85 and b.charge_contact and b.mode == b.CHARGE_RECOVER and is_equal_approx(b.position.x,locked),
		"ground charge needs a swept contact, deals 15 once and ends where shown")
	expect("ABERTURA" in b.boss_label.text, "player can read their counterattack window")
	b._physics_process(b.CHARGE_RECOVERY_SECONDS)
	expect(b.mode == b.PURSUE and b.charge_cooldown > 0.0, "charge recovery prevents spam")

	clear_scenario(p,b,1000,680,false)
	b._physics_process(0.01)
	b._physics_process(b.CHARGE_WINDUP_SECONDS+0.01)
	b._physics_process(b.CHARGE_SECONDS+0.01)
	expect(p.health == 100 and not b.charge_contact and b.charge_finish < b.charge_origin,
		"jump clears leftward attack; no homing or swept false hit")

	clear_scenario(p,b,540,810,true)
	b._physics_process(0.01)
	p.position.x = 515.0
	b._physics_process(b.CHARGE_WINDUP_SECONDS+0.01)
	b._physics_process(0.04)
	expect(p.health == 100 and not b.charge_contact, "behind the starting point is outside the marked charge lane")

	clear_scenario(p,b,540,810,true)
	b._physics_process(0.01)
	p.dash_left = 0.16
	b._physics_process(b.CHARGE_WINDUP_SECONDS+0.01)
	b._physics_process(b.CHARGE_SECONDS+0.01)
	expect(p.health == 100 and b.charge_contact, "existing Alise dash immunity remains intact")
	b.accept_damage(800)
	b._physics_process(0.02)
	expect("DERRIBADO" in b.boss_label.text, "defeat is acknowledged")
	b._physics_process(3.1)
	expect(b.hp == b.MAX_HP and b.mode == b.PURSUE, "original replay/reset is intact")
	print("Gólem: warm-up, locked charge, jump/dash counterplay, once-only hit, opening and reset.")
	quit(1 if failed else 0)
