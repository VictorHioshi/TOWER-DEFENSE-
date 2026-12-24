extends Node2D
## Floating movement and four non-overlapping right-hand controls.
const DISPLAY := preload("res://drearia_display.gd")
@onready var motor = get_node("../../Alise")
@onready var crop_stage := get_node_or_null("../../WorldOneTerrain")

const REST_ORIGIN := Vector2(150.0, 570.0)
const R := 76.0
const CROUCH_ENTER := 41.0
const CROUCH_EXIT := 29.0
const JOYSTICK_ZONE := Rect2(0.0, 400.0, 430.0, 320.0)
const ACTIONS: Array[StringName] = [&"arma", &"ataque", &"salto", &"dash"]
const LABELS: Array[String] = ["ARMA", "ATAQUE", "SALTO", "DASH"]
const KEY_HINTS: Array[String] = ["A", "Z", "↑", "ESP"]
const CONTROL_RECTS: Array[Rect2] = [
	Rect2(1044.0, 420.0, 80.0, 78.0),
	Rect2(1153.0, 412.0, 98.0, 98.0),
	Rect2(1158.0, 531.0, 82.0, 82.0),
	Rect2(1063.0, 591.0, 80.0, 78.0),
]
const WEAPON_LABELS: Array[String] = ["Pistolas", "Rifle", "Magnum"]
const PALE := Color("#f8e3d4")
const GOLD := Color("#e8b17b")
const PINK := Color("#f0a0a4")
const OUTLINE := Color("#a96970")
const PLATE := Color(0.082, 0.037, 0.063, 0.90)
const HIGHLIGHT := Color("#592b3e")
const JOYSTICK_PLATE := Color(0.074, 0.040, 0.063, 0.56)

var finger := -1
var attack_finger := -1
var origin := REST_ORIGIN
var knob := REST_ORIGIN
var recent_action: StringName
var highlight_left := 0.0
var last_weapon := -1
var last_beam := false
var last_posture := false
var last_high := false
var last_drop := false
var overlap_mask := 0
var combo_action: StringName
var combo_clock := 0.0
var combo_beat := -1

func _ready() -> void:
	get_viewport().size_changed.connect(_resize_controls)
	_resize_controls()

func _resize_controls() -> void:
	# Resizing/rotation invalidates existing touch coordinates. Release cleanly.
	_clear_touches()

func rest_origin() -> Vector2:
	return REST_ORIGIN + Vector2(0, DISPLAY.surplus(get_viewport_rect().size).y)

func joystick_zone() -> Rect2:
	return DISPLAY.dock(JOYSTICK_ZONE, get_viewport_rect().size, false, true)

func _action_rect_index(index: int) -> Rect2:
	return DISPLAY.dock(CONTROL_RECTS[index], get_viewport_rect().size, true, true)

func _action_visible(index: int) -> bool:
	return index != 0 or not motor.fixed_weapon_loadout()

func action_rect(action: StringName) -> Rect2:
	var index := ACTIONS.find(action)
	return _action_rect_index(index) if index >= 0 and _action_visible(index) else Rect2()

func _control_overlap() -> int:
	if not is_instance_valid(crop_stage):
		return 0
	# Only fade controls actually in front of Alise. Hit areas and touch
	# ownership remain fixed while she is pinned to a cropped screen edge.
	var to_ui: Transform2D = get_global_transform_with_canvas().affine_inverse() * motor.get_global_transform_with_canvas()
	var body: Rect2 = to_ui * Rect2(-44.0,-57.0,88.0,112.0)
	var result := 0
	for i in ACTIONS.size():
		if _action_visible(i) and _action_rect_index(i).intersects(body):
			result |= 1 << i
	if Rect2(origin-Vector2.ONE*R,Vector2.ONE*R*2.0).intersects(body):
		result |= 1 << ACTIONS.size()
	return result

# These are the real route inputs, not the numbered powers. Only one
# button lights up, and only after an attack actually connects.
func recommended_combo_action() -> StringName:
	if motor.health <= 0:
		return &""
	if is_instance_valid(motor.crimson_skills) and motor.crimson_skills.marked_enemy() != null:
		return &"ataque"
	if motor.combo_ui.left <= 0.0:
		return &""
	if motor.mastery_enabled:
		if motor.combo_ui.phase == 1:
			return &"salto" if motor.is_on_floor() else &"ataque"
		return &"ataque" if motor.combo_ui.phase == 2 else &""
	match motor.combo_ui.phase:
		1:
			if motor.weapon == 2:
				return &"arma"
			return &"salto" if motor.is_on_floor() else &"ataque"
		2:
			return &"ataque" if motor.weapon == 2 else &"arma"
	return &""

