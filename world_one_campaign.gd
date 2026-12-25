extends Node2D
## A separate game director; the original Cathedral scene remains usable.
const DREARIA := preload("res://training.tscn")
const STAGE_LAYOUT := preload("res://world_one_stage.gd")
const PROGRESS_PANEL := preload("res://alise_progression_panel.gd")
const LOBBY := preload("res://world_one_lobby.gd")
const LANCER_SUPPORT := preload("res://alise_lancer_support.gd")
const DEBRIEF := preload("res://world_one_debrief.gd")
const LOADING := preload("res://world_one_loading.gd")
const FINALE := preload("res://plaza_final_golem.gd")
const FINALE_MAP := 4
const PRACTICE_TARGETS := ["Catedral", "Lancero", "Acorazado", "Grifo"]
const PRACTICE_WEAPONS := ["Pistolas", "Rifle", "Magnum"]
const PRACTICE_VARIANTS := [-1, 0, 2, 1]
const MAPS := [
	["Arena de práctica","Catedral de Drearia"],
	["1-1","Puerta del Alba"],
	["1-2","Viaducto de las Cascadas"],
	["1-3","Ruinas de los Guardianes"],
	["1-4","Plaza del Sol"]]
const MISSION_GOALS := [
	"",
	"Supera 3 oleadas (20 esbirros) y alcanza la salida.",
	"Reúne los sellos, derrota a las patrullas y vence al Capitán de Marfil.",
	"Recoge los sellos y vence al Grifo Alfa.",
	"Abre la plaza y derrota al Gólem del Sol.",
]
const EXIT_X := 2030.0
const PATROL_VARIANTS := [0,1,0,1,2]
const PATROL_HEALTH := [350,350,350,500,500]
const WAVE_COUNTS := [5,6,9]
const WAVE_GAP := 0.36
# Variant, vitality. The final entry is the sole elite.
# Centinela and Pantera take two duplicate lancer slots in wave 2; original first wave
# stays intact for the combat/tutorial contract and all legacy weapon tests.
const REINFORCEMENTS := [
	[[0,350],[1,350],[2,430],[3,350],[1,410],[4,350]],
	[[1,390],[0,350],[2,440],[0,370],[1,450],[0,390],[1,500],[0,400],[2,500]],
]
# Traversal patrols use relative positions so a shorter map preserves cadence.
# [position fraction, fighter variant, HP]; each fight is a regular esbirro.
const TRAVERSAL_PATROLS := {
	2:[[0.21,0,115],[0.49,1,130],[0.76,5,145]],
	3:[[0.17,1,125],[0.38,0,140],[0.61,6,150],[0.83,2,180],[0.94,7,420]],
	4:[[0.17,0,140],[0.39,1,150],[0.62,2,175],[0.84,1,190]]
}
# One boss closes 1-2 and 1-3 once every seal and patrol is done.
const STAGE_BOSSES := {
	2:{"variant":0,"hp":1050},
	3:{"variant":1,"hp":1400},
}
const PATROL_WAKE_RANGE := 400.0
const ACTIVE_CAP := 2
const PATROL_RECOVER := 0.40
const GOLD := Color("#e8b67f")
const PALE := Color("#fff0d9")
@export var start_in_lobby := false
var lobby: Control
var departure: Control
var loading_map := false
var combat_menu_back: Button
var lobby_hud: VBoxContainer
var current_map := -1
var debrief: PanelContainer
var mission_cards: Array[Label] = []
var mission_elapsed := 0.0
var mission_xp_start := 0
var mission_level_start := 1
var mission_passives_start := 0
# Test fixtures may opt out of the new equipment rules without changing production.
var weapon_specializations_enabled := true
var practice_panel: PanelContainer
var practice_button: Button
var practice_target := 0
var practice_guard_age := 0.0
var practice_weapon := 0
var practice_mastered := false
var practice_choice_labels: Array[Button] = []
var practice_weapon_buttons: Array[Button] = []
var practice_mastery_button: Button
var practice_start_button: Button
var arena: Node2D
var alise: CharacterBody2D
var boss: Node
var shown_patrol_hud: Node2D
var picked := 0
var defeated := 0
var clear_wait := 0.0
var won := false
var cleared: Dictionary
var roaming_patrol: Array[Dictionary] = []
var live_foes: Array[Dictionary] = []
var next_patrol := 0
var wave_number := 0
var wave_gap_left := WAVE_GAP
var primary_foe: Node
var patrol_engaged := false
var seals: Array[Node2D] = []
var gate: Node2D
var title_label: Label
var status_label: Label
var next_button: Button
var reward_button: Button
var reward_panel: PanelContainer
var final_golem: Node2D
var final_golem_defeated := false
var soberano: Node2D
var soberano_defeated:=false
var soberano_arrival_left:=0.0
var stage_boss: Node2D
var stage_boss_defeated := false
var menu: PanelContainer
var progression_panel
var progress_button: Button
var xp_toast: Label
var xp_toast_timer: Timer
var xp_toast_amount := 0
@onready var progression = get_node("/root/Progression")

class TrailMark extends Node2D:
	var taken := false
	var gate_mode := false
	var unlocked := false
	var ink := Color("#72dbc9")

	func _draw() -> void:
		if taken:
			return
		if gate_mode:
			var gold := Color("#efc58d") if unlocked else Color("#b997c2")
			var portal := PackedVector2Array([Vector2(-17,0),Vector2(-17,-54),Vector2(0,-75),Vector2(17,-54),Vector2(17,0)])
			draw_polyline(portal,Color("#251f38"),8.0,true)
			draw_polyline(portal,gold,2.5,true)
			draw_line(Vector2(-24,0),Vector2(24,0),gold,2.0,true)
			if unlocked:
				draw_circle(Vector2(0,-26),15.0,Color(gold,0.18),true)
				draw_colored_polygon(PackedVector2Array([Vector2(-7,-31),Vector2(7,-31),Vector2(0,-18)]),gold)
		else:
			draw_circle(Vector2.ZERO,23.0,Color(ink,0.17),true)
			var shape := PackedVector2Array([Vector2(0,-12),Vector2(9,0),Vector2(0,12),Vector2(-9,0)])
			draw_colored_polygon(shape,Color("#205556"))
			draw_polyline(PackedVector2Array([shape[0],shape[1],shape[2],shape[3],shape[0]]),ink,2.4,true)
			draw_circle(Vector2.ZERO,2.5,Color("#f0fff3"))

