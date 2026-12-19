extends Node2D
## Compact, non-modal skill strip. It only handles keybinds and fresh presses inside cards.

const SLOT_COUNT := 9
const BURST_SLOT := 6
const ORIGIN := Vector2(30.0, 144.0)
const SIZE := Vector2(128.0, 66.0)
const STEP_X := 136.0
const BURST_DURATION := 9.0
const IDS: Array[StringName] = [
	&"reticula", &"ascuas", &"recarga", &"danza", &"ejecucion", &"escudo",
	&"burst", &"rafaga", &"embestida"
]
const NAMES: Array[String] = [
	"Retícula", "Ascuas", "Recarga", "Danza", "Ejecución", "Escudo",
	"Crimson Burst", "Ráfaga", "Embestida"
]
const KEYS: Array[String] = ["1", "2", "3", "4", "5", "6", "B", "7", "8"]
const DETAILS: Array[String] = [
	"Retícula de Ataque Carmesí · Disparo dirigido hacia delante.",
	"Lluvia de Ascuas · Cuatro impactos en una zona.",
	"Recarga Infernal · Acelera los disparos y acorta la recarga de habilidades ofensivas.",
	"Danza de Disparos 360° · Dispara a los enemigos que te rodean.",
	"Ejecución de Ceniza · Golpe concentrado con una breve preparación.",
	"Escudo de Fuego Áurico-Carmesí · Absorbe el siguiente golpe.",
	"Encarnación Carmesí · Llena la barra con golpes y activa Crimson Burst.",
	"Ráfaga de Cañones · Dispara dos proyectiles cargados durante Crimson Burst.",
	"Embestida Carmesí · Carga ofensiva durante Crimson Burst; requiere un dash disponible."
]
const IDLE_HINT := "HABILIDADES   •   Teclas 1–6, B y 7–8 o toca una ficha."
const GOLD := Color("#e7ae78")
const ROSE := Color("#f491aa")
const CREAM := Color("#ffe9e5")
const DIM := Color("#c0a2ad")
const TRACK := Color("#4c2937")
const INK := Color("#231621")
const BORDER := Color("#8c465e")
const DARK := Color(0.072, 0.031, 0.058, 0.92)

@export var skills_path: NodePath = ^"../../Alise/CrimsonSkills"
var skills: Node
var hovered_slot := -1
var last_slot := -1
var selection_left := 0.0
var action_result := ""
var action_succeeded := false
var refresh_left := 0.0
var display_hash := 0
var pressed_pointer_frame := -1
var pressed_pointer_slot := -1

func _ready() -> void:
	skills = get_node_or_null(skills_path)
	set_process(is_instance_valid(skills))
	set_process_input(is_instance_valid(skills))
	queue_redraw()

func slot_rect(slot: int) -> Rect2:
	return Rect2(ORIGIN + Vector2(float(slot) * STEP_X, 0.0), SIZE)

func slot_at(point: Vector2) -> int:
	if point.y < ORIGIN.y or point.y >= ORIGIN.y + SIZE.y or point.x < ORIGIN.x:
		return -1
	var slot := int((point.x - ORIGIN.x) / STEP_X)
	if slot < SLOT_COUNT and slot_rect(slot).has_point(point):
		return slot
	return -1

func _key_slot(key: Key) -> int:
	match key:
		KEY_1, KEY_KP_1: return 0
		KEY_2, KEY_KP_2: return 1
		KEY_3, KEY_KP_3: return 2
		KEY_4, KEY_KP_4: return 3
		KEY_5, KEY_KP_5: return 4
		KEY_6, KEY_KP_6: return 5
		KEY_B: return 6
		KEY_7, KEY_KP_7: return 7
		KEY_8, KEY_KP_8: return 8
	return -1