func _step_combo_cue(dt: float) -> void:
	var next := recommended_combo_action()
	if next != combo_action:
		combo_action = next
		combo_clock = 0.0
		combo_beat = -1
		queue_redraw()
	if not combo_action.is_empty():
		combo_clock = fposmod(combo_clock + dt, 0.84)
		# Avoid rebuilding the entire touch HUD at display refresh rate.
		var beat := int(combo_clock * 16.0)
		if beat != combo_beat:
			combo_beat = beat
			queue_redraw()

func _process(dt: float) -> void:
	_step_combo_cue(dt)
	var next_overlap := _control_overlap()
	if next_overlap != overlap_mask:
		overlap_mask = next_overlap
		queue_redraw()
	if highlight_left > 0.0:
		highlight_left = maxf(0.0, highlight_left - dt)
		if highlight_left <= 0.0:
			queue_redraw()
	var high: bool = motor.touch_aim_high or Input.is_physical_key_pressed(KEY_SHIFT)
	var can_drop: bool = motor.is_crouching and is_instance_valid(motor.drop_through_floor())
	var beam_live: bool = is_instance_valid(motor.crimson_skills) and motor.crimson_skills.burst_left > 0.0
	if last_beam != beam_live or last_weapon != motor.weapon or last_posture != motor.is_crouching or last_high != high or last_drop != can_drop:
		last_beam = beam_live
		last_weapon = motor.weapon
		last_posture = motor.is_crouching
		last_high = high
		last_drop = can_drop
		queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var local = make_input_local(event)
		if event.pressed and not event.canceled:
			for index in ACTIONS.size():
				if _action_visible(index) and _action_rect_index(index).has_point(local.position):
					_press_action(ACTIONS[index], event.index)
					get_viewport().set_input_as_handled()
					return
			if joystick_zone().has_point(local.position) and finger == -1:
				finger = event.index
				origin = local.position
				knob = origin
				motor.touch_axis = 0.0
				motor.touch_crouch = false
				motor.touch_aim_high = false
				get_viewport().set_input_as_handled()
		elif event.index == attack_finger:
			attack_finger = -1
			motor.touch_attack_held = false
			if event.canceled:
				motor.touch_attack = false
			get_viewport().set_input_as_handled()
		elif event.index == finger:
			_clear_joystick()
			get_viewport().set_input_as_handled()
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == finger:
		var local = make_input_local(event)
		var raw: Vector2 = local.position - origin
		var offset: Vector2 = raw.limit_length(R)
		knob = origin + offset
		var threshold := CROUCH_EXIT if motor.touch_crouch else CROUCH_ENTER
		motor.touch_crouch = offset.y >= threshold and offset.y > absf(offset.x) * 1.1
		# Up is an aim modifier and never generates a jump.
		var aim_y := 25.0 if motor.touch_aim_high else 39.0
		motor.touch_aim_high = -offset.y >= aim_y and not motor.touch_crouch
		motor.touch_axis = horizontal_axis(raw.x)
		queue_redraw()
		get_viewport().set_input_as_handled()

static func horizontal_axis(x: float) -> float:
	# Full forward input depends on how far the finger moved sideways.
	# A simultaneous slight vertical drag must not slow a side-scroller.
	return clampf(x / R, -1.0, 1.0) if absf(x) > 10.0 else 0.0

func _press_action(action: StringName, index: int) -> void:
	match action:
		&"arma":
			motor.switch_weapon()
		&"ataque":
			if attack_finger < 0:
				attack_finger = index
				motor.touch_attack_held = true
				motor.touch_attack = true
		&"salto":
			motor.touch_jump = true
		&"dash":
			motor.touch_dash = true
	recent_action = action
	highlight_left = 0.20
	queue_redraw()

func _clear_joystick() -> void:
	finger = -1
	motor.touch_axis = 0.0
	motor.touch_crouch = false
	motor.touch_aim_high = false
	origin = rest_origin()
	knob = origin