func _ready() -> void:
	make_hud()
	if start_in_lobby:
		_open_lobby()
	else:
		play_map(1)

func make_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_toast = note("",14,Color("#ffd7a0"))
	xp_toast.name = "AliseXpToast"
	frame.add_child(xp_toast)
	xp_toast.position = Vector2(120,30)
	xp_toast.custom_minimum_size.x = 150.0
	xp_toast.hide()
	xp_toast_timer = Timer.new()
	xp_toast_timer.one_shot = true
	xp_toast_timer.wait_time = 1.9
	add_child(xp_toast_timer)
	xp_toast_timer.timeout.connect(func():
		xp_toast_amount = 0
		xp_toast.hide())
	progression.xp_gained.connect(_show_xp_toast)
	var dock := VBoxContainer.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	# Keep the route header beside (not on top of) the boss health bar.
	dock.offset_left = 286
	dock.offset_right = 620
	dock.offset_top = 12
	lobby_hud = dock
	dock.add_to_group(&"burst_veil")
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	title_label = note("",15,GOLD)
	dock.add_child(title_label)
	var strip := HBoxContainer.new()
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_child(strip)
	var maps := button("Mapas  ·  M")
	maps.name = "OpenWorldMaps"
	maps.pressed.connect(toggle_menu)
	strip.add_child(maps)
	progress_button = button("")
	progress_button.name = "OpenAliseProgression"
	progress_button.pressed.connect(toggle_progression)
	strip.add_child(progress_button)
	reward_button = button("Premio 1-4")
	reward_button.pressed.connect(_show_finale_reward)
	strip.add_child(reward_button)
	practice_button = button("Ajustes de práctica")
	practice_button.name = "PracticeOptions"
	practice_button.pressed.connect(_open_practice)
	strip.add_child(practice_button)
	practice_button.hide()
	progression.changed.connect(_refresh_progress_button)
	_refresh_progress_button()
	status_label = note("",14,PALE)
	dock.add_child(status_label)
	var xp_meter := preload("res://alise_xp_meter.gd").new()
	dock.add_child(xp_meter)
	next_button = button("Siguiente  →")
	next_button.visible = false
	dock.add_child(next_button)
	next_button.pressed.connect(advance)

	menu = PanelContainer.new()
	menu.name = "WorldMapMenu"
	menu.add_theme_stylebox_override("panel",box(Color("#171321"), Color("#b78b67"), 1, 13))
	frame.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.offset_left = -590 if start_in_lobby else -235
	menu.offset_right = 590 if start_in_lobby else 235
	menu.offset_top = -244
	menu.offset_bottom = 244
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,18)
	menu.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",10)
	margin.add_child(col)
	col.add_child(note("EXPEDICIONES  ·  MUNDO I" if start_in_lobby else "MAPAS  ·  MUNDO I",22,GOLD))
	col.add_child(note("Selecciona una misión. La XP de combate se suma a la de salida.",14,PALE) if start_in_lobby else note("Selecciona una etapa  ·  M para volver",14,PALE))
	var mission_grid := GridContainer.new()
	if start_in_lobby:
		mission_grid.columns = 4
		mission_grid.add_theme_constant_override("h_separation",12)
		mission_grid.add_theme_constant_override("v_separation",10)
		col.add_child(mission_grid)
	for i in range(MAPS.size()):
		var caption := "Entrenamiento  ·  Probar armas y poderes" if i==0 else "%s   ·   %s" % [MAPS[i][0],MAPS[i][1]]
		var row := button(caption)
		row.name = "WorldMap%d" % i
		row.custom_minimum_size.y = 43
		if i == 0:
			row.pressed.connect(_open_practice)
		else:
			row.pressed.connect(_depart.bind(i))
		if start_in_lobby and i > 0:
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var face := box(Color("#241628"),Color("#c98f6a"),0,3)
			face.border_width_bottom = 3
			face.set_content_margin_all(9)
			card.add_theme_stylebox_override("panel",face)
			mission_grid.add_child(card)
			var stack := VBoxContainer.new()
			stack.add_theme_constant_override("separation",7)
			card.add_child(stack)
			var view := TextureRect.new()
			view.texture = load(LOBBY.MAP_PREVIEWS[i])
			view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			view.custom_minimum_size = Vector2(250,150)
			view.mouse_filter = Control.MOUSE_FILTER_STOP
			view.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
					_depart(i))
			stack.add_child(view)
			var plaque: Label = note(MAPS[i][0],26,PALE)
			plaque.add_theme_font_override("font",LOBBY.DISPLAY_FONT)
			view.add_child(plaque)
			plaque.position = Vector2(10,106)
			row.text = MAPS[i][1]
			row.add_theme_font_size_override("font_size",15)
			var intro := note(MISSION_GOALS[i],15,PALE)
			intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			intro.custom_minimum_size = Vector2(250,66)
			intro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var reward := note("",13,GOLD)
			reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			reward.custom_minimum_size = Vector2(250,38)
			mission_cards.append(reward)
			stack.add_child(row)
			stack.add_child(intro)
			stack.add_child(reward)
		else:
			col.add_child(row)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation",10)
	col.add_child(footer)
	var tree_button := button("Árbol de habilidades")
	tree_button.name = "OpenAbilityTree"
	tree_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_button.pressed.connect(toggle_progression)
	footer.add_child(tree_button)
	var close := button("Volver al juego")
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(toggle_menu)
	footer.add_child(close)
	combat_menu_back = close
	if start_in_lobby:
		var home := button("Inicio  ·  Salir de esta partida")
		home.name = "ReturnToLobby"
		home.pressed.connect(func(): call_deferred("_open_lobby"))
		col.add_child(home)
		menu.offset_bottom += 36
	menu.hide()
	progression_panel = PROGRESS_PANEL.new()
	frame.add_child(progression_panel)
	progression_panel.prepare(self)
	_build_finale_reward(frame)
	_build_practice(frame)
	if start_in_lobby:
		debrief = DEBRIEF.new()
		frame.add_child(debrief)
		debrief.prepare(self)
		debrief.continue_requested.connect(advance)
		debrief.lobby_requested.connect(func(): call_deferred("_open_lobby"))
		lobby = LOBBY.new()
		frame.add_child(lobby)
		lobby.setup(self)
		frame.move_child(lobby,0)
		lobby.hide()
		var travel_layer := CanvasLayer.new()
		travel_layer.layer = 40
		add_child(travel_layer)
		departure = LOADING.new()
		travel_layer.add_child(departure)
		departure.prepare()
		progression.changed.connect(_refresh_mission_cards)
		_refresh_mission_cards()

