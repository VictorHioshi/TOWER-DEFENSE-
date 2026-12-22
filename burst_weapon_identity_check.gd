extends SceneTree
var failures := 0
func _initialize() -> void:
	check.call_deferred()
func want(match_ok: bool, msg: String) -> void:
	if not match_ok:
		failures += 1
		printerr("FAIL: ",msg)
func ticks(n: int) -> void:
	for _i in n:
		await physics_frame
func switch_weapon() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.pressed = pressed
		event.physical_keycode = KEY_Q
		Input.parse_input_event(event)
	Input.flush_buffered_events()
func check() -> void:
	var world := load("res://training.tscn").instantiate() as Node2D
	root.add_child(world)
	var p = world.get_node("Alise")
	var g = world.get_node("Golem")
	var ink = world.get_node("CrimsonArt")
	var kit = p.get_node("CrimsonSkills")
	g.position.x = 1950
	g.set_physics_process(false)
	await ticks(34)
	kit.meter = 100.0
	want(kit.try_cast(&"burst"),"Burst not activated.")
	await ticks(45)
	var captured: Array[Dictionary] = []
	kit.cannon_volley.connect(func(a:Vector2,b:Vector2,d:float):
		captured.append({"a":a,"b":b,"d":d,"form":kit.cannon_form()})
	)
	p.weapon = 0
	await ticks(2)
	for form in range(3):
		p.facing = -1.0 if form == 1 else 1.0
		want(ink.drawn_cannon_form == form and kit.cannon_form()==form, "Weapon art did not match equipped form.")
		p.touch_attack = true
		await ticks(2)
		var flash: Dictionary = ink.motifs.back()
		if flash.id != &"canon_tiro" or captured.is_empty():
			want(false,"No visible flash from actual fire in form "+str(form))
			break
		var volley: Dictionary = captured.back()
		var observed: Texture2D = ink.CANNONS[form]
		want(volley.form==form and volley.d==p.facing and flash.form==form and flash.from.is_equal_approx(ink.to_local(volley.a))
			and flash.to.is_equal_approx(ink.to_local(volley.b)) and observed.resource_path.begins_with("res://assets/characters/alise/magitech/")
			and observed.resource_path.ends_with(".png"),
			"Flash or model did not match the latched actual nozzles/form.")
		switch_weapon()
		await ticks(2)
		want(ink.drawn_cannon_form==((form+1)%3) and flash.form==form, "Switching failed or recolored the old flash.")
		await ticks(32)
	p.touch_dash = true
	await ticks(5)
	want(not ink.dash_wake.is_empty(),"Burst dash did not emit a comet sample.")
	for sample in ink.dash_wake:
		var lift: float = sample.lift
		var echo: Dictionary = sample.echo
		want(lift >= 23.0 and lift <= 36.0 and not echo.is_empty(),"Comet sample did not preserve authored lift.")
		if not echo.is_empty():
			var destination: Rect2 = echo.dest
			var echo_lift := 50.0 - 160.0*(destination.size.y/168.0) - destination.position.y
			want(is_equal_approx(echo_lift,lift),"Comet lift and echo sprite lift differ or were applied twice.")
	print("Burst skins: keyboard switches; touch-fired exact mirrored nozzles; 3 distinct magitech forms, stable flash, matched raised comet.")
	quit(1 if failures else 0)