func _input(event: InputEvent) -> void:
	var slot := -1
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
			return
		slot = _key_slot(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		var next_hover := slot_at(get_local_mouse_position())
		if hovered_slot != next_hover:
			hovered_slot = next_hover
			queue_redraw()
		return
	elif event is InputEventScreenTouch and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		slot = slot_at(make_input_local(event).position)
		hovered_slot = -1
		if slot != -1:
			_handle_pointer(slot)
			return
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		slot = slot_at(make_input_local(event).position)
		if slot != -1:
			_handle_pointer(slot)
			return
	if slot >= 0:
		request_slot(slot)
		get_viewport().set_input_as_handled()

func _handle_pointer(slot: int) -> void:
	# A browser may synthesize a click from a touch without marking the device.
	var frame := Engine.get_process_frames()
	if slot != pressed_pointer_slot or pressed_pointer_frame != frame:
		request_slot(slot)
		pressed_pointer_slot = slot
		pressed_pointer_frame = frame
	get_viewport().set_input_as_handled()

func request_slot(slot: int) -> bool:
	if not is_instance_valid(skills) or slot < 0 or slot >= SLOT_COUNT:
		return false
	action_succeeded = bool(skills.try_cast(IDS[slot]))
	last_slot = slot
	selection_left = 2.4
	action_result = "Activada" if action_succeeded else _locked_reason(slot)
	queue_redraw()
	return action_succeeded

func _locked_reason(slot: int) -> String:
	var wait: float = skills.cooldown_left(IDS[slot])
	if slot > BURST_SLOT and skills.burst_left <= 0.0:
		return "Requiere Crimson Burst activo"
	if slot == BURST_SLOT and skills.burst_left > 0.0:
		return "Crimson Burst ya está activo"
	if slot == BURST_SLOT and skills.meter < 100.0:
		return "Carga incompleta"
	if wait > 0.0:
		return "Disponible en %.1fs" % _rounded_time(wait)
	return "No disponible en este momento"

func _rounded_time(time: float) -> float:
	return ceilf(maxf(time, 0.0) * 10.0) * 0.1

func _process(delta: float) -> void:
	if not is_instance_valid(skills):
		return
	selection_left = maxf(0.0, selection_left - delta)
	refresh_left -= delta
	if refresh_left > 0.0:
		return
	refresh_left = 0.055
	var snapshot := PackedInt32Array([
		int(skills.meter), int(ceilf(skills.burst_left * 10.0)), int(ceilf(skills.shield_left * 10.0)),
		int(ceilf(skills.reload_left * 10.0)), int(selection_left > 0.0)
	])
	for skill_id in IDS:
		snapshot.append(int(ceilf(skills.cooldown_left(skill_id) * 10.0)))
	var next_hash := hash(snapshot)
	if next_hash != display_hash:
		display_hash = next_hash
		queue_redraw()

func _is_locked(slot: int, wait: float) -> bool:
	if slot == BURST_SLOT:
		return skills.meter < 100.0 or skills.burst_left > 0.0 or wait > 0.0
	if slot > BURST_SLOT and skills.burst_left <= 0.0:
		return true
	return wait > 0.0

func _status(slot: int, wait: float) -> String:
	if slot == BURST_SLOT:
		if skills.burst_left > 0.0:
			return "ACTIVO · %.1fs" % _rounded_time(skills.burst_left)
		if wait > 0.0:
			return "%.1fs · %d%%" % [_rounded_time(wait), int(skills.meter)]
		return "ACTIVAR" if skills.meter >= 100.0 else "CARGA %d%%" % int(skills.meter)
	if slot > BURST_SLOT and skills.burst_left <= 0.0:
		return "SOLO EN BURST"
	if slot == 2 and skills.reload_left > 0.0:
		return "ACTIVA · %.1fs" % _rounded_time(skills.reload_left)
	if slot == 5 and skills.shield_left > 0.0:
		return "ACTIVO · %.1fs" % _rounded_time(skills.shield_left)
	if wait > 0.0:
		return "%.1fs" % _rounded_time(wait)
	return "LISTA" if slot in [0, 1, 2, 3, 4, 7, 8] else "LISTO"

func _draw() -> void:
	if not is_instance_valid(skills):
		return
	var font := ThemeDB.fallback_font
	for slot in range(SLOT_COUNT):
		_draw_slot(slot, font)

	var active_info := hovered_slot
	if active_info < 0 and selection_left > 0.0:
		active_info = last_slot
	var line := IDLE_HINT
	var hint_color := DIM
	if active_info >= 0:
		line = DETAILS[active_info]
		if active_info == last_slot and selection_left > 0.0:
			line += "   •   " + action_result
			hint_color = CREAM if action_succeeded else GOLD
	var hint_width := minf(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 25.0, 1216.0)
	var rail := Rect2(ORIGIN + Vector2(0.0, SIZE.y + 6.0), Vector2(hint_width, 24.0))
	draw_rect(rail, DARK)
	draw_rect(Rect2(rail.position, Vector2(2.0, rail.size.y)), BORDER)
	draw_string(font, rail.position + Vector2(10.0, 17.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, hint_color)

func _draw_slot(slot: int, font: Font) -> void:
	var rect := slot_rect(slot)
	var wait: float = skills.cooldown_left(IDS[slot])
	var locked := _is_locked(slot, wait)
	var focused := slot == hovered_slot or (slot == last_slot and selection_left > 0.0 and action_succeeded)
	var powered: bool = slot == BURST_SLOT and (skills.burst_left > 0.0 or not locked)
	var accent := GOLD if slot >= BURST_SLOT else ROSE
	var edge := accent if focused or powered else BORDER
	var fill := INK.lightened(0.065) if focused else DARK
	var d := 6.0
	var shape := PackedVector2Array([
		rect.position + Vector2(0, d), rect.position + Vector2(d, 0),
		rect.position + Vector2(rect.size.x - d, 0), rect.position + Vector2(rect.size.x, d),
		rect.end - Vector2(0, d), rect.end - Vector2(d, 0),
		rect.position + Vector2(d, rect.size.y), rect.position + Vector2(0, rect.size.y - d)
	])
	draw_colored_polygon(shape, fill)
	shape.append(shape[0])
	draw_polyline(shape, edge, 1.3 if not focused else 2.0, true)
	draw_line(rect.position + Vector2(8, 0), rect.position + Vector2(43, 0), Color(accent, 0.78), 2.0, true)
	var key_box := Rect2(rect.position + Vector2(7.0, 7.0), Vector2(19.0, 17.0))
	draw_rect(key_box, TRACK)
	draw_string(font, key_box.position + Vector2(5.6, 12.5), KEYS[slot], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CREAM)
	_draw_glyph(slot, rect.position + Vector2(17.0, 43.0), accent if not locked or powered else DIM)
	var name_color := CREAM if not locked or powered else DIM
	var title_size := 14 if slot == BURST_SLOT else 16
	draw_string(font, rect.position + Vector2(34.0, 29.0), NAMES[slot], HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, name_color)
	draw_string(font, rect.position + Vector2(34.0, 48.0), _status(slot, wait), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, accent if not locked or powered else DIM)
	if slot == BURST_SLOT:
		var meter: float = skills.burst_left / BURST_DURATION if skills.burst_left > 0.0 else skills.meter * 0.01
		var bar := Rect2(rect.position + Vector2(8.0, 55.0), Vector2(rect.size.x - 16.0, 4.0))
		draw_rect(bar, TRACK)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(meter, 0.0, 1.0), bar.size.y)), GOLD)
	else:
		draw_line(rect.position + Vector2(33.0, 56.0), rect.position + Vector2(rect.size.x - 9.0, 56.0), TRACK, 1.0)