func _open_lobby() -> void:
	if is_instance_valid(arena):
		remove_child(arena)
		arena.queue_free()
		arena = null
	var manager := get_node_or_null("/root/VFXManager")
	if is_instance_valid(manager):
		manager.reset_effects()
	current_map = -1
	lobby_hud.hide()
	xp_toast.hide()
	menu.hide()
	practice_panel.hide()
	progression_panel.hide()
	reward_panel.hide()
	debrief.hide()
	lobby.show_home()
	_sync_lobby()

func _open_lobby_maps() -> void:
	if is_instance_valid(lobby) and lobby.visible and lobby.selected_hero == &"alise":
		toggle_menu()

func _refresh_mission_cards() -> void:
	for i in mission_cards.size():
		var id := i+1
		var state := "Completada  ·  " if progression.mission_completed(id) else ""
		var prize := "%d XP de salida" % progression.dungeon_clear_xp(id)
		if id == FINALE_MAP:
			prize = "Premio solar + XP en la primera victoria"
		if progression.lancer_support_enabled:
			prize += "  ·  Lancero equipado"
		mission_cards[i].text = state+prize

func _sync_lobby() -> void:
	if not is_instance_valid(lobby):
		return
	var at_title := current_map < 0
	lobby_hud.visible = not at_title
	lobby.visible = at_title
	lobby.set_modal(menu.visible or practice_panel.visible or progression_panel.visible or reward_panel.visible)
	combat_menu_back.text = "Volver al lobby" if at_title else "Volver al juego"
	menu.find_child("ReturnToLobby",true,false).visible = not at_title
	progression_panel.find_child("CloseProgression",true,false).text = "Volver al inicio" if at_title else "Volver al juego  ·  P"

func _build_practice(frame: Control) -> void:
	practice_panel = PanelContainer.new()
	practice_panel.name = "PracticeMenu"
	practice_panel.add_theme_stylebox_override("panel",box(Color("#171321"),Color("#b78b67"),1,13))
	frame.add_child(practice_panel)
	practice_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	practice_panel.offset_left = -274
	practice_panel.offset_right = 274
	practice_panel.offset_top = -192
	practice_panel.offset_bottom = 192
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,18)
	practice_panel.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",11)
	margin.add_child(col)
	col.add_child(note("ENTRENAMIENTO",23,GOLD))
	col.add_child(note("Todas las habilidades libres. Aquí no se ganan XP ni puntos.",15,PALE))
	col.add_child(note("Blanco de práctica",15,GOLD))
	var targets := HBoxContainer.new()
	col.add_child(targets)
	for i: int in PRACTICE_TARGETS.size():
		var pick := button(PRACTICE_TARGETS[i])
		pick.name = "PracticeTarget%d" % i
		pick.custom_minimum_size.y = 44
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func(): practice_target=i; _refresh_practice())
		targets.add_child(pick)
		practice_choice_labels.append(pick)
	col.add_child(note("Arma temporal  ·  No cambia tu equipo guardado",15,GOLD))
	var arms := HBoxContainer.new()
	col.add_child(arms)
	for i: int in PRACTICE_WEAPONS.size():
		var pick := button(PRACTICE_WEAPONS[i])
		pick.name = "PracticeWeapon%d" % i
		pick.custom_minimum_size.y = 44
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func(): practice_weapon=i; _refresh_practice())
		arms.add_child(pick)
		practice_weapon_buttons.append(pick)
	practice_mastery_button = button("")
	practice_mastery_button.name = "PracticeMastery"
	practice_mastery_button.custom_minimum_size.y = 44
	practice_mastery_button.pressed.connect(func(): practice_mastered=not practice_mastered; _refresh_practice())
	col.add_child(practice_mastery_button)
	var control := HBoxContainer.new()
	col.add_child(control)
	practice_start_button = button("")
	practice_start_button.name = "ApplyPractice"
	practice_start_button.custom_minimum_size.y = 48
	practice_start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	practice_start_button.pressed.connect(func(): call_deferred("play_map",0))
	control.add_child(practice_start_button)
	var back := button("Volver")
	back.name = "ClosePractice"
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(_close_practice)
	control.add_child(back)
	practice_panel.hide()

func _open_practice() -> void:
	if current_map==0 and is_instance_valid(alise):
		practice_weapon = int(alise.weapon)
	menu.hide()
	progression_panel.hide()
	practice_panel.show()
	_refresh_practice()
	_update_arena_pause()

func _close_practice() -> void:
	practice_panel.hide()
	menu.visible = current_map>0
	_update_arena_pause()

