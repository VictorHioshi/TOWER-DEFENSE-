extends Node2D
## Non-modal edge controls. Only visible cards receive pointer presses.

const DISPLAY := preload("res://drearia_display.gd")
const SLOT_COUNT := 9
const BURST_SLOT := 6
const SKILL_SIZE := Vector2(72.0, 82.0)
const SLOT_ORIGINS: Array[Vector2] = [
	Vector2(24,142), Vector2(24,228), Vector2(24,314),
	Vector2(1184,142), Vector2(1184,228), Vector2(1184,314),
	Vector2(1087,21), Vector2(1001,102), Vector2(1090,102),
]
const BURST_SIZE := Vector2(169.0, 70.0)
const BURST_DURATION := 9.0
const ICON_ATLAS: Texture2D = preload("res://assets/crimson/alise_iconos.jpg")
# 1344 × 756 original; each region includes the gold frame, not its sheet caption.
const ICON_REGIONS: Array[Rect2i] = [
	Rect2i(164, 344, 174, 174), # 05 Retícula
	Rect2i(444, 344, 174, 174), # 06 Ascuas
	Rect2i(725, 344, 174, 174), # 07 Recarga
	Rect2i(1006, 344, 174, 174), # 08 Danza
	Rect2i(725, 143, 174, 174), # 03 Ejecución
	Rect2i(585, 545, 174, 174), # 10 Escudo
	Rect2i(866, 545, 174, 174), # 11 Encarnación Carmesí
	Rect2i(303, 545, 174, 174), # 09 Ráfaga
	Rect2i(444, 143, 174, 174), # 02 Embestida
]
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
	"Retícula de Ataque Carmesí · El último impacto marca al objetivo. Tu siguiente bala contra él suma daño.",
	"Lluvia de Ascuas · Cuatro impactos y un campo de fuego: daña a quienes se quedan.",
	"Recarga Infernal · Balas de fuego más fuertes y rápidas; recorta los tiempos de recarga.",
	"Danza de Disparos 360° · Tres barridos a corta distancia que se mueven contigo.",
	"Ejecución de Ceniza · Golpe concentrado. Remata con más fuerza al cuarto de vida.",
	"Escudo de Fuego Áurico-Carmesí · Bloquea un golpe y devuelve fuego hacia el lado del ataque.",
	"Encarnación Carmesí · Llena la barra con golpes. Enciende a los enemigos presentes durante 9 s.",
	"Ráfaga de Cañones · Dos cañones incendian la línea del enemigo, incluso en el aire.",
	"Embestida Carmesí · Atraviesa rivales cercanos en tierra o aire; requiere un dash disponible."
]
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
var action_outcome := 0
var refresh_left := 0.0
var display_hash := 0
var link_slot := -1
var link_clock := 0.0
var pressed_pointer_frame := -1
var pressed_pointer_slot := -1

func _ready() -> void:
	skills = get_node_or_null(skills_path)
	set_process(is_instance_valid(skills))
	set_process_input(is_instance_valid(skills))
	get_viewport().size_changed.connect(_resize_cards)
	if is_instance_valid(skills) and skills.has_signal(&"input_cast_resolved"):
		skills.input_cast_resolved.connect(_input_result)

func refresh_equipped_powers() -> void:
	hovered_slot = -1
	last_slot = -1
	selection_left = 0.0
	link_slot = -1
	pressed_pointer_slot = -1
	pressed_pointer_frame = -1
	refresh_left = 0.0
	queue_redraw()

func _resize_cards() -> void:
	hovered_slot = -1
	queue_redraw()
	queue_redraw()

func _uses_equip_slots() -> bool:
	return is_instance_valid(skills) and skills.has_method(&"skill_equipped") and skills.motor.fixed_weapon_loadout()

func slot_rect(slot: int) -> Rect2:
	if slot < 0 or slot >= SLOT_COUNT:
		return Rect2()
	var size := BURST_SIZE if slot == BURST_SLOT else SKILL_SIZE
	var dock_slot := slot
	if slot < BURST_SLOT and _uses_equip_slots():
		dock_slot = skills.motor.equipped_skill_slots.find(slot)
		if dock_slot < 0:
			return Rect2()
	return DISPLAY.dock(Rect2(SLOT_ORIGINS[dock_slot], size), get_viewport_rect().size, dock_slot >= 3, false)

