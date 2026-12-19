extends SceneTree
const FOCUS := preload("res://alise_focus_camera.gd")
const TOUCH := preload("res://touch_hud.gd")
var failed := false

func _initialize() -> void:
	test.call_deferred()

func expect(ok: bool, msg: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL: ",msg)

func test() -> void:
	var free := FOCUS.framing(1280,390,1,false)
	var reverse := FOCUS.framing(1280,-390,-1,false)
	expect(is_equal_approx(free.y,1.56) and free.x > 45.0 and reverse.is_equal_approx(Vector2(-free.x,free.y)),
		"default is closer than 1.45, directional look-ahead mirrors")
	var close := FOCUS.framing(1280,75,0.2,false,250,-119)
	var warning := FOCUS.framing(1280,270,-0.65,false,514,537)
	var mirror := FOCUS.framing(1280,-270,0.65,false,-514,-537)
	expect(is_equal_approx(close.y,1.56) and warning.y < close.y and warning.y >= 1.45 and warning.x > 100,
		"opens framing for danger but normally stays close")
	expect(absf(514-warning.x)+52.0 < 640.0/warning.y and absf(537-warning.x) < 640.0/warning.y
		and absf(warning.x) + 46.0 < 640.0/warning.y, "keeps boss, marked path and Alise visible at 16:9")
	expect(mirror.is_equal_approx(Vector2(-warning.x,warning.y)), "boss awareness mirrors")
	var wide := FOCUS.framing(1600,270,-0.65,false,514,537)
	expect(wide.y >= warning.y and absf(537-wide.x) < 800.0/wide.y, "wider phones can keep the closer composition")
	expect(FOCUS.framing(1280,1190,1,true).x <= 63.0, "dash doesn't excessively pull camera")
	expect(TOUCH.horizontal_axis(77.0) == 1.0 and TOUCH.horizontal_axis(-88.0) == -1.0
		and TOUCH.horizontal_axis(9.0) == 0.0, "joystick retains deadzone and max input")

	var stage: Node2D = load("res://training.tscn").instantiate()
	root.add_child(stage)
	var p = stage.get_node("Alise")
	var b = stage.get_node("Golem")
	var c: Camera2D = p.get_node("Camera2D")
	var touch = stage.get_node("HUD/Touch")
	b.set_physics_process(false)
	p.set_physics_process(false)
	await process_frame
	var center: Vector2 = touch.rest_origin()
	var press := InputEventScreenTouch.new()
	press.index=17
	press.pressed=true
	press.position=center
	touch._input(press)
	var drag := InputEventScreenDrag.new()
	drag.index=17
	drag.position=center+Vector2(80,-66)
	touch._input(drag)
	expect(is_equal_approx(p.touch_axis,1.0) and not p.touch_crouch and touch.finger==17,
		"touch drag forward while angled upward offers full lateral control")
	var release := InputEventScreenTouch.new()
	release.index=17
	release.pressed=false
	release.position=drag.position
	touch._input(release)
	expect(p.touch_axis==0.0 and touch.finger==-1, "release clears all motion input")

	b.position = Vector2(910, 610)
	p.position = Vector2(420, 472)
	b.facing=-1.0
	b.charge_origin = 910.0
	b.charge_finish = 490.0
	b.mode=b.CHARGE_READY
	await physics_frame
	c.offset = Vector2(4,3)
	for i in 24:
		c._physics_process(1.0/60.0)
	var view_height := root.get_visible_rect().size.y
	var floor_margin: float = p.position.y + c.position.y + view_height/(2.0*c.zoom.y) - b.position.y
	expect(c.position.x > 100.0 and floor_margin >= 28.0, "looks toward the boss and keeps the floor when Alise jumps")
	expect(c.offset == Vector2(4,3) and p.position==Vector2(420,472), "framing never writes shake or character position")
	print("Framing: close %.2f, warning %.2f, mobile-wide %.2f, camera and touch integration."
		% [free.y,warning.y,wide.y])
	quit(1 if failed else 0)