func _refresh_practice() -> void:
	for i in PRACTICE_TARGETS.size():
		var choice := practice_choice_labels[i]
		choice.text = PRACTICE_TARGETS[i]
		choice.add_theme_stylebox_override("normal",
			box(Color("#60384a"),GOLD,1,7) if i==practice_target else box(Color("#2e2132"),Color("#976d66"),1,7))
	for i in PRACTICE_WEAPONS.size():
		var choice := practice_weapon_buttons[i]
		choice.text = PRACTICE_WEAPONS[i]
		choice.add_theme_stylebox_override("normal",
			box(Color("#60384a"),GOLD,1,7) if i==practice_weapon else box(Color("#2e2132"),Color("#976d66"),1,7))
	practice_mastery_button.text = "Maestría temporal: "+("activada" if practice_mastered else "sin mejora")
	practice_start_button.text = "Aplicar y recargar todo" if current_map==0 else "Comenzar con Burst lleno"

func _build_finale_reward(frame: Control) -> void:
	reward_panel = PanelContainer.new()
	reward_panel.name = "FinaleReward"
	reward_panel.add_theme_stylebox_override("panel",box(Color("#201421"),Color("#d29868"),1,15))
	frame.add_child(reward_panel)
	reward_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reward_panel.offset_left = -247
	reward_panel.offset_right = 247
	reward_panel.offset_top = -173
	reward_panel.offset_bottom = 173
	var pad := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		pad.add_theme_constant_override("margin_"+side,19)
	reward_panel.add_child(pad)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",9)
	pad.add_child(stack)
	stack.add_child(note("LEGADO DE LA PLAZA DEL SOL",22,GOLD))
	stack.add_child(note("Elige un legado permanente para Alise",15,PALE))
	for option: Array in [[&"fuego","Fuego del Sol","20% más del daño base mágico durante Burst"],
			[&"escudo","Escudo del Sol","Escudo dura 1,8 s más y detiene dos golpes"]]:
		var pick := button(option[1])
		pick.name = "Reward_"+String(option[0])
		pick.custom_minimum_size.y = 46
		var id: StringName = option[0]
		pick.pressed.connect(func(): _claim_finale_reward(id))
		stack.add_child(pick)
		stack.add_child(note(option[2],14,PALE))
	var dismiss := button("Elegir después")
	dismiss.pressed.connect(_close_finale_reward)
	stack.add_child(dismiss)
	reward_panel.hide()

func _show_finale_reward() -> void:
	if progression.finale_defeated and progression.finale_reward == &"" and is_instance_valid(reward_panel):
		menu.hide()
		progression_panel.hide()
		if is_instance_valid(debrief):
			debrief.hide()
		reward_panel.show()
		_update_arena_pause()

func _close_finale_reward() -> void:
	reward_panel.hide()
	if is_instance_valid(debrief) and won and current_map == FINALE_MAP:
		debrief.show()
	_update_arena_pause()

func _claim_finale_reward(id: StringName) -> void:
	if not progression.choose_finale_reward(id):
		return
	_close_finale_reward()
	var title := "Fuego del Sol" if id == &"fuego" else "Escudo del Sol"
	if current_map == FINALE_MAP and won:
		status_label.text = "Mundo I completado  ·  " + title
	else:
		xp_toast.text = title + " equipado"
		xp_toast.show()
		xp_toast_timer.start()

func _show_xp_toast(amount: int, level: int) -> void:
	xp_toast_amount += amount
	xp_toast.text = "+%d XP  ·  Nivel %d" % [xp_toast_amount,level]
	xp_toast.show()
	xp_toast_timer.start()

func _refresh_progress_button() -> void:
	if not is_instance_valid(progress_button):
		return
	reward_button.visible = progression.finale_defeated and progression.finale_reward == &""
	var available := "  ·  +%d" % progression.unspent_points() if progression.unspent_points() > 0 else ""
	progress_button.text = "Progreso Nv. %d  ·  P%s" % [progression.level,available]
	progress_button.visible = current_map!=0
	reward_button.visible = reward_button.visible and current_map!=0

