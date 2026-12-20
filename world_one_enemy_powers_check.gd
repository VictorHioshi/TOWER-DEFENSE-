extends SceneTree
## Tests actual World I actors, with an isolated player and one foe at a time.
const WORLD := preload("res://world_one_campaign.tscn")
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	var profile = root.get_node_or_null("Progression")
	if profile:
		profile.load_from("")
	var world := WORLD.instantiate()
	root.add_child(world)
	await ticks(38)
	world.set_physics_process(false)
	var hero = world.alise
	hero.set_physics_process(false)
	var foe = world.live_foes[0].node
	for entry: Dictionary in world.live_foes:
		if entry.node != foe:
			entry.node.set_physics_process(false)
			entry.node.hp = 0
	var child_count: int = foe.get_child_count()
	for variant: int in [foe.KNIGHT,foe.ARMORED,foe.GRYPHON]:
		foe.configure_world_variant(variant)
		var art_size: float = absf(foe.picture.scale.y)*1024.0
		var bounds: Rect2 = foe.projectile_hitbox()
		var original: float = 180.0 if variant == foe.GRYPHON else 163.0 if variant == foe.ARMORED else 148.0
		expect(art_size<original*0.87 and bounds.has_point(foe.aim_point()),"regular art and aim envelope fit %s" % foe.variant_name())
	foe.configure_world_variant(foe.ARMORED,500,true)
	expect(absf(foe.picture.scale.y)*1024.0 < 151.0 and absf(foe.picture.scale.y) > 0.139,"elite is reduced but remains visually larger")

	for side: float in [-1.0,1.0]:
		var variant: int = foe.KNIGHT if side > 0.0 else foe.ARMORED
		hero.position = Vector2(780.0,560.0)
		hero.health = 100
		hero.hurt_left = 0.0
		foe.position = Vector2(hero.position.x-side*220.0,610.0)
		foe.configure_world_variant(variant)
		foe._power_cooldown = 0.0
		await ticks(13)
		expect(foe.attack_style == foe.RUNE_BLADE and foe._power_winding_up() and hero.health==100,"ground fighter warns before firing on side %s" % side)
		expect(foe.forecast_span().y*side>300.0,"ground forecast points along the actual lane")
		await ticks(31)
		expect(foe._power_remaining>0.0 and hero.health==100,"blade launches and actually travels, not instant damage")
		if side > 0.0:
			await ticks(35)
			expect(hero.health==92,"crossing blade applies one real hit")
		else:
			hero.set_physics_process(true)
			hero.touch_jump = true
			await ticks(25)
			expect(hero.health==100 and not hero.is_on_floor(),"real jump avoids the traveling low blade")
			hero.set_physics_process(false)
		expect(foe.get_child_count()==child_count,"projectile does not allocate scene nodes")

	hero.position = Vector2(810.0,452.0)
	hero.health = 100
	hero.hurt_left = 0.0
	foe.position = Vector2(1040.0,610.0)
	foe.configure_world_variant(foe.GRYPHON)
	foe.charge_cooldown = 0.0
	await ticks(12)
	expect(foe._casting_feather and foe._power_winding_up() and hero.health==100,"gryphon targets airborne hero with readable feather warning")
	var aim: Vector2 = foe._power_aim
	await ticks(31)
	expect(foe._power_remaining>0.0 and hero.health==100,"feather stays visible in flight")
	hero.position.y = 550.0
	await ticks(49)
	expect(hero.health==100 and aim.is_equal_approx(foe._power_aim),"feather does not chase the hero after locking")

	hero.position = Vector2(810.0,452.0)
	hero.health = 100
	hero.hurt_left = 0.0
	foe.configure_world_variant(foe.GRYPHON)
	foe.charge_cooldown = 0.0
	await ticks(94)
	expect(hero.health==91,"committing to the warned feather path takes real damage")
	expect(foe.get_child_count()==child_count,"air power reuses the same bounded projectile state")
	if failures == 0:
		print("World I enemy powers: smaller fitted portraits and hitboxes, mirrored rune blades, actual jump avoidance, fixed airborne feather, no projectile node allocation.")
	quit(1 if failures else 0)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func expect(condition: bool,note: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: "+note)