func _clear_touches() -> void:
	_clear_joystick()
	attack_finger = -1
	motor.touch_attack_held = false
	motor.touch_attack = false
	motor.touch_jump = false
	motor.touch_dash = false
	queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PAUSED, NOTIFICATION_DISABLED] \
			and is_instance_valid(motor) and is_inside_tree():
		_clear_touches()

func _draw() -> void:
	if not is_instance_valid(motor):
		return
	var font := ThemeDB.fallback_font
	_draw_joystick(font)
	for i in ACTIONS.size():
		if _action_visible(i):
			_draw_action(i, font)
	if motor.fixed_weapon_loadout():
		var name_text: String = "CAÑÓN" if last_beam else WEAPON_LABELS[motor.weapon].to_upper()
		var rect := _action_rect_index(0)
		var badge := Rect2(rect.position+Vector2(0,44),Vector2(rect.size.x,20))
		draw_rect(badge,Color("#2f202b",0.78))
		_centered(font,badge.get_center()+Vector2(0,4),name_text,11,GOLD)

func _draw_joystick(font: Font) -> void:
	var crouched: bool = motor.is_crouching
	var accent := GOLD if crouched else (Color("#bee6ff") if last_high else PINK)
	var under_actor := (overlap_mask & (1 << ACTIONS.size())) != 0
	draw_circle(origin, R, Color(JOYSTICK_PLATE,0.15) if under_actor else JOYSTICK_PLATE, true)
	draw_arc(origin, R, 0.0, TAU, 64, Color(OUTLINE, 0.75), 1.7, true)
	draw_arc(origin, R - 6.0, 0.22, PI - 0.22, 34, Color(accent, 0.62), 1.7, true)
	var arrow := origin + Vector2(0, R - 13.0)
	draw_polyline(PackedVector2Array([arrow + Vector2(-7,-4), arrow + Vector2(0,3), arrow + Vector2(7,-4)]), Color(accent,0.76), 2.0, true)
	draw_circle(knob, 27.0, Color(Color("#492936"),0.25) if under_actor else Color("#492936"), true)
	draw_arc(knob, 26.0, 0.0, TAU, 36, Color(accent, 0.86), 1.9, true)
	draw_circle(knob, 6.0, Color(accent, 0.8), true)
	var caption := ("SALTO: BAJAR" if last_drop else "AGACHADA") if crouched else ("APUNTANDO ARRIBA" if last_high else "SUBE: APUNTA / BAJA: AGACHA")
	_centered(font, Vector2(origin.x, minf(origin.y + R + 20.0, get_viewport_rect().size.y - 18.0)), caption, 13, accent)

