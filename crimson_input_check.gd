extends SceneTree

var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func tap(hud: Node2D, slot: int, index: int) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = true
	event.index = index
	event.position = root.get_final_transform() * hud.slot_rect(slot).get_center()
	Input.parse_input_event(event)
	# No parallel synthesized/mouse event is needed.
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)

func key(physical: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = physical
	Input.parse_input_event(event)

func verify() -> void:
	var world = load("res://world_one_campaign.tscn").instantiate()
	# This fixture exercises the unrestricted practice inputs / legacy animation path.
	world.set("weapon_specializations_enabled",false)
	root.add_child(world)
	await frames(32)
	var hero = world.alise
	var kit = hero.get_node("CrimsonSkills")
	var hud: Node2D
	for node in world.arena.find_children("*","Node2D",true,false):
		if node.has_method(&"request_slot"):
			hud = node
			break
	check(is_instance_valid(hud) and world.live_foes.size()==5,"actual 1-1 skills HUD and initial crowded wave")
	if not is_instance_valid(hud):
		quit(1)
		return
	for entry in world.live_foes:
		entry.node.set_physics_process(false)
	var shield_uses := [0]
	kit.ability_fx.connect(func(id: StringName,_a:Vector2,_b:Vector2,_d:float):
		if id == &"escudo":
			shield_uses[0] += 1)
	hero.combat_fx.hitstop_left = 0.075
	check(not kit.try_cast(&"escudo"),"direct casts still reject during hitstop")
	tap(hud,5,0)
	await frames(2)
	check(kit.queued_skill==&"escudo" and hud.action_outcome==1 and kit.shield_left==0.0,"touch gives visible queued feedback without starting cooldown")
	await frames(8)
	check(shield_uses[0]==1 and kit.shield_left>3.8 and hud.action_succeeded,"one queued shield activates after impact")
	tap(hud,5,0)
	await frames(2)
	check(shield_uses[0]==1 and hud.action_result.begins_with("Disponible"),"cooldown blocked visibly with no second activation")
	hero.combat_fx.hitstop_left = 0.34
	key(KEY_3)
	await frames(23)
	check(kit.queued_skill==&"" and kit.reload_left==0.0 and hud.action_result=="Vuelve a pulsar","stale input expires without a delayed surprise")
	hero.combat_fx.hitstop_left = 0.0
	hero.facing = 1.0
	hero.position.x = 1010.0
	var rear = world.live_foes[0].node
	var grifo = world.live_foes[1].node
	for entry in world.live_foes:
		entry.node.position.x = 1910.0
	rear.position.x = 870.0
	world.live_foes[2].node.position.x = 790.0
	check(not kit.try_cast(&"embestida") and kit.cast_lock_reason(&"embestida").begins_with("Requiere"),"lock reason is explicit")
	key(KEY_1)
	await frames(3)
	check(kit._reticle_dir==-1.0 and kit._reticle_target!=null and kit._reticle_target.get_ref()==rear
		and hero.facing==1.0,"keyboard reticle chooses closest valid rear foe without steering the motor")
	await frames(58)
	check(rear.hp<rear.max_health() and world.live_foes[2].node.hp==world.live_foes[2].node.max_health(),"reticle primarily damages its selected rear foe")
	hero.combat_fx.hitstop_left = 0.0
	grifo.position.x = 1235.0
	grifo.flight_height = 97.0
	tap(hud,1,1)
	await frames(3)
	var fx = world.arena.get_node("CrimsonArt")
	var storm: Dictionary = fx.motifs.back()
	check(storm.id==&"ascuas" and storm.floor.y-storm.to.y>95.0 and grifo.hp==grifo.max_health(),"Ascuas shows both height and floor forecast before damage")
	grifo.position.x = 1465.0
	await frames(76)
	check(grifo.hp==grifo.max_health(),"Grifo can leave the fixed storm area after telegraph")
	hero.combat_fx.hitstop_left = 0.0
	kit._cooldowns[&"ascuas"] = 0.0
	grifo.position.x = 1235.0
	tap(hud,1,1)
	await frames(72)
	check(grifo.hp<grifo.max_health(),"Ascuas can hit a Grifo that stays in the real airspace")
	if failures==0:
		print("Crowded 1-1: touch hitstop buffer, cooldown and expiry, nearest rear Retícula from keyboard, dodgeable dual-layer Ascuas.")
	quit(1 if failures else 0)
