extends SceneTree
var failed := false

func _initialize() -> void:
	go.call_deferred()

func check(value: bool, title: String) -> void:
	if not value:
		printerr("FAIL: ",title)
		failed = true

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func tap(at: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = at
	ev.pressed = true
	ev.index = 8
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func go() -> void:
	root.size = Vector2i(1280,720)
	root.get_node("Progression").set("_crit_roll_for_test",0.99)
	var world = load("res://world_one_campaign.tscn").instantiate()
	# This fixture exercises the unrestricted practice inputs / legacy animation path.
	world.set("weapon_specializations_enabled",false)
	root.add_child(world)
	await ticks(61)
	var hero = world.alise
	var kit = hero.get_node("CrimsonSkills")
	kit.might = 1.0 # Base numbers; the campaign multiplies them.
	var hud = world.arena.get_node("HUD/CrimsonHUD")
	var touch = world.arena.get_node("HUD/Touch")
	var foes: Array = []
	for row in world.live_foes:
		var foe = row.node
		foe.set_physics_process(false)
		foe.position.x = 2100.0
		foes.append(foe)
	var front = foes[0]
	var rear = foes[2]
	hero.position.x = 780.0
	hero.reset_physics_interpolation()
	hero.facing = 1.0
	front.position.x = 1020.0
	var hp: int = front.hp
	tap(hud.slot_rect(0).get_center())
	await ticks(49)
	check(front.hp==hp-36 and kit.marked_enemy()==front,"four real reticle hits produce a one-target mark")
	hero.switch_weapon()
	hero.switch_weapon()
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(26)
	check(front.hp==hp-36-52 and kit.marked_enemy()==null,"first confirmed Magnum hit adds 24 and consumes mark")
	await ticks(23)
	tap(hud.slot_rect(2).get_center())
	tap(touch.action_rect(&"ataque").get_center())
	await ticks(30)
	check(front.hp==hp-36-52-38,"an Infernal Magnum is a stronger real elemental round")

	var before_scorch: int = front.hp
	tap(hud.slot_rect(1).get_center())
	await ticks(111)
	check(kit.scorch_left>1.0 and front.hp<before_scorch-44,"Ascuas leaves a persistent field after the four impacts")
	front.position.x = 1135.0
	var off_field: int = front.hp
	await ticks(33)
	check(front.hp==off_field and kit.scorch_left>0.0,"leaving the fire stops burns")
	await ticks(157)

	front.position.x = 983.0
	var before_dance: int = front.hp
	tap(hud.slot_rect(3).get_center())
	check(front.hp==before_dance,"Danza does not hit beyond its ring")
	hero.position.x = 895.0
	hero.reset_physics_interpolation()
	await ticks(37)
	check(front.hp==before_dance-46,"two following sweeps move with Alise and hit a new close foe")
	front.position.x = 992.0
	rear.position.x = 805.0
	var old_hp: int = hero.health
	var old_front: int = front.hp
	var old_rear: int = rear.hp
	tap(hud.slot_rect(5).get_center())
	hero.receive_hit(18,front.global_position+Vector2(0,-35))
	await ticks(25) # A guard this quick is perfect and holds the frame first.
	check(hero.health==old_hp and front.hp==old_front-39 and rear.hp==old_rear,
		"shield retaliates only toward the real blocked threat")
	front.hp = 79
	front.position.x = 1040.0
	tap(hud.slot_rect(4).get_center())
	await ticks(24)
	check(front.hp==0,"Execution genuinely kills a low-health normal foe")
	world.toggle_menu()
	var tree_button: Button = world.menu.find_child("OpenAbilityTree",true,false)
	check(is_instance_valid(tree_button),"main menu has an explicit skill tree entry")
	tree_button.pressed.emit()
	check(world.progression_panel.visible and not world.menu.visible,"main menu opens the real persistent tree")
	print("Six distinctive real skills, ground hazard, directional counter, and menu progression.")
	quit(1 if failed else 0)