func _draw_action(index: int, font: Font) -> void:
	var rect := _action_rect_index(index)
	var action := ACTIONS[index]
	var primary := action == &"ataque"
	var suggested := action == combo_action
	var pulse := 0.5 + 0.5 * cos(maxf(0.0,float(combo_beat)) / 13.0 * TAU)
	var selected := (action == recent_action and highlight_left > 0.0) or (primary and attack_finger >= 0)
	var accent := GOLD if primary or action == &"arma" else PINK
	if suggested:
		accent = Color("#ffe1a1")
	var edge := accent if selected or primary or suggested else OUTLINE
	var under_actor := (overlap_mask & (1 << index)) != 0
	var opacity := 0.62 if under_actor else 1.0
	var label_ink := Color(PALE,opacity)
	var fill := HIGHLIGHT if selected else PLATE
	if under_actor:
		fill.a = 0.24 if selected else 0.16
		accent.a = opacity
		edge.a = opacity
	var off := 13.0 if primary else 11.0
	var pos := rect.position
	var right := rect.end.x
	var bottom := rect.end.y
	var frame := PackedVector2Array([
		Vector2(pos.x + off, pos.y), Vector2(right - off, pos.y),
		Vector2(right, pos.y + off), Vector2(right, bottom - off),
		Vector2(right - off, bottom), Vector2(pos.x + off, bottom),
		Vector2(pos.x, bottom - off), Vector2(pos.x, pos.y + off)
	])
	draw_colored_polygon(frame, fill)
	frame.append(frame[0])
	if suggested:
		draw_polyline(frame, Color("#ff9b51", (0.30 + 0.23 * pulse) * opacity), 8.0, true)
	draw_polyline(frame, edge, (2.8 + pulse) if suggested else (2.1 if primary or selected else 1.3), true)
	draw_line(pos + Vector2(off + 2.0, 4.0), pos + Vector2(rect.size.x - off - 2.0, 4.0), Color(accent, 0.42), 1.0, true)
	var badge_w := 26.0 if KEY_HINTS[index].length() > 1 else 15.0
	var key_at := Vector2(right - 7.0 - badge_w, pos.y + 7.0)
	draw_rect(Rect2(key_at, Vector2(badge_w, 15.0)), Color(Color("#50303e"),0.3 if under_actor else 1.0))
	_centered(font, key_at + Vector2(badge_w * 0.5, 11.3), KEY_HINTS[index], 10, label_ink)
	var center := rect.get_center()
	var icon_y := -10.0 if action == &"arma" else -7.0
	_draw_glyph(action, center + Vector2(0.0, icon_y), accent)
	var title_y := bottom - (22.0 if action == &"arma" else 14.0)
	_centered(font, Vector2(center.x, title_y), "RAYO" if primary and last_beam else ("APOYO" if action == &"arma" and last_beam else LABELS[index]), 16 if primary else 13, label_ink)
	if action == &"arma":
		_centered(font, Vector2(center.x, bottom - 8.0), WEAPON_LABELS[motor.weapon], 12, Color(GOLD,opacity))
	if suggested:
		var tag := Rect2(center.x-24.0, pos.y-19.0, 48.0, 16.0)
		draw_rect(tag, Color("#2d1c25"))
		draw_rect(tag, Color("#ffd189"), false, 1.0)
		var marked: bool = action == &"ataque" and is_instance_valid(motor.crimson_skills) and motor.crimson_skills.marked_enemy() != null
		_centered(font, tag.position + Vector2(24.0,11.7), "MARCA" if marked else "COMBO", 10, Color("#ffe1a1"))
	elif primary:
		_centered(font,Vector2(center.x,rect.position.y-7.0),"ARRIBA / SHIFT",11,Color("#bee6ff"))

func _draw_glyph(action: StringName, p: Vector2, tone: Color) -> void:
	match action:
		&"arma":
			if last_beam:
				draw_line(p+Vector2(-15,5),p+Vector2(15,-5),tone,4.0,true)
				draw_circle(p+Vector2(-12,4),4.0,PALE,true)
				draw_circle(p+Vector2(12,-4),4.0,PALE,true)
				return
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(-17,-8), p + Vector2(16,-8), p + Vector2(16,-1), p + Vector2(-1,0),
				p + Vector2(-4,11), p + Vector2(-12,11), p + Vector2(-10,0), p + Vector2(-17,0)
			]), tone)
			draw_line(p + Vector2(-10,-5), p + Vector2(11,-5), PALE, 1.4, true)
		&"ataque":
			draw_arc(p, 17.0, 0.0, TAU, 44, tone, 2.6, true)
			for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(p + direction * 10.0, p + direction * 23.0, tone, 2.1, true)
			draw_circle(p, 4.0, PALE, true)
		&"salto":
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(0,-16), p + Vector2(14,-2), p + Vector2(5,-2), p + Vector2(5,12),
				p + Vector2(-5,12), p + Vector2(-5,-2), p + Vector2(-14,-2)
			]), tone)
			draw_line(p + Vector2(-9,15), p + Vector2(9,15), Color(tone, 0.5), 1.6, true)
		&"dash":
			for shift in [-9.0, 2.0]:
				var q := p + Vector2(shift, 0.0)
				var points := PackedVector2Array([q + Vector2(-5,-10), q + Vector2(5,0), q + Vector2(-5,10)])
				draw_polyline(points, tone, 2.8, true)
			draw_line(p + Vector2(-11,13), p + Vector2(13,13), Color(tone, 0.5), 1.6, true)

func _centered(font: Font, center: Vector2, label: String, size: int, color: Color) -> void:
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string_outline(font, center - Vector2(width * 0.5, 0.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.08,0.06,0.12,color.a*0.85))
	draw_string(font, center - Vector2(width * 0.5, 0.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