func _draw_glyph(slot: int, center: Vector2, color: Color) -> void:
	match slot:
		0:
			draw_arc(center, 7, 0.0, TAU, 20, color, 1.3, true)
			for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_line(center + axis * 5.0, center + axis * 10.0, color, 1.4, true)
		1:
			draw_colored_polygon(_translated(center, [Vector2(-7, 5), Vector2(-5, -1), Vector2(1, -9), Vector2(2, -3), Vector2(7, 1), Vector2(4, 7), Vector2(-1, 8)]), color)
			draw_colored_polygon(_translated(center, [Vector2(-3, 5), Vector2(0, -1), Vector2(3, 4), Vector2(1, 7)]), INK)
		2:
			draw_arc(center, 7, -2.7, 2.2, 18, color, 1.6, true)
			draw_colored_polygon(_translated(center, [Vector2(-8, 3), Vector2(-1, 8), Vector2(-8, 10)]), color)
		3, 8:
			for shift in [-4, 2]:
				var tip := center + Vector2(float(shift) + 5.0, 0.0)
				draw_polyline(PackedVector2Array([tip + Vector2(-5.0, -6.0), tip, tip + Vector2(-5.0, 6.0)]), color, 1.8, true)
		4:
			draw_colored_polygon(_translated(center, [Vector2(-8, 7), Vector2(1, -7), Vector2(8, -8), Vector2(7, -1), Vector2(-6, 9)]), color)
			draw_line(center + Vector2(-7, 0), center + Vector2(1, 8), CREAM, 1.4, true)
		5:
			var points := _translated(center, [Vector2(-7, -7), Vector2(7, -7), Vector2(5, 3), Vector2(0, 9), Vector2(-5, 3), Vector2(-7, -7)])
			draw_polyline(points, color, 1.6, true)
			draw_line(center + Vector2(0, -4), center + Vector2(0, 5), color, 1.2, true)
		6:
			var star := _translated(center, [Vector2(0,-10), Vector2(2,-3), Vector2(9,0), Vector2(2,3),
				Vector2(0,9), Vector2(-2,3), Vector2(-9,0), Vector2(-2,-3)])
			draw_colored_polygon(star, color)
			draw_circle(center, 2.4, CREAM, true)
		7:
			for y in [-5, 0, 5]:
				var p := center + Vector2(float(y) * 0.42, y)
				draw_line(p + Vector2(-6, 0), p + Vector2(6, 0), color, 1.7, true)

func _translated(center: Vector2, points: Array) -> PackedVector2Array:
	var transformed := PackedVector2Array()
	for point in points:
		transformed.append(center + point)
	return transformed
