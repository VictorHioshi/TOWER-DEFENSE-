extends Control
## Academy-style lobby, using the same character, saved loadout and game actions.
const LANDSCAPE := preload("res://assets/world1/map_11.jpg")
const SKILL_ART := preload("res://crimson_skills_hud.gd")
const GOLD := Color("#f3cc92")
const PAPER := Color("#fff0e4")
const AQUA_TEXT := Color("#a6eadb")
const SOFT := Color("#e0c5c9")
const VIOLET := Color("#241727")

class AliseDisplay extends Control:
	const FRAMES: Array[Texture2D] = [
		preload("res://assets/characters/alise/sprites/idle/alise_idle_00.png"),
		preload("res://assets/characters/alise/sprites/idle/alise_idle_01.png"),
		preload("res://assets/characters/alise/sprites/idle/alise_idle_02.png"),
		preload("res://assets/characters/alise/sprites/idle/alise_idle_03.png")
	]
	const ORDER := [0,1,2,3,2,1]
	var clock := 0.0
	var refresh := 0.0

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		clock = fposmod(clock+dt,12.0)
		refresh += dt
		if refresh > 0.04:
			refresh = 0.0
			queue_redraw()

	func _draw() -> void:
		var base := Vector2(size.x*0.5,size.y-26)
		var rune := Color("#e6ae73")
		draw_set_transform(base,0.0,Vector2(1.0,0.29))
		draw_circle(Vector2.ZERO,146.0,Color("#251827b5"),true)
		draw_arc(Vector2.ZERO,146.0,0.0,TAU,64,Color(rune,0.72),3.0,true)
		draw_arc(Vector2.ZERO,130.0,0.0,TAU,60,Color(rune,0.42),1.5,true)
		for index in 12:
			var at := Vector2.from_angle(float(index)*TAU/12.0)
			draw_line(at*136,at*143,Color(rune,0.72),2,true)
		draw_arc(Vector2.ZERO,119.0,clock*0.7,clock*0.7+1.65,25,Color("#ffdb9c"),2.2,true)
		draw_arc(Vector2.ZERO,119.0,clock*0.7+PI,clock*0.7+PI+1.65,25,Color("#ffdb9c"),2.2,true)
		draw_set_transform(Vector2.ZERO)
		var portrait := FRAMES[ORDER[int(clock*5.0)%ORDER.size()]]
		var height := minf(386.0,size.y-15.0)*(1.0+0.012*sin(clock*TAU/2.4))
		var width := height*float(portrait.get_width())/float(portrait.get_height())
		draw_texture_rect(portrait,Rect2(Vector2(base.x-width*0.49,base.y-height*0.94),Vector2(width,height)),false)
		for index in 6:
			var offset := fposmod(clock*20.0+float(index)*19.4,120.0)
			var pos := base + Vector2(cos(float(index)*1.89+clock)*139.0,-offset-3.0)
			draw_circle(pos,1.8,Color(rune,0.65*sin(offset/120.0*PI)),true)

var director: Node
var content: CenterContainer
var actions: VBoxContainer
var roster: HBoxContainer
var hero_status: Label
var build_level: Label
var weapon_button: Button
var skill_cards: Array[TextureRect] = []
var skill_labels: Array[Label] = []
var shown_slots: Array[int] = [-1,-1,-1]
var stats_button: Button
var team_toggle: Button
var team_note: Label
var solar_prize: Button
var selected_hero: StringName = &""
var in_roster := false
var select_button: Button