func is_slot_visible(slot: int) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	if is_instance_valid(skills) and skills.has_method(&"skill_on_bar"):
		return skills.skill_on_bar(IDS[slot])
	return slot <= BURST_SLOT or (is_instance_valid(skills) and skills.burst_left > 0.0)

func skill_icon_region(slot: int) -> Rect2i:
	return ICON_REGIONS[slot] if slot >= 0 and slot < SLOT_COUNT else Rect2i()

func slot_at(point: Vector2) -> int:
	for slot in SLOT_COUNT:
		if is_slot_visible(slot) and slot_rect(slot).has_point(point):
			return slot
	return -1

func _slot_from_number(key_slot: int) -> int:
	if _uses_equip_slots():
		var loadout: Array[int] = skills.motor.equipped_skill_slots
		return loadout[key_slot] if key_slot < loadout.size() else -1
	return key_slot

func _key_slot(key: Key) -> int:
	match key:
		KEY_1, KEY_KP_1: return _slot_from_number(0)
		KEY_2, KEY_KP_2: return _slot_from_number(1)
		KEY_3, KEY_KP_3: return _slot_from_number(2)
		KEY_4, KEY_KP_4: return _slot_from_number(3)
		KEY_5, KEY_KP_5: return _slot_from_number(4)
		KEY_6, KEY_KP_6: return _slot_from_number(5)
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
	if skills.has_method(&"request_input_cast"):
		return skills.request_input_cast(IDS[slot]) == 2
	action_succeeded = bool(skills.try_cast(IDS[slot]))
	action_outcome = 2 if action_succeeded else 0
	last_slot = slot
	selection_left = 2.4
	action_result = "Activada" if action_succeeded else _locked_reason(slot)
	queue_redraw()
	return action_succeeded

func _input_result(id: StringName, outcome: int, reason: String) -> void:
	last_slot = IDS.find(id)
	action_outcome = outcome
	action_succeeded = outcome == 2
	selection_left = 0.95
	action_result = reason
	queue_redraw()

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
	link_clock = fposmod(link_clock + delta,0.84)
	refresh_left -= delta
	if refresh_left > 0.0:
		return
	refresh_left = 0.055
	var next_link := IDS.find(skills.suggested_link_skill()) if skills.has_method(&"suggested_link_skill") else -1
	if not is_slot_visible(next_link):
		next_link = -1
	if next_link != link_slot:
		link_clock = 0.0
	link_slot = next_link
	var snapshot := PackedInt32Array([
		int(skills.meter), int(ceilf(skills.burst_left * 10.0)), int(ceilf(skills.shield_left * 10.0)),
		int(ceilf(skills.reload_left * 10.0)), int(selection_left > 0.0),
		int(slot_at(get_local_mouse_position())>=0), link_slot, int(link_clock*35.0) if link_slot>=0 else 0
	])
	if skills.has_method(&"cast_lock_reason"):
		snapshot.append(hash(skills.cast_lock_reason(&"embestida")))
		snapshot.append(hash(skills.queued_skill))
	if skills.has_method(&"marked_enemy"):
		snapshot.append(int(ceilf(skills.mark_left * 10.0)))
		snapshot.append(int(ceilf(skills.scorch_left * 10.0)))
		snapshot.append(int(skills.dance_left > 0.0))
		snapshot.append(int(skills.counter_left > 0.0))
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
	if slot == 8 and skills.has_method(&"cast_lock_reason"):
		return not skills.cast_lock_reason(IDS[slot]).is_empty()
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
	if skills.has_method(&"marked_enemy"):
		if slot == 0 and skills.mark_left > 0.0:
			return "MARCADO"
		if slot == 1 and skills.scorch_left > 0.0:
			return "CAMPO %.1fs" % _rounded_time(skills.scorch_left)
		if slot == 3 and skills.dance_left > 0.0:
			return "GIRANDO"
		if slot == 5 and skills.counter_left > 0.0:
			return "CONTRAGOLPE"
	if slot == 2 and skills.reload_left > 0.0:
		return "ACTIVA · %.1fs" % _rounded_time(skills.reload_left)
	if slot == 5 and skills.shield_left > 0.0:
		return "ACTIVO · %.1fs" % _rounded_time(skills.shield_left)
	if wait > 0.0:
		return "%.1fs" % _rounded_time(wait)
	if slot == 8 and _is_locked(slot,wait):
		var reason: String = skills.cast_lock_reason(IDS[slot])
		if reason.begins_with("Ponte"):
			return "DE PIE"
		return "SIN AIRE" if reason.begins_with("Sin") else "ESPERA DASH"
	return "LISTA"

