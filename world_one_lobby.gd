extends Control
## The title screen and roster share the campaign director and the original save.
const LANDSCAPE := preload("res://assets/world1/map_11.jpg")
const ALISE := preload("res://assets/characters/alise/sprites/idle/alise_idle_00.png")
const GOLD := Color("#f3cc92")
const PAPER := Color("#fff0e4")
const SOFT := Color("#d9bfc8")
const VIOLET := Color("#211528")

var director: Node
var actions: VBoxContainer
var content: CenterContainer
var eyebrow: Label
var header: Label
var detail: Label
var portrait_title: Label
var portrait_detail: Label
var selected_hero: StringName = &""
var in_roster := false
var select_button: Button

func setup(owner_node: Node) -> void:
	director = owner_node
	name = "MainMenu"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var backdrop := TextureRect.new()
	backdrop.texture = LANDSCAPE
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fill(backdrop)
	var veil := ColorRect.new()
	veil.color = Color("#100a18c9")
	_fill(veil)
	var lighting := Gradient.new()
	lighting.colors = PackedColorArray([Color("#1b1025"), Color("#30162980"), Color("#8a56395e")])
	lighting.offsets = PackedFloat32Array([0.0,0.53,1.0])
	var light_texture := GradientTexture2D.new()
	light_texture.gradient = lighting
	light_texture.width = 256
	light_texture.height = 4
	light_texture.fill_to = Vector2(1,0)
	var bloom := TextureRect.new()
	bloom.texture = light_texture
	bloom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill(bloom)
	content = CenterContainer.new()
	_fill(content)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 46)
	layout.custom_minimum_size = Vector2(980, 550)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(layout)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 475
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_theme_constant_override("separation", 12)
	layout.add_child(body)
	eyebrow = _label("",18,GOLD)
	body.add_child(eyebrow)
	header = _label("",49,PAPER)
	body.add_child(header)
	detail = _label("",19,SOFT)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.y = 54
	body.add_child(detail)
	var rule := ColorRect.new()
	rule.custom_minimum_size.y = 2
	rule.color = Color("#a87050")
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(rule)
	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	body.add_child(actions)
	var hero_card := PanelContainer.new()
	var card_style: StyleBoxFlat = director.box(Color("#1e1423d9"),Color("#a3785c"),1,18)
	card_style.set_content_margin_all(18)
	hero_card.add_theme_stylebox_override("panel",card_style)
	hero_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(hero_card)
	var hero := VBoxContainer.new()
	hero.add_theme_constant_override("separation", 7)
	hero_card.add_child(hero)
	var index := _label("01  /  MUNDO I",17,GOLD)
	index.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero.add_child(index)
	var art := TextureRect.new()
	art.texture = ALISE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(art)
	portrait_title = _label("ALISE",31,PAPER)
	portrait_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero.add_child(portrait_title)
	portrait_detail = _label("PISTOLERA  ·  CRIMSON BURST",16,GOLD)
	portrait_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero.add_child(portrait_detail)
	show_home()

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

func _clear_actions() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()

func _action(id: String, value: String, callback: Callable, primary := false) -> Button:
	var btn: Button = director.button(value)
	btn.name = id
	btn.custom_minimum_size.y = 58
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size",21)
	btn.add_theme_stylebox_override("focus",director.box(Color.TRANSPARENT,GOLD,2,9))
	if primary:
		btn.add_theme_stylebox_override("normal",director.box(Color("#663241"),GOLD,1,9))
	btn.pressed.connect(callback)
	actions.add_child(btn)
	return btn

func show_home() -> void:
	in_roster = false
	_clear_actions()
	eyebrow.text = "DEMON SOULS    /    MUNDO I"
	header.text = "Age of\nDefenders"
	detail.text = "Elige a tu personaje, prepara tus habilidades y cruza la Puerta del Alba."
	_action("OpenRoster","Jugar   ›",show_roster,true)
	_action("LobbyAbilityTree","Árbol de habilidades",director.toggle_progression)
	_action("LobbyStats","Estadísticas",director.open_lobby_stats)
	_action("LobbyPractice","Entrenamiento",director._open_practice)

func show_roster() -> void:
	in_roster = true
	_clear_actions()
	eyebrow.text = "MUNDO I    /    PLANTEL"
	header.text = "Elige a tu\npersonaje"
	detail.text = "Alise es la primera heroína disponible. Los demás se incorporarán cuando sean jugables."
	var choose := _action("SelectAlise","Alise  ·  Pistolera",_select_alise,true)
	select_button = _action("ConfirmHero","Ir a selección de mapa   ›",director._open_lobby_maps)
	_action("RosterBack","Volver al inicio",show_home)
	select_button.disabled = selected_hero != &"alise"
	choose.text = "Alise  ·  Seleccionada" if not select_button.disabled else choose.text

func _select_alise() -> void:
	selected_hero = &"alise"
	(actions.get_node("SelectAlise") as Button).text = "Alise  ·  Seleccionada"
	select_button.disabled = false
