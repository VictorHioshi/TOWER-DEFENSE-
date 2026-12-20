extends SceneTree
## Integración desde HUD y pulsación de ataque reales: sólo presentación cambia.
const SHOT = preload("res://training_shot.gd")
var failed := false
var infernal_events: Array[Dictionary] = []

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, desc: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ", desc)

func ticks(n: int) -> void:
	for i in range(n):
		await physics_frame

func bullets(stage: Node) -> Array[Node]:
	return stage.get_children().filter(func(node: Node): return node.get_script() == SHOT)

func verify() -> void:
	var stage: Node = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var player = stage.get_node("Alise")
	var kit = player.get_node("CrimsonSkills")
	var art = stage.get_node("CrimsonArt")
	var hud = stage.get_node("HUD/CrimsonHUD")
	var sound: AudioStreamPlayer = kit.get_node("InfernalReloadSFX")
	var boss = stage.get_node("Golem")
	boss.set_physics_process(false)
	boss.position.x = 2000.0
	kit.infernal_shot.connect(func(at: Vector2, d: float, w: int):
		infernal_events.append({"at":at,"d":d,"w":w}))
	await ticks(36)
	player.touch_attack = true
	await ticks(2)
	var regular := bullets(stage)
	check(regular.size() == 1 and not regular[0].infernal_round and infernal_events.is_empty(),
		"Regular gunfire gained fiery effects before the ability.")
	await ticks(16)

	check(hud.request_slot(2) and is_equal_approx(kit.reload_left,kit.RELOAD_DURATION),
		"Real HUD did not start the original 3.2s reload buff.")
	check(sound.stream != null and sound.stream.get_length() > 0.20
		and kit.ability_fx.is_connected(Callable(kit, "_present_reload_sound")),
		"Infernal Reload has no sound or no accepted-cast hook.")
	if DisplayServer.get_name() != "headless":
		check(sound.playing, "The accepted cast did not start audio playback.")
	check(not hud.request_slot(2), "Repeated input bypassed cooldown.")
	player.weapon = 1
	player.facing = -1.0
	player.touch_crouch = true
	await ticks(4)
	check(art.infernal_active, "The actor never gained its sustained aura.")
	var rig = player.get_node("Rig")
	var muzzle: Vector2 = rig.crouch_hand_muzzle(-1.0,1,(player.attack_combo+1)%2)
	var lane: float = player.global_position.y-25.0+player.CROUCH_MUZZLE_DROP
	var previous: int = player.shot_count
	player.touch_attack = true
	await ticks(2)
	var enhanced := bullets(stage).filter(func(node: Node): return node.infernal_round)
	check(enhanced.size() == 1 and player.shot_count == previous+1 and infernal_events.size() == 1,
		"An accepted round did not get exactly one cosmetic payload.")
	if enhanced.size() == 1 and infernal_events.size() == 1:
		var event: Dictionary = infernal_events[0]
		check(event.d == -1.0 and event.w == 1 and event.at.is_equal_approx(muzzle),
			"Flash and casing used the wrong mirrored, lowered muzzle.")
		check(enhanced[0].damage_override == 0 and not enhanced[0].phantom_cannon
			and enhanced[0].infernal_distance > 10.0 and is_equal_approx(player.attack_duration,0.12*0.74)
			and is_equal_approx(enhanced[0].global_position.y,lane),
			"Trail changed damage, rifle cadence, or projectile type.")
	var flashes: Array = art.motifs.filter(func(v: Dictionary): return v.id == &"recarga_tiro")
	var shells: Array = art.particles.filter(func(v): return v.ink == art.Ink.CASING)
	check(flashes.size() == 1 and shells.size() == 1
		and art.to_global(flashes[0].from).is_equal_approx(muzzle) and flashes[0].weapon == 1,
		"Flash and casing were not instanced from the accepted muzzle.")
	player.switch_weapon()
	player.touch_attack = true
	await ticks(2)
	check(player.shot_count == previous+1 and infernal_events.size() == 1,
		"A rejected shot created sparks or bypassed the fire gate.")
	player.touch_crouch = false
	await ticks(105)
	check(kit.reload_left > 0.0 and art.infernal_active, "Cosmetic timeline cut the buff early.")
	for i in range(110):
		if kit.reload_left <= 0.0:
			break
		await physics_frame
	await ticks(4)
	check(is_zero_approx(kit.reload_left) and not art.infernal_active, "Reload didn't expire at original duration.")
	var smoke: Array = art.motifs.filter(func(v: Dictionary): return v.id == &"recarga_humo")
	check(smoke.size() == 1, "Expected exactly one puff on actual expiration.")
	await ticks(12)
	smoke = art.motifs.filter(func(v: Dictionary): return v.id == &"recarga_humo")
	check(smoke.size() <= 1, "Expiration repeated its puff.")
	player.touch_attack = true
	await ticks(2)
	var after := bullets(stage)
	check(after.size() == 1 and not after[0].infernal_round and infernal_events.size() == 1,
		"New shots kept emitting Recarga particles after expiration.")
	check(art.particles.size() <= art.MAX_PARTICLES and art.motifs.size() <= art.MAX_MOTIFS,
		"Presentation exceeded its existing mobile budget.")
	print("Infernal Reload: accepted HUD + audio, mirrored crouch muzzle, fiery trail, real shot gate, unmodified damage and expiry.")
	quit(1 if failed else 0)