func _draw() -> void:
	if not is_instance_valid(skills):
		return
	var font := ThemeDB.fallback_font
	for slot in SLOT_COUNT:
		if is_slot_visible(slot):
			_draw_slot(slot, font)

	var active_info := hovered_slot if is_slot_visible(hovered_slot) else -1
	if not _uses_equip_slots() and active_info < 0 and selection_left > 0.0 and last_slot >= 0 and not is_slot_visible(last_slot):
		# A keyboard press for a Burst-only (currently hidden) action still
		# needs feedback; visible touch cards stay entirely inside their rails.
		active_info = last_slot
	if active_info >= 0:
		_draw_detail(font, active_info)

func _draw_detail(font: Font, slot: int) -> void:
	# A temporary caption stays left of the boss HUD, never across the fight.
	var parts := DETAILS[slot].split(" · ", true, 1)
	var title := parts[0]
	var description := parts[1] if parts.size() > 1 else ""
	var feedback := ""
	if slot == last_slot and selection_left > 0.0:
		feedback = action_result
	var font_width := maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x,
		font.get_string_size(description, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	var rail := Rect2(24.0, 21.0, minf(maxf(font_width + 28.0, 184.0), 600.0), 53.0 if feedback.is_empty() else 72.0)
	_draw_plate(rail, DARK, BORDER, 6.0, 1.0)
	_draw_fit_text(font, rail.position + Vector2(12.0, 20.0), title, 16, rail.size.x - 24.0, CREAM)
	_draw_fit_text(font, rail.position + Vector2(12.0, 40.0), description, 13, rail.size.x - 24.0, DIM)
	if not feedback.is_empty():
		_draw_fit_text(font, rail.position + Vector2(12.0, 59.0), feedback, 13, rail.size.x - 24.0, GOLD if action_succeeded else ROSE)

func _draw_slot(slot: int, font: Font) -> void:
	var rect := slot_rect(slot)
	var wait: float = skills.cooldown_left(IDS[slot])
	var locked := _is_locked(slot, wait)
	var recent := slot == last_slot and selection_left > 0.0
	var queued: bool = skills.has_method(&"request_input_cast") and skills.queued_skill == IDS[slot]
	var active: bool = ((slot==2 and skills.reload_left>0.0) or (slot==5 and skills.shield_left>0.0)
		or (slot==BURST_SLOT and skills.burst_left>0.0))
	var linked: bool = slot == link_slot and not locked and not queued and skills.suggested_link_skill() == IDS[slot]
	var focused := slot == hovered_slot or recent or queued
	var accent := GOLD if slot >= BURST_SLOT else Color("#ffd17d") if slot==2 else Color("#8ee8df") if slot==5 else ROSE
	var edge := (GOLD if queued else Color("#fc889b")) if recent and action_outcome != 2 else accent
	var awake := active or focused or not locked
	if linked:
		var pulse := 0.5 + 0.5*cos(link_clock/0.84*TAU)
		_draw_plate(rect.grow(3), Color.TRANSPARENT, Color("#ffab50",0.35+0.45*pulse), 8.0, 5.0)
		_draw_plate(rect, Color("#3b222b"), Color("#ffdf91"), 7.0, 2.75)
	else:
		_draw_plate(rect, INK.lightened(0.065) if focused else DARK, edge if awake else BORDER, 7.0, 2.1 if active or focused else 1.25)
	var icon_tint := Color(0.58, 0.51, 0.54) if locked and not active else Color.WHITE
	var icon_size := 56.0 if slot == BURST_SLOT else 52.0
	var icon := Rect2(rect.position + Vector2(7.0 if slot == BURST_SLOT else 10.0, 6.0), Vector2(icon_size, icon_size))
	draw_texture_rect_region(ICON_ATLAS, icon, Rect2(skill_icon_region(slot)), icon_tint, false, true)
	if slot == 5 and active and skills.has_method(&"request_input_cast") and skills.shield_charges > 1:
		var charge := Rect2(icon.position + Vector2(3,3),Vector2(17,13))
		draw_rect(charge,INK)
		_draw_centered(font,charge.position+Vector2(8.5,10.5),"x2",10,CREAM)
	var key_box := Rect2(Vector2(rect.end.x - 16.0, rect.position.y + 4.0), Vector2(13.0, 14.0))
	draw_rect(key_box, TRACK)
	var key_label := KEYS[slot]
	if slot < BURST_SLOT and _uses_equip_slots():
		key_label = str(skills.motor.equipped_skill_slots.find(slot)+1)
	_draw_centered(font, key_box.position + Vector2(6.5, 10.5), key_label, 11, CREAM)

	if slot == BURST_SLOT:
		_draw_burst_status(rect, font, wait, active or not locked)
		if queued:
			_draw_fit_text(font,rect.position+Vector2(72,14),"EN ESPERA",10,91,GOLD)
		return

	var center_x := rect.get_center().x
	_draw_centered(font, Vector2(center_x, rect.position.y + 68.0), NAMES[slot], 12, CREAM if not locked else DIM)
	var status := "ENLACE  ›" if linked else _status(slot, wait)
	if status.begins_with("ACTIV"):
		status = status.replace("ACTIVO · ", "ACT. ").replace("ACTIVA · ", "ACT. ")
	if queued:
		status = "EN ESPERA"
	elif not linked and recent and action_outcome==0 and wait<=0.0 and not locked:
		status = "NO LISTA"
	var meter := Rect2(icon.end.x-3.0,icon.position.y+4.0,2.0,43.0)
	if active or wait>0.0:
		var fraction := 1.0
		if active:
			fraction = skills.reload_left/3.2 if slot==2 else clampf(skills.shield_left/4.1,0.0,1.0)
		elif skills.has_method(&"cast_lock_reason"):
			fraction = 1.0-wait/float(skills.COOLDOWNS[IDS[slot]])
		draw_rect(meter, TRACK)
		draw_rect(Rect2(meter.position+Vector2(0.0,meter.size.y*(1.0-fraction)),Vector2(2.0,meter.size.y*fraction)),accent)
	var effect_readout := status.begins_with("CAMPO") or status in ["MARCADO","GIRANDO","CONTRAGOLPE"]
	_draw_centered(font, Vector2(center_x, rect.position.y + 78.0), status, 9 if status == "CONTRAGOLPE" else 10,
		Color("#ffdf91") if linked else (accent if active or queued or not locked or effect_readout else DIM))

func _draw_burst_status(rect: Rect2, font: Font, wait: float, powered: bool) -> void:
	var text_x := rect.position.x + 72.0
	_draw_fit_text(font, Vector2(text_x, rect.position.y + 29.0), "Crimson Burst", 14, 90.0, CREAM)
	_draw_fit_text(font, Vector2(text_x, rect.position.y + 47.0), _status(BURST_SLOT, wait), 12, 90.0, GOLD if powered else DIM)
	var meter: float = skills.burst_left / BURST_DURATION if skills.burst_left > 0.0 else skills.meter * 0.01
	var bar := Rect2(Vector2(text_x, rect.position.y + 55.0), Vector2(86.0, 5.0))
	draw_rect(bar, TRACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(meter, 0.0, 1.0), bar.size.y)), GOLD)

func _draw_plate(rect: Rect2, fill: Color, edge: Color, d: float, width: float) -> void:
	var shape := PackedVector2Array([
		rect.position + Vector2(0, d), rect.position + Vector2(d, 0),
		rect.position + Vector2(rect.size.x - d, 0), rect.position + Vector2(rect.size.x, d),
		rect.end - Vector2(0, d), rect.end - Vector2(d, 0),
		rect.position + Vector2(d, rect.size.y), rect.position + Vector2(0, rect.size.y - d)
	])
	draw_colored_polygon(shape, fill)
	shape.append(shape[0])
	draw_polyline(shape, edge, width, true)

func _draw_centered(font: Font, at: Vector2, label: String, size: int, color: Color) -> void:
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, at - Vector2(width * 0.5, 0.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw_fit_text(font: Font, at: Vector2, label: String, preferred_size: int, width: float, color: Color) -> void:
	var fit := preferred_size
	while fit > 10 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > width:
		fit -= 1
	draw_string(font, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fit, color)