func note(value: String, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_color_override("font_outline_color",Color("#282031"))
	label.add_theme_constant_override("outline_size",5)
	return label

func box(fill: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

func button(caption: String) -> Button:
	var result := Button.new()
	result.text = caption
	result.focus_mode = Control.FOCUS_NONE
	result.modulate = PALE
	result.add_theme_stylebox_override("normal",box(Color("#302238"),Color("#a57b6b"),1,8))
	result.add_theme_stylebox_override("hover",box(Color("#52304b"),GOLD,1,8))
	result.add_theme_stylebox_override("pressed",box(Color("#6c3950"),GOLD,1,8))
	return result

func _input(event: InputEvent) -> void:
	if loading_map:
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_instance_valid(reward_panel) and reward_panel.visible:
		if event.keycode == KEY_ESCAPE:
			_close_finale_reward()
		else:
			return
	elif is_instance_valid(debrief) and debrief.visible:
		if event.keycode == KEY_ESCAPE:
			call_deferred("_open_lobby")
		else:
			return
	elif is_instance_valid(practice_panel) and practice_panel.visible and event.keycode == KEY_ESCAPE:
		_close_practice()
	elif event.physical_keycode == KEY_M or event.keycode == KEY_M:
		toggle_menu()
	elif event.physical_keycode == KEY_P or event.keycode == KEY_P:
		toggle_progression()
	elif event.keycode == KEY_ESCAPE and is_instance_valid(progression_panel) and progression_panel.visible:
		toggle_progression()
	elif event.keycode == KEY_ESCAPE and menu and menu.visible:
		toggle_menu()
	else:
		return
	get_viewport().set_input_as_handled()

func _update_arena_pause() -> void:
	_sync_lobby()
	if not is_instance_valid(arena):
		return
	var overlay_open: bool = loading_map or menu.visible or (is_instance_valid(practice_panel) and practice_panel.visible) or (is_instance_valid(progression_panel) and progression_panel.visible) or (is_instance_valid(reward_panel) and reward_panel.visible) or (is_instance_valid(debrief) and debrief.visible)
	if overlay_open:
		var touch := arena.get_node_or_null("HUD/Touch")
		if touch != null:
			touch._clear_touches()
	arena.process_mode = Node.PROCESS_MODE_DISABLED if overlay_open else Node.PROCESS_MODE_INHERIT

func toggle_menu() -> void:
	if current_map < 0 and is_instance_valid(lobby) and lobby.selected_hero == &"":
		progression_panel.hide()
		practice_panel.hide()
		lobby.show_roster()
		_sync_lobby()
		return
	if reward_panel.visible:
		_close_finale_reward()
	if practice_panel.visible:
		practice_panel.hide()
		menu.show()
	else:
		menu.visible = not menu.visible
	if menu.visible and is_instance_valid(progression_panel):
		progression_panel.hide()
	_update_arena_pause()

func open_lobby_gear(tab: int) -> void:
	if current_map < 0 and not progression_panel.visible:
		toggle_progression()
		progression_panel.tabs.current_tab = tab

func apply_equipped_powers() -> void:
	# Changing skills while the tree pauses a run must not reload the arena,
	# refill anything or allow a buffered cast from an unequipped slot.
	if current_map <= 0 or not progression_panel.visible or not is_instance_valid(alise) or not alise.fixed_weapon_loadout():
		return
	alise.equipped_skill_slots.assign(progression.active_skills)
	alise.crimson_skills.refresh_equipped_powers()
	var hud := arena.get_node_or_null("HUD/CrimsonHUD")
	if is_instance_valid(hud):
		hud.refresh_equipped_powers()

func open_lobby_stats() -> void:
	if current_map < 0 and not progression_panel.visible:
		toggle_progression()
		progression_panel.show_stats()

func toggle_progression() -> void:
	if current_map == 0:
		if practice_panel.visible:
			_close_practice()
		else:
			_open_practice()
		return
	if reward_panel.visible:
		_close_finale_reward()
	if not is_instance_valid(progression_panel):
		return
	progression_panel.visible = not progression_panel.visible
	if progression_panel.visible:
		menu.hide()
		progression_panel.tabs.current_tab = 0
		progression_panel.refresh()
	_update_arena_pause()

func _depart(index: int) -> void:
	if loading_map or index <= 0 or index >= MAPS.size():
		return
	if not start_in_lobby:
		call_deferred("play_map",index)
		return
	loading_map = true
	departure.begin(index,"%s  ·  %s" % MAPS[index],progression.lancer_support_enabled)
	_update_arena_pause()
	# Leave one render opportunity before building the new arena. No minimum timer.
	await get_tree().process_frame
	await get_tree().process_frame
	play_map(index)
	loading_map = false
	departure.ready_to_enter()
	_update_arena_pause()

func play_map(index: int) -> void:
	if index < 0 or index >= MAPS.size():
		return
	if is_instance_valid(arena):
		# Remove old group members before installing another stage.
		remove_child(arena)
		arena.queue_free()
	var manager := get_node_or_null("/root/VFXManager")
	if is_instance_valid(manager):
		manager.reset_effects()
	current_map = index
	mission_elapsed = 0.0
	mission_xp_start = progression.total_xp
	mission_level_start = progression.level
	mission_passives_start = progression.earned_passive_points()
	if is_instance_valid(debrief):
		debrief.hide()
	if is_instance_valid(lobby):
		lobby.hide()
		lobby_hud.show()
	practice_button.visible = index==0
	_refresh_progress_button()
	practice_panel.hide()
	picked = 0
	won = false
	clear_wait = 0.0
	defeated = 0
	roaming_patrol.clear()
	live_foes.clear()
	next_patrol = 0
	wave_number = 0
	wave_gap_left = WAVE_GAP
	patrol_engaged = false
	seals.clear()
	gate = null
	final_golem = null
	final_golem_defeated = false
	soberano=null
	soberano_defeated=false
	soberano_arrival_left=0.0
	stage_boss = null
	stage_boss_defeated = false
	reward_panel.hide()
	menu.hide()
	if is_instance_valid(progression_panel):
		progression_panel.hide()
	arena = DREARIA.instantiate()
	var opponent: Node2D = arena.get_node("Golem")
	alise = arena.get_node("Alise")
	alise.mastery_enabled = weapon_specializations_enabled or index==0
	alise.practice_loadout = index==0
	alise.magazine.enabled = weapon_specializations_enabled or index==0
	practice_guard_age = 0.0
	if index==0:
		alise.weapon = practice_weapon
		alise.specialization_rank = int(practice_mastered)
		if practice_target>0:
			opponent.set_script(load("res://world_one_boss.gd"))
			opponent.position.x = alise.position.x+255.0
			opponent.configure_world_variant(PRACTICE_VARIANTS[practice_target],600)
	elif weapon_specializations_enabled:
		alise.weapon = progression.equipped_weapon
		alise.equipped_skill_slots = progression.active_skills.duplicate()
		alise.specialization_rank = progression.weapon_passive(alise.weapon)
	if index > 0:
		STAGE_LAYOUT.install(arena,index)
	if index > 0:
		opponent.set_script(load("res://world_one_boss.gd"))
	add_child(arena)
	if index>0:
		alise.get_node("CrimsonSkills").meter = 30.0
		alise.get_node("CrimsonSkills").might = 1.7
	if index==0:
		alise.get_node("CrimsonSkills").meter = 100.0
		if practice_target>0:
			opponent.set_physics_process(false)
			opponent._update_visual(0.0)
			opponent._update_hud()
	boss = opponent
	primary_foe = opponent
	if index > 0:
		_hide_foe(opponent)
	if index >= 2:
		var terrain = arena.get_node("WorldOneTerrain")
		var route: Array = terrain.route
		for slot: int in [1, floori(route.size()*0.5), route.size()-2]:
			var ledge: Vector4 = route[slot]
			var mark := TrailMark.new()
			# These objectives are part of the jump route, not props that
			# can all be swept up by running straight along the floor.
			mark.position = Vector2(ledge.x,ledge.y-50.0)
			arena.add_child(mark)
			seals.append(mark)
	if index > 0:
		gate = TrailMark.new()
		gate.gate_mode = true
		gate.position = Vector2(STAGE_LAYOUT.fit_stage_x(index,EXIT_X),610.0)
		arena.add_child(gate)
		if index == 1:
			for i in PATROL_VARIANTS.size():
				roaming_patrol.append({"variant":PATROL_VARIANTS[i],"hp":PATROL_HEALTH[i]})
			for wave in REINFORCEMENTS:
				for fighter in wave:
					roaming_patrol.append({"variant":fighter[0],"hp":fighter[1]})
			roaming_patrol.back()["elite"] = true
			_spawn_wave()
			_update_roaming_patrol(0.0)
		else:
			for entry: Array in TRAVERSAL_PATROLS[index]:
				var x := lerpf(alise.position.x,gate.position.x,float(entry[0]))
				roaming_patrol.append({"x":x,"variant":int(entry[1]),"hp":int(entry[2])})
	if index > 0 and start_in_lobby and progression.lancer_support_enabled:
		var ally := LANCER_SUPPORT.new()
		ally.hero = alise
		ally.director = self
		ally.floor_y = gate.position.y
		ally.limits = STAGE_LAYOUT.playable_bounds(index)+Vector2(36,-36)
		ally.position = Vector2(clampf(alise.position.x-106,ally.limits.x,ally.limits.y),ally.floor_y)
		alise.team_companion = ally
		arena.add_child(ally)
	var nav: String = ("Entrenamiento  ·  "+PRACTICE_TARGETS[practice_target]) if index==0 else "%s  ·  %s" % [MAPS[index][0],MAPS[index][1]]
	title_label.text = nav
	next_button.hide()
	refresh_goal()

func _hide_foe(actor: Node) -> void:
	actor.hide()
	actor.hud.hide()
	actor.boss_label.hide()
	actor.set_physics_process(false)
	actor.hp = 0
	actor.remove_from_group(&"training_boss")

func _spawn_wave() -> void:
	var count: int = WAVE_COUNTS[wave_number]
	# A fixed-spacing raster inside the actual stage walls leaves enough
	# distinct slots even with Alise's 125px no-spawn radius subtracted.
	var limits := STAGE_LAYOUT.playable_bounds(current_map)
	var center := clampf(alise.position.x,lerpf(limits.x,limits.y,0.28),lerpf(limits.x,limits.y,0.63))
	var slots := formation_slots(limits,alise.position.x,center,count)
	if slots.size() != count:
		push_error("Wave cannot fit safely inside its stage")
		return
	wave_number += 1
	wave_gap_left = WAVE_GAP
	for i in count:
		var encounter: Dictionary = roaming_patrol[next_patrol]
		encounter["x"] = slots[i]
		next_patrol += 1
		_spawn_foe(encounter,i)

static func formation_slots(limits: Vector2, hero_x: float, center: float, count: int) -> Array[float]:
	var available: Array[float] = []
	const STEP := 82.0
	const MARGIN := 90.0
	var segments := floori((limits.y-limits.x-2.0*MARGIN)/STEP)
	for i in range(segments+1):
		var x := limits.x+MARGIN+STEP*i
		if absf(x-hero_x)>=125.0:
			available.append(x)
	if count <= 0 or available.size() < count:
		return []
	var best := INF
	var chosen := 0
	for start in range(available.size()-count+1):
		var mean := (available[start]+available[start+count-1])*0.5
		if absf(mean-center)<best:
			best = absf(mean-center)
			chosen = start
	return available.slice(chosen,chosen+count)

func _spawn_foe(encounter: Dictionary, wave_slot := -1) -> void:
	var actor: Node2D = Node2D.new()
	actor.name = "Esbirro%d" % next_patrol
	actor.set_script(load("res://world_one_boss.gd"))
	var x: float = encounter.x
	actor.position = Vector2(x,gate.position.y)
	actor.facing = -1.0 if alise.position.x <= x else 1.0
	actor.configure_world_variant(encounter.variant,encounter.hp,encounter.get("elite",false))
	if wave_slot >= 0:
		actor.set_wave_arrival(wave_slot)
	var limits := STAGE_LAYOUT.playable_bounds(current_map)
	var right_limit := limits.y-35.0 if wave_slot >= 0 else gate.position.x-36.0
	# Segadora manifests within view, before a full warning and a committed sweep.
	# The regular patrol trigger and count remain unchanged.
	if encounter.variant==6:
		var ahead:=1.0 if x>=alise.position.x else -1.0
		x=clampf(alise.position.x+ahead*clampf(absf(x-alise.position.x),150.0,210.0),limits.x+35.0,right_limit)
		actor.position.x=x
		actor.facing=-1.0 if alise.position.x<=x else 1.0
	if wave_slot >= 0:
		# Flying units must leave their original spawn pocket to screen
		# the whole arena. Ground travel already uses the continuous lane.
		actor.set_roam_window(limits.x+35.0,right_limit)
	else:
		actor.set_roam_window(maxf(x-204.0,limits.x+35.0),minf(x+226.0,right_limit))
	arena.add_child(actor)
	actor.reset_physics_interpolation()
	actor.hud.hide()
	actor.boss_label.hide()
	live_foes.append({"node":actor,"fallen":0.0})

func _update_roaming_patrol(dt: float) -> void:
	var hud_owner: Node
	var near := INF
	var danger := false
	var recount := false
	for i in range(live_foes.size()-1,-1,-1):
		var entry := live_foes[i]
		var actor: Node2D = entry.node
		if actor.hp<=0:
			entry.fallen += dt
			if entry.fallen >= PATROL_RECOVER:
				arena.remove_child(actor)
				actor.queue_free()
				live_foes.remove_at(i)
				defeated += 1
				progression.gain_xp(progression.dungeon_foe_xp(current_map))
				recount = true
			continue
		# Keep the currently selected HUD visible; hide/show every physics
		# tick was invalidating font and canvas batches unnecessarily.
		var warning: bool = actor.forecast_progress()>=0.0
		var dx := absf(actor.position.x-alise.position.x)
		if (warning and not danger) or (warning==danger and dx<near):
			hud_owner = actor
			near = dx
			danger = warning
	while current_map!=1 and live_foes.size()<ACTIVE_CAP and next_patrol<roaming_patrol.size():
		var entry := roaming_patrol[next_patrol]
		if alise.position.x < float(entry.x)-PATROL_WAKE_RANGE:
			break
		next_patrol += 1
		_spawn_foe(entry)
		if not is_instance_valid(hud_owner):
			hud_owner = live_foes.back().node
	if current_map == 1 and live_foes.is_empty() and wave_number < WAVE_COUNTS.size():
		wave_gap_left = maxf(0.0,wave_gap_left-dt)
		if wave_gap_left == 0.0:
			_spawn_wave()
			hud_owner = live_foes.front().node
		refresh_goal()
	patrol_engaged = not live_foes.is_empty()
	boss = hud_owner if is_instance_valid(hud_owner) else primary_foe
	if not is_instance_valid(shown_patrol_hud) or shown_patrol_hud != hud_owner:
		if is_instance_valid(shown_patrol_hud):
			shown_patrol_hud.hud.hide()
			shown_patrol_hud.boss_label.hide()
		shown_patrol_hud = hud_owner
		if is_instance_valid(shown_patrol_hud):
			shown_patrol_hud.hud.show()
			shown_patrol_hud.boss_label.show()
			shown_patrol_hud._update_hud()
	if recount:
		refresh_goal()

func _spawn_final_golem() -> void:
	if is_instance_valid(final_golem) or final_golem_defeated:
		return
	var limits := STAGE_LAYOUT.playable_bounds(current_map)
	final_golem = FINALE.new()
	final_golem.name = "GolemDelSol"
	final_golem.position = Vector2(gate.position.x-118.0,610.0)
	final_golem.configure_finale(maxf(limits.x+44.0,gate.position.x-445.0),limits.y-55.0)
	arena.add_child(final_golem)
	final_golem.reset_physics_interpolation()
	boss = final_golem
	refresh_goal()

func _update_final_golem(dt:float) -> void:
	if not is_instance_valid(final_golem):
		if alise.position.x >= gate.position.x-470.0:
			_spawn_final_golem()
		return
	if not final_golem_defeated:
		boss = final_golem
		if final_golem.hp<=0:
			final_golem_defeated=true
			final_golem.remove_from_group(&"training_boss")
			final_golem.hud.hide()
			final_golem.health_bar.hide()
			final_golem.boss_label.hide()
			final_golem.hud.get_parent().hide()
			final_golem.set_physics_process(false)
			soberano_arrival_left=0.85
			refresh_goal()
		return
	if not is_instance_valid(soberano):
		soberano_arrival_left=maxf(0.0,soberano_arrival_left-dt)
		if soberano_arrival_left>0.0:return
		final_golem.hide() # Only after its genuine defeat; keep the actor and script.
		var limits:=STAGE_LAYOUT.playable_bounds(current_map)
		soberano=Node2D.new()
		soberano.name="SoberanoDelArcoSolar"
		soberano.set_script(load("res://world_one_boss.gd"))
		var spawn_x:=clampf(gate.position.x-105.0,limits.x+44.0,limits.y-55.0)
		if absf(spawn_x-alise.position.x)<130.0:
			spawn_x=clampf(alise.position.x-180.0,limits.x+44.0,limits.y-55.0)
		soberano.position=Vector2(spawn_x,gate.position.y)
		soberano.facing=-1.0 if alise.position.x<=spawn_x else 1.0
		soberano.crown_as_boss()
		soberano.configure_world_variant(8)
		soberano.set_roam_window(limits.x+44.0,limits.y-55.0)
		arena.add_child(soberano)
		soberano.reset_physics_interpolation()
		boss=soberano
		refresh_goal()
		return
	boss=soberano
	if soberano.hp<=0 and not soberano_defeated:
		soberano_defeated=true
		soberano.remove_from_group(&"training_boss")
		progression.complete_finale(progression.dungeon_clear_xp(FINALE_MAP))
		open_gate()
		refresh_goal()

func _update_stage_boss() -> void:
	if not is_instance_valid(stage_boss):
		if alise.position.x < gate.position.x-520.0:
			return
		var spec: Dictionary = STAGE_BOSSES[current_map]
		var limits := STAGE_LAYOUT.playable_bounds(current_map)
		stage_boss = Node2D.new()
		stage_boss.name = "JefeDeEtapa"
		stage_boss.set_script(load("res://world_one_boss.gd"))
		stage_boss.position = Vector2(gate.position.x-90.0,gate.position.y)
		stage_boss.crown_as_boss()
		stage_boss.configure_world_variant(spec.variant,spec.hp)
		stage_boss.set_roam_window(limits.x+44.0,limits.y-44.0)
		arena.add_child(stage_boss)
		stage_boss.reset_physics_interpolation()
		if is_instance_valid(shown_patrol_hud):
			shown_patrol_hud.hud.hide()
			shown_patrol_hud.boss_label.hide()
		alise.combat_fx.shot_shake(1.0,3.0)
		refresh_goal()
		return
	boss = stage_boss
	stage_boss.hud.show()
	stage_boss.boss_label.show()
	if stage_boss.hp <= 0:
		stage_boss_defeated = true
		stage_boss.remove_from_group(&"training_boss")
		progression.gain_xp(progression.dungeon_foe_xp(current_map)*3)
		open_gate()
		refresh_goal()

func open_gate() -> void:
	if not gate.unlocked:
		gate.unlocked = true
		gate.queue_redraw()

func _physics_process(dt: float) -> void:
	if loading_map or menu.visible or practice_panel.visible or reward_panel.visible or (is_instance_valid(progression_panel) and progression_panel.visible) or won or not is_instance_valid(alise):
		return
	if current_map==0 and practice_target>0 and is_instance_valid(boss):
		if practice_target==2 and boss.hp>0 and not alise.combat_fx.is_hitstopped():
			# A stationary guard needs real openings for the Magnum mastery
			# drill. This timing exists only in the unsaved practice arena.
			practice_guard_age = fposmod(practice_guard_age+dt,4.0)
			boss.mastery_guard_break = maxf(0.0,boss.mastery_guard_break-dt)
			boss.mode = boss.SLAM_RECOVER if practice_guard_age>=2.35 else boss.PURSUE
			boss.clock = 0.0
			boss.facing = -1.0 if alise.global_position.x<boss.global_position.x else 1.0
			var cue := "Armadura rota" if boss.mastery_guard_break>0.0 else ("Abertura · Ataca" if boss.mode==boss.SLAM_RECOVER else "Guardia alzada")
			var line := cue+"  ·  Sin XP"
			if status_label.text != line:
				status_label.text = line
		boss.flash = maxf(0.0,boss.flash-dt)
		boss._update_hud()
		boss._update_visual(0.0)
		boss.queue_redraw()
	if current_map > 0:
		mission_elapsed += dt
		_update_roaming_patrol(dt)
		for seal in seals:
			if not seal.taken and alise.position.distance_to(seal.position) < 48.0:
				seal.taken = true
				seal.queue_redraw()
				picked += 1
				refresh_goal()
		if not gate.unlocked and picked==seals.size() and defeated==roaming_patrol.size():
			if current_map==FINALE_MAP:
				_update_final_golem(dt)
			elif STAGE_BOSSES.has(current_map) and not stage_boss_defeated:
				_update_stage_boss()
			else:
				open_gate()
				refresh_goal()
		elif current_map==FINALE_MAP and is_instance_valid(soberano):
			boss = soberano
	if current_map > 0 and gate.unlocked and alise.position.x >= gate.position.x - 42.0:
		finish_map()

func refresh_goal() -> void:
	if current_map==FINALE_MAP and picked==seals.size() and defeated==roaming_patrol.size():
		if soberano_defeated: status_label.text="Soberano vencido · Salida abierta"
		elif is_instance_valid(soberano): status_label.text="Jefe final · Soberano del Arco Solar"
		elif final_golem_defeated: status_label.text="Gólem abatido · El Soberano se aproxima"
		else: status_label.text="Gólem del Sol · Primer guardián" if is_instance_valid(final_golem) else "Acceso al jefe · Avanza hacia la plaza"
		return
	match current_map:
		0: status_label.text = "Sin XP  ·  Cambia de arma con A  ·  P para ajustes"
		1:
			var extra := "  ·  Salida abierta" if gate.unlocked else ("  ·  Refuerzos" if live_foes.is_empty() else "")
			status_label.text = "Oleada %d/%d  ·  Enemigos %d/%d%s" % [wave_number,WAVE_COUNTS.size(),defeated,roaming_patrol.size(),extra]
		_ when STAGE_BOSSES.has(current_map) and picked==seals.size() and defeated==roaming_patrol.size() and not stage_boss_defeated:
			status_label.text = "Jefe de etapa  ·  %s" % stage_boss.variant_name() if is_instance_valid(stage_boss) else "Un jefe guarda la salida  ·  Avanza"
		_: status_label.text = "Sellos %d/%d  ·  Esbirros %d/%d%s" % [picked,seals.size(),defeated,roaming_patrol.size(),
			"  ·  Salida abierta" if gate.unlocked else ""]

func finish_map() -> void:
	if current_map<=0 or won or (current_map>0 and (not is_instance_valid(gate) or not gate.unlocked)):
		return
	won = true
	if current_map==FINALE_MAP:
		progression.complete_finale(progression.dungeon_clear_xp(current_map))
	else:
		progression.gain_xp(progression.dungeon_clear_xp(current_map))
	cleared[current_map] = true
	if start_in_lobby:
		progression.record_mission_clear(current_map)
	status_label.text = "Mundo I completado" if current_map == FINALE_MAP else "%s completado" % MAPS[current_map][0]
	next_button.text = "Ver mapas" if current_map == 4 else "Siguiente etapa"
	next_button.visible = not start_in_lobby
	if is_instance_valid(debrief):
		debrief.show_report({
			"title":"%s  ·  %s" % MAPS[current_map],
			"xp":progression.total_xp-mission_xp_start,
			"level_before":mission_level_start,
			"level_after":progression.level,
			"stat_points":progression.level-mission_level_start,
			"passive_points":progression.earned_passive_points()-mission_passives_start,
			"elapsed":mission_elapsed,
			"summary":"%d esbirros derrotados  ·  %d sellos  ·  Gólem y Soberano vencidos" % [defeated,picked] if current_map == FINALE_MAP else ("%d esbirros derrotados en %d oleadas" % [defeated,WAVE_COUNTS.size()] if current_map==1 else "%d esbirros derrotados  ·  %d sellos" % [defeated,picked]),
			"final_stage":current_map==FINALE_MAP,
			"team_links":int(alise.team_companion.linked_count) if is_instance_valid(alise.team_companion) else 0,
		})
		_update_arena_pause()
	if current_map==FINALE_MAP:
		_show_finale_reward()

func advance() -> void:
	if current_map >= 4:
		toggle_menu()
	else:
		_depart(current_map+1)