func setup(owner_node: Node) -> void:
	director = owner_node
	name = "MainMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var backdrop := TextureRect.new()
	backdrop.texture = LANDSCAPE
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fill(backdrop)
	var shade := Gradient.new()
	shade.colors = PackedColorArray([Color("#1c1026f4"),Color("#381d37a5"),Color("#3c202adf")])
	shade.offsets = PackedFloat32Array([0.0,0.49,1.0])
	var wash := GradientTexture2D.new()
	wash.gradient = shade
	wash.width = 256
	wash.height = 4
	wash.fill_to = Vector2(1,0)
	var tint := TextureRect.new()
	tint.texture = wash
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill(tint)
	content = CenterContainer.new()
	_fill(content)
	var root := VBoxContainer.new()
	root.custom_minimum_size = Vector2(1128,566)
	root.add_theme_constant_override("separation",16)
	content.add_child(root)
	var top := HBoxContainer.new()
	root.add_child(top)
	var brand := _label("AGE OF DEFENDERS",24,PAPER)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(brand)
	top.add_child(_label("DEMON SOULS    /    MUNDO I",16,GOLD))
	var rule := ColorRect.new()
	rule.custom_minimum_size.y = 2
	rule.color = Color("#b18160")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rule)
	var layout := HBoxContainer.new()
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation",22)
	root.add_child(layout)
	var left := _panel(layout,254)
	left.add_child(_label("SALÓN DEL ALBA",16,GOLD))
	left.add_child(_label("La expedición\ncomienza aquí",29,PAPER))
	var opening := _label("Elige a tu heroína, prepara el equipo y parte al Mundo I.",16,SOFT)
	opening.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(opening)
	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation",9)
	left.add_child(actions)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation",2)
	layout.add_child(middle)
	var hero := AliseDisplay.new()
	hero.name = "AnimatedAlise"
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.custom_minimum_size = Vector2(390,350)
	hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_child(hero)
	var identity := _label("ALISE  ·  PISTOLERA",26,PAPER)
	identity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(identity)
	hero_status = _label("",15,GOLD)
	hero_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(hero_status)
	roster = HBoxContainer.new()
	roster.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_child(roster)
	var right := _panel(layout,318)
	right.add_child(_label("EQUIPO ACTIVO",18,GOLD))
	build_level = _label("",19,PAPER)
	right.add_child(build_level)
	weapon_button = _action(right,"LobbyCurrentWeapon","",director.open_lobby_gear.bind(0))
	right.add_child(_label("PODERES EQUIPADOS",14,GOLD))
	var skill_row := HBoxContainer.new()
	skill_row.add_theme_constant_override("separation",9)
	right.add_child(skill_row)
	for i in 3:
		var slot := VBoxContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.add_theme_constant_override("separation",5)
		skill_row.add_child(slot)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size.y = 54
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		skill_cards.append(icon)
		var caption := _label("",14,PAPER)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(caption)
		skill_labels.append(caption)
	_action(right,"LobbyEditPowers","Cambiar poderes",director.open_lobby_gear.bind(1))
	stats_button = _action(right,"LobbyStats","Estadísticas",director.open_lobby_stats)
	team_toggle = _action(right,"LobbyLancerSupport","",_toggle_lancer)
	team_note = _label("Apoyo local en 1-1. Dispara al esbirro cuando el Lancero lo levante.",15,AQUA_TEXT)
	team_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(team_note)
	solar_prize = _action(right,"LobbyFinalePrize","Reclamar premio solar",director._show_finale_reward,true)
	var note := _label("Los cambios se guardan y se aplican al entrar a una misión.",15,SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(note)
	director.progression.changed.connect(refresh_loadout)
	show_home()

func _panel(parent: Control, width: float) -> VBoxContainer:
	var plate := PanelContainer.new()
	plate.custom_minimum_size.x = width
	var style: StyleBoxFlat = director.box(Color("#211624e9"),Color("#a57862"),1,14)
	style.set_content_margin_all(16)
	plate.add_theme_stylebox_override("panel",style)
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(plate)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",11)
	plate.add_child(box)
	return box

func set_modal(blocked: bool) -> void:
	content.visible = not blocked
	mouse_filter = Control.MOUSE_FILTER_IGNORE if blocked else Control.MOUSE_FILTER_STOP

func _fill(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _label(value: String, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",ink)
	return label

func _action(parent: Control, id: String, value: String, callback: Callable, primary := false) -> Button:
	var btn: Button = director.button(value)
	btn.name = id
	btn.custom_minimum_size.y = 46
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size",17)
	btn.add_theme_stylebox_override("focus",director.box(Color.TRANSPARENT,GOLD,2,9))
	if primary:
		btn.add_theme_stylebox_override("normal",director.box(Color("#733541"),GOLD,1,9))
		btn.custom_minimum_size.y = 55
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn

func _empty(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func show_home() -> void:
	in_roster = false
	_empty(actions)
	_empty(roster)
	hero_status.text = "CRIMSON BURST  ·  PERSONAJE DISPONIBLE"
	_action(actions,"OpenRoster","Jugar   ›",show_roster,true)
	_action(actions,"LobbyAbilityTree","Árbol de habilidades",director.toggle_progression)
	_action(actions,"LobbyPractice","Entrenamiento",director._open_practice)
	_action(roster,"LobbyRosterPeek","Plantel  ·  1 disponible",show_roster)
	refresh_loadout()

func show_roster() -> void:
	in_roster = true
	_empty(actions)
	_empty(roster)
	hero_status.text = "ELIGE A TU PERSONAJE"
	var choose := _action(roster,"SelectAlise","01   Alise  ·  Pistolera",_select_alise,true)
	select_button = _action(actions,"ConfirmHero","Elegir misión   ›",director._open_lobby_maps,true)
	_action(actions,"RosterBack","Volver al inicio",show_home)
	select_button.disabled = selected_hero != &"alise"
	if not select_button.disabled:
		choose.text = "01   Alise  ·  Seleccionada"

func _select_alise() -> void:
	selected_hero = &"alise"
	(roster.get_node("SelectAlise") as Button).text = "01   Alise  ·  Seleccionada"
	hero_status.text = "ALISE LISTA PARA PARTIR"
	select_button.disabled = false

func _toggle_lancer() -> void:
	director.progression.set_lancer_support(not director.progression.lancer_support_enabled)

func refresh_loadout() -> void:
	var p: Node = director.progression
	build_level.text = "Nivel %d  ·  %d HP" % [p.level,p.max_health()]
	weapon_button.text = "%s  ›" % p.WEAPON_NAMES[p.equipped_weapon]
	team_toggle.text = "Apoyo 1-1: Lancero" if p.lancer_support_enabled else "Apoyo 1-1: Solo"
	team_note.text = "1-1 · Dispara al esbirro cuando el Lancero lo levante." if p.lancer_support_enabled else "Los cambios se aplican al entrar a una misión."
	team_note.add_theme_color_override("font_color",AQUA_TEXT if p.lancer_support_enabled else SOFT)
	stats_button.text = "Estadísticas  ·  %d pts." % p.available_stat_points()
	solar_prize.visible = p.finale_defeated and p.finale_reward == &""
	for i in 3:
		var slot: int = p.active_skills[i]
		if shown_slots[i] == slot:
			continue
		shown_slots[i] = slot
		var art := AtlasTexture.new()
		art.atlas = SKILL_ART.ICON_ATLAS
		art.region = Rect2(SKILL_ART.ICON_REGIONS[slot])
		art.filter_clip = true
		skill_cards[i].texture = art
		skill_labels[i].text = SKILL_ART.NAMES[slot]
