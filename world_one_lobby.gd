extends Control
## Title screen, living hall and character sheet over one continuous stage.
## Every number and button comes from the real save and the real game actions.
const STAGE := preload("res://vestibule/stage.gd")
const BOND := preload("res://vestibule/bond.gd")
const PORTRAIT := preload("res://assets/ui/vestibule/alise.webp")
const SEAL := preload("res://sun_seal.gd")
const SKILL_ART := preload("res://crimson_skills_hud.gd")
const WEAPON_ART := preload("res://alise_hand_weapon.gd")
const DISPLAY_FONT := preload("res://assets/ui/Cinzel.ttf")
const MAP_PREVIEWS := ["","res://assets/world1/map_11.jpg","res://assets/world1/map_12.jpg",
	"res://assets/world1/map_13.jpg","res://assets/world1/map_14.jpg"]
const GOLD := Color("#f3cc92")
const PAPER := Color("#fff0e4")
const AQUA_TEXT := Color("#a6eadb")
const SOFT := Color("#e0c5c9")
const VIOLET := Color("#241727")

class Medallion extends Control:
	var ring := 0.0
	func _draw() -> void:
		var c := size*0.5
		var r := minf(size.x,size.y)*0.5-3.0
		draw_circle(c,r,Color("#2a1826"),true,-1.0,true)
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in 48:
			var v := Vector2.from_angle(TAU*float(i)/48.0)
			points.append(c+v*(r-4.0))
			uvs.append(Vector2(0.505,0.098)+v*Vector2(0.128,0.0828))
		draw_colored_polygon(points,Color.WHITE,uvs,PORTRAIT)
		draw_arc(c,r-2.0,0,TAU,64,Color("#6b4a52"),3.0,true)
		draw_arc(c,r-2.0,-PI*0.5,-PI*0.5+TAU*ring,64,GOLD,3.0,true)

class Badge extends Control:
	func _draw() -> void:
		draw_circle(Vector2(7,7),7.0,Color("#fff0e4"),true,-1.0,true)
		draw_circle(Vector2(7,7),5.4,Color("#e2283f"),true,-1.0,true)

class TitleMark extends Control:
	var clock := 0.0
	func _process(dt: float) -> void:
		if is_visible_in_tree():
			clock += dt
			queue_redraw()
	func _draw() -> void:
		SEAL.paint(self,Vector2(size.x*0.5,size.y*0.42),150.0,Color(GOLD,0.20),clock*0.12)
		var big := DISPLAY_FONT
		var line := func(text: String, y: float, points: int, ink: Color, edge: int) -> void:
			var w := big.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
			var at := Vector2((size.x-w)*0.5,y)
			draw_string_outline(big,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,edge+8,Color("#5c0f1e66"))
			draw_string_outline(big,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,edge,Color("#1d0b16"))
			draw_string(big,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,ink)
		line.call("AGE OF",size.y*0.28,44,GOLD,8)
		line.call("DEFENDERS",size.y*0.52,86,PAPER,12)
		var y := size.y*0.62
		draw_line(Vector2(size.x*0.12,y),Vector2(size.x*0.88,y),Color(GOLD,0.65),1.6,true)
		var d := Vector2(size.x*0.5,y)
		draw_colored_polygon(PackedVector2Array([d+Vector2(0,-7),d+Vector2(9,0),d+Vector2(0,7),d+Vector2(-9,0)]),Color("#e2283f"))
		line.call("DEMON  SOULS",size.y*0.76,30,Color("#ff8a7a"),7)

var director: Node
var content: Control
var actions: VBoxContainer
var roster: HBoxContainer
var hero_status: Label
var title_progress: Label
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
var nav_home: Button
var nav_hero: Button
var mission_number: Label
var mission_name: Label
var mission_goal: Label
var mission_progress: Label
var mission_image: TextureRect
var mission_stage := -1
var next_button: Button
var profile_xp: ProgressBar
var weapon_image: TextureRect
var mission_content: VBoxContainer
var hero_powers: VBoxContainer
var gear_content: VBoxContainer
var hero_attributes: VBoxContainer
var attribute_points: Label
var attribute_note: Label
var attribute_rows: Dictionary = {}
var hero_skill_icons: Array[TextureRect] = []
var hero_skill_names: Array[Label] = []
var hero_skill_details: Array[Label] = []
var stage: Control
var bond: RefCounted
var title_page: Control
var sheet_page: CenterContainer
var speech: PanelContainer
var speech_text: Label
var speech_left := 0.0
var bond_label: Label
var bond_bar: ProgressBar
var medallion: Medallion
var hour_button: Button
var view_button: Button
var chrome: Array[Control] = []
var badges := {}
var ui_hidden := false
var greeted := false
var team_status: Label
var home_page: Control
var sheet_layout: HBoxContainer
var home_mission_box: VBoxContainer

func setup(owner_node: Node) -> void:
	director = owner_node
	name = "MainMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bond = BOND.new()
	bond.load_file()
	stage = STAGE.new()
	stage.bond = bond
	add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.touched.connect(_touched)
	stage.gate_pressed.connect(_maps)
	# Soft edges keep every caption readable at any hour of the day.
	_veil(Vector2(0,0),Vector2(1,0),[Color("#120a16d0"),Color("#120a1600"),Color("#120a1600"),Color("#120a16b8")],[0.0,0.30,0.66,1.0])
	_veil(Vector2(0,0),Vector2(0,1),[Color("#120a1690"),Color("#120a1600"),Color("#120a1600"),Color("#120a16d8")],[0.0,0.20,0.70,1.0])
	content = Control.new()
	content.name = "LobbyContent"
	_fill(content)
	home_page = Control.new()
	home_page.name = "HallHome"
	home_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(home_page)
	home_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet_page = CenterContainer.new()
	sheet_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(sheet_page)
	sheet_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.custom_minimum_size = Vector2(1190,650)
	root.add_theme_constant_override("separation",12)
	sheet_page.add_child(root)
	_build_sheet_header(root)
	var layout := HBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet_layout = layout
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation",24)
	root.add_child(layout)
	_build_expedition_card(layout)
	_build_hero_stage(layout)
	_build_gear_card(layout)
	_build_home_page()
	director.progression.changed.connect(refresh_loadout)
	show_home()
	# Automated checks start in the hall; players start at the title.
	if DisplayServer.get_name() != "headless":
		show_title()

func _veil(from: Vector2, to: Vector2, inks: Array, stops: Array) -> void:
	var shade := Gradient.new()
	shade.colors = PackedColorArray(inks)
	shade.offsets = PackedFloat32Array(stops)
	var wash := GradientTexture2D.new()
	wash.gradient = shade
	wash.width = 128 if to.x > 0.0 else 4
	wash.height = 128 if to.y > 0.0 else 4
	wash.fill_from = from
	wash.fill_to = to
	var tint := TextureRect.new()
	tint.texture = wash
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill(tint)

func _process(delta: float) -> void:
	if speech != null and speech.visible:
		speech_left -= delta
		speech_text.visible_ratio = minf(1.0,speech_text.visible_ratio+delta*34.0/maxf(1.0,speech_text.text.length()))
		speech.modulate.a = clampf(speech_left*3.0,0.0,1.0)
		if speech_left <= 0.0:
			speech.hide()

func show_title() -> void:
	if title_page == null:
		title_page = Control.new()
		title_page.name = "TitleScreen"
		title_page.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(title_page)
		title_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		title_page.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				enter_hall())
		var mark := TitleMark.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_page.add_child(mark)
		mark.anchor_left = 0.04
		mark.anchor_right = 0.56
		mark.anchor_top = 0.14
		mark.anchor_bottom = 0.74
		var prompt := _label("TOCA  PARA  COMENZAR",22,PAPER)
		prompt.name = "TitlePrompt"
		prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		prompt.add_theme_color_override("font_outline_color",Color("#1d0b16"))
		prompt.add_theme_constant_override("outline_size",7)
		title_page.add_child(prompt)
		prompt.anchor_left = 0.04
		prompt.anchor_right = 0.56
		prompt.anchor_top = 0.80
		prompt.anchor_bottom = 0.80
		var pulse := prompt.create_tween().set_loops()
		pulse.tween_property(prompt,"modulate:a",0.30,0.95).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(prompt,"modulate:a",1.0,0.95).set_trans(Tween.TRANS_SINE)
	title_page.modulate.a = 1.0
	title_page.show()
	content.hide()
	stage.interactive = false
	stage.closeness = 1.0
	stage.hero_x = 0.76
	stage.hero_x_goal = 0.76
	stage.hero_big = 1.30
	stage.hero_big_goal = 1.30

func on_title() -> bool:
	return title_page != null and title_page.visible and title_page.mouse_filter == Control.MOUSE_FILTER_STOP

## The same camera travels from the title into the hall: no cut, no loading.
func enter_hall() -> void:
	if not on_title():
		return
	title_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.burst_of_sparks(size*Vector2(0.30,0.55),46,620.0)
	stage.flare_up()
	stage.interactive = true
	_frame_stage()
	content.show()
	content.modulate.a = 0.0
	content.position.y = 26.0
	var go := create_tween().set_parallel()
	go.tween_property(title_page,"modulate:a",0.0,0.35)
	go.tween_property(stage,"closeness",0.0,1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	go.tween_property(content,"modulate:a",1.0,0.45).set_delay(0.45)
	go.tween_property(content,"position:y",0.0,0.55).set_delay(0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	go.chain().tween_callback(func() -> void:
		title_page.hide()
		_greet())

func _unhandled_key_input(event: InputEvent) -> void:
	if on_title() and visible and event.is_pressed() and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_Z]:
		enter_hall()
		get_viewport().set_input_as_handled()

func _frame_stage() -> void:
	if on_title():
		return
	stage.companion = not in_roster and director.progression.lancer_support_enabled
	stage.hero_x_goal = 0.5 if in_roster else 0.42
	stage.hero_big_goal = 1.16 if in_roster else 1.44
	stage.look_goal = 0.0

func _greet() -> void:
	greeted = true
	var cleared := 0
	for i in range(1,MAP_PREVIEWS.size()):
		cleared += int(director.progression.mission_completed(i))
	say(bond.greeting(Time.get_datetime_dict_from_system().hour,cleared))
	bond.talked()
	_refresh_bond()

func say(line: String) -> void:
	if line.is_empty() or speech == null:
		return
	speech_text.text = line
	speech_text.visible_ratio = 0.0
	speech_left = 3.4+float(line.length())*0.055
	speech.modulate.a = 1.0
	speech.show()

func _touched(zone: StringName) -> void:
	if in_roster:
		return
	var raised: bool = bond.talked()
	say(bond.about(zone) if not raised else "Vínculo: %s. …Supongo que ya no eres un extraño." % bond.TITLES[bond.rank()])
	_refresh_bond()

func _refresh_bond() -> void:
	bond_label.text = "VÍNCULO  ·  "+String(bond.TITLES[bond.rank()]).to_upper()
	bond_bar.value = bond.progress()

func _cycle_hour() -> void:
	bond.hour_mode = (bond.hour_mode+1) % stage.HOUR_ORDER.size()
	bond.save_file()
	_refresh_hour()

func _refresh_hour() -> void:
	hour_button.text = ["Hora real","Alba","Día","Ocaso","Noche"][bond.hour_mode]

## Leaves only the painting, like a photo mode. The hall stays touchable.
func _toggle_view() -> void:
	ui_hidden = not ui_hidden
	for part in chrome:
		part.visible = not ui_hidden
	view_button.text = "Mostrar" if ui_hidden else "Ocultar"
	stage.hero_x_goal = 0.5 if ui_hidden else 0.42

func _build_sheet_header(root: Control) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",14)
	root.add_child(top)
	nav_home = _nav(top,"LobbyNavHome","‹  Vestíbulo",func(): show_home.call_deferred())
	var name_tag := _display("Alise",30,PAPER)
	top.add_child(name_tag)
	var role := _label("CAZADORA CARMESÍ  ·  PISTOLERA",13,GOLD)
	role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(role)

func _nav(parent: Control, id: String, label: String, callback: Callable) -> Button:
	var btn := _action(parent,id,label,callback)
	btn.custom_minimum_size = Vector2(105 if label.length() <= 8 else 134,43)
	btn.add_theme_font_size_override("font_size",15)
	btn.add_theme_stylebox_override("normal",director.box(Color("#23192780"),Color("#715364"),1,6))
	btn.add_theme_stylebox_override("hover",director.box(Color("#4b3041"),GOLD,1,6))
	return btn

func _build_expedition_card(layout: HBoxContainer) -> void:
	var left := _panel(layout,297)
	mission_content = VBoxContainer.new()
	mission_content.add_theme_constant_override("separation",8)
	left.add_child(mission_content)
	var kicker := HBoxContainer.new()
	mission_content.add_child(kicker)
	mission_number = _label("",14,GOLD)
	mission_number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kicker.add_child(mission_number)
	mission_progress = _label("",13,SOFT)
	kicker.add_child(mission_progress)
	var image_shell := PanelContainer.new()
	image_shell.custom_minimum_size.y = 116
	image_shell.clip_contents = true
	var image_border: StyleBoxFlat = director.box(Color("#211420"),Color("#895c55"),1,7)
	image_border.set_content_margin_all(3)
	image_shell.add_theme_stylebox_override("panel",image_border)
	mission_content.add_child(image_shell)
	mission_image = TextureRect.new()
	mission_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mission_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mission_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image_shell.add_child(mission_image)
	mission_name = _display("",21,PAPER)
	mission_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_name.custom_minimum_size.y = 57
	mission_content.add_child(mission_name)
	mission_goal = _label("",15,SOFT)
	mission_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_goal.custom_minimum_size.y = 44
	mission_content.add_child(mission_goal)
	_build_hero_powers(left)
	actions = VBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	left.add_child(actions)

func _build_hero_stage(layout: HBoxContainer) -> void:
	# The living portrait stands behind this gap.
	var middle := VBoxContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.alignment = BoxContainer.ALIGNMENT_END
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation",6)
	layout.add_child(middle)
	hero_status = _label("",14,GOLD)
	hero_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_status.add_theme_color_override("font_outline_color",Color("#1d0b16"))
	hero_status.add_theme_constant_override("outline_size",6)
	middle.add_child(hero_status)
	roster = HBoxContainer.new()
	roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	roster.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_child(roster)

func _build_gear_card(layout: HBoxContainer) -> void:
	var side := _panel(layout,306)
	gear_content = VBoxContainer.new()
	gear_content.add_theme_constant_override("separation",8)
	side.add_child(gear_content)
	var right := gear_content
	var equipment := HBoxContainer.new()
	right.add_child(equipment)
	var heading := _label("PREPARACIÓN",15,GOLD)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment.add_child(heading)
	build_level = _label("",13,SOFT)
	equipment.add_child(build_level)
	weapon_image = TextureRect.new()
	weapon_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_image.custom_minimum_size.y = 42
	weapon_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(weapon_image)
	weapon_button = _action(right,"LobbyCurrentWeapon","",director.open_lobby_gear.bind(0))
	var powers := HBoxContainer.new()
	right.add_child(powers)
	var label := _label("PODERES",14,GOLD)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	powers.add_child(label)
	var edit := _action(powers,"LobbyEditPowers","Poderes",director.open_lobby_gear.bind(1))
	edit.custom_minimum_size = Vector2(109,36)
	edit.add_theme_font_size_override("font_size",13)
	var skill_row := HBoxContainer.new()
	skill_row.add_theme_constant_override("separation",7)
	right.add_child(skill_row)
	for i in 3:
		var slot := VBoxContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.add_theme_constant_override("separation",3)
		skill_row.add_child(slot)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size.y = 43
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		skill_cards.append(icon)
		var caption := _label("",13,PAPER)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(caption)
		skill_labels.append(caption)
	_rule(right)
	team_status = _label("",14,AQUA_TEXT)
	right.add_child(team_status)
	team_toggle = _action(right,"LobbyLancerSupport","",_toggle_lancer)
	team_note = _label("",13,SOFT)
	team_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(team_note)
	var upgrades := HBoxContainer.new()
	upgrades.add_theme_constant_override("separation",8)
	right.add_child(upgrades)
	var tree := _action(upgrades,"LobbyAbilityTree","Habilidades",director.toggle_progression)
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree.add_theme_font_size_override("font_size",13)
	tree.custom_minimum_size.y = 42
	stats_button = _action(upgrades,"LobbyStats","Estadísticas",director.open_lobby_stats)
	stats_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_button.add_theme_font_size_override("font_size",13)
	stats_button.custom_minimum_size.y = 42
	solar_prize = _action(right,"LobbyFinalePrize","Reclamar premio solar",director._show_finale_reward,true)
	_build_hero_attributes(side)

func _slant(fill: Color, edge: Color, lean := 0.16) -> StyleBoxFlat:
	var style: StyleBoxFlat = director.box(fill,edge,0,2)
	style.skew = Vector2(lean,0)
	style.border_width_bottom = 2
	style.set_content_margin_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	return style

func _dress(btn: Button, fill := Color("#1b1020d9"), edge := Color("#c98f6a")) -> void:
	btn.modulate = Color.WHITE
	btn.add_theme_color_override("font_color",PAPER)
	btn.add_theme_color_override("font_hover_color",Color.WHITE)
	btn.add_theme_color_override("font_pressed_color",GOLD)
	btn.add_theme_stylebox_override("normal",_slant(fill,edge))
	btn.add_theme_stylebox_override("hover",_slant(fill.lerp(Color("#a02c42"),0.55),GOLD))
	btn.add_theme_stylebox_override("pressed",_slant(Color("#c23a4e"),PAPER))
	btn.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

func _anchor(node: Control, preset: int, box: Rect2) -> void:
	node.set_anchors_preset(preset)
	node.offset_left = box.position.x
	node.offset_top = box.position.y
	node.offset_right = box.end.x
	node.offset_bottom = box.end.y

func _build_home_page() -> void:
	# --- Who you are: tap the plate for the character sheet.
	nav_hero = _action(home_page,"LobbyNavHero","",func(): show_roster.call_deferred())
	_anchor(nav_hero,Control.PRESET_TOP_LEFT,Rect2(52,24,292,82))
	_dress(nav_hero)
	medallion = Medallion.new()
	medallion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_hero.add_child(medallion)
	medallion.position = Vector2(-26,-6)
	medallion.size = Vector2(94,94)
	title_progress = _display("",21,PAPER)
	nav_hero.add_child(title_progress)
	title_progress.position = Vector2(80,8)
	profile_xp = _bar(nav_hero,Rect2(80,41,186,6),Color("#e9b06f"))
	bond_label = _label("",12,Color("#ffb3b0"))
	nav_hero.add_child(bond_label)
	bond_label.position = Vector2(80,49)
	bond_bar = _bar(nav_hero,Rect2(80,70,186,4),Color("#e2485c"))
	bond_bar.max_value = 1.0
	# --- Small tools.
	var tools := HBoxContainer.new()
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools.alignment = BoxContainer.ALIGNMENT_END
	tools.add_theme_constant_override("separation",12)
	home_page.add_child(tools)
	_anchor(tools,Control.PRESET_TOP_RIGHT,Rect2(-500,24,460,44))
	var practice := _action(tools,"LobbyPractice","Entrenar",director._open_practice)
	hour_button = _action(tools,"VestibuleHour","",_cycle_hour)
	view_button = _action(tools,"VestibuleView","Ocultar",_toggle_view)
	for btn: Button in [practice,hour_button,view_button]:
		_dress(btn,Color("#1b1020b8"),Color("#8f6a63"))
		btn.custom_minimum_size = Vector2(112,42)
		btn.add_theme_font_size_override("font_size",15)
	_refresh_hour()
	# --- The next expedition, always one tap away.
	var card := PanelContainer.new()
	card.name = "FeaturedExpedition"
	home_page.add_child(card)
	_anchor(card,Control.PRESET_CENTER_RIGHT,Rect2(-392,-222,344,404))
	var plate: StyleBoxFlat = director.box(Color("#170d1cdc"),Color("#c98f6a"),0,3)
	plate.border_width_left = 3
	plate.border_color = Color("#d43d52")
	plate.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel",plate)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation",9)
	card.add_child(right)
	mission_content.reparent(right,false)
	home_mission_box = right
	mission_name.custom_minimum_size.y = 0
	mission_goal.custom_minimum_size.y = 44
	next_button = _action(right,"LobbyFeaturedMission","Empezar misión",_depart_featured,true)
	_dress(next_button,Color("#b52f45"),Color("#ffd28f"))
	next_button.custom_minimum_size.y = 62
	next_button.add_theme_font_size_override("font_size",23)
	next_button.add_theme_font_override("font",DISPLAY_FONT)
	var maps := _action(right,"LobbyNavMaps","Mapa de expediciones",_maps)
	_dress(maps,Color("#2b1a2ed9"),Color("#8f6a63"))
	maps.custom_minimum_size.y = 42
	maps.add_theme_font_size_override("font_size",15)
	solar_prize.reparent(right,false)
	# --- Alise speaks here.
	speech = PanelContainer.new()
	speech.name = "AliseSpeech"
	speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_page.add_child(speech)
	_anchor(speech,Control.PRESET_BOTTOM_LEFT,Rect2(44,-238,436,102))
	speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var bubble: StyleBoxFlat = director.box(Color("#160c1ae6"),Color("#ffb3b0"),0,3)
	bubble.border_width_left = 3
	bubble.set_content_margin_all(13)
	bubble.content_margin_left = 18
	speech.add_theme_stylebox_override("panel",bubble)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation",2)
	speech.add_child(words)
	words.add_child(_display("Alise",17,GOLD))
	speech_text = _label("",17,PAPER)
	speech_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_text.custom_minimum_size = Vector2(400,50)
	words.add_child(speech_text)
	speech.hide()
	# --- Command dock.
	var dock := HBoxContainer.new()
	dock.name = "HallCommandDock"
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_theme_constant_override("separation",16)
	home_page.add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 48
	dock.offset_right = -48
	dock.offset_top = -100
	dock.offset_bottom = -22
	var roster_access := _action(dock,"OpenRoster","Personaje",func(): show_roster.call_deferred())
	_style_dock(roster_access,"hero")
	for spec in [[weapon_button,"weapon"],[find_child("LobbyEditPowers",true,false),"power"],
		[find_child("LobbyAbilityTree",true,false),"tree"],[stats_button,"stats"],[team_toggle,"party"]]:
		var button: Button = spec[0]
		button.reparent(dock,false)
		_style_dock(button,spec[1])
	badges[&"arbol"] = _badge(find_child("LobbyAbilityTree",true,false))
	badges[&"stats"] = _badge(stats_button)
	chrome = [nav_hero,card,dock,practice,hour_button]
	_refresh_bond()

func _badge(on: Control) -> Badge:
	var dot := Badge.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(dot)
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.position = Vector2(on.size.x-10,-5)
	dot.offset_left = -12
	dot.offset_top = -5
	dot.hide()
	return dot

func _bar(parent: Control, box: Rect2, ink: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.step = 0.001
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_font_size_override("font_size",1)
	bar.add_theme_stylebox_override("background",director.box(Color("#3a2434"),Color.TRANSPARENT,0,2))
	bar.add_theme_stylebox_override("fill",director.box(ink,Color.TRANSPARENT,0,2))
	for kind in ["background","fill"]:
		(bar.get_theme_stylebox(kind) as StyleBoxFlat).set_content_margin_all(0)
	parent.add_child(bar)
	bar.position = box.position
	bar.size = box.size
	return bar

func _style_dock(button: Button, emblem: String) -> void:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(120,76)
	button.add_theme_font_size_override("font_size",15)
	_dress(button)
	button.icon = _dock_icon(emblem)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override("icon_max_width",32)
	button.expand_icon = false

func _dock_icon(emblem: String) -> ImageTexture:
	var shapes := {
		"hero": '<path d="M16 4l9 6v9l-9 9-9-9v-9zM12 14a4 4 0 0 1 8 0M10 21q6-6 12 0"/>',
		"weapon": '<path d="M6 22l15-15 5 5L11 27H6zM15 13l4 4M22 7l3-3 3 3-3 3"/>',
		"power": '<path d="M16 3l4 9 9 4-9 4-4 9-4-9-9-4 9-4z"/><circle cx="16" cy="16" r="4"/>',
		"tree": '<path d="M16 27V11M16 18l-8-5M16 18l8-5"/><circle cx="16" cy="7" r="4"/><circle cx="7" cy="11" r="4"/><circle cx="25" cy="11" r="4"/>',
		"stats": '<path d="M5 27h22M8 23V15h4v8m4 0V10h4v13m4 0V5h4v18"/>',
		"party": '<path d="M16 8a4 4 0 1 1 0 8a4 4 0 1 1 0-8M10 25v-3q6-7 12 0v3M6 11a3 3 0 1 1 0 6m20-6a3 3 0 1 0 0 6M2 25v-4l5-3m23 7v-4l-5-3"/>'
	}
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 32 32"><g stroke="#f5cb91" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round" fill="none">'+str(shapes[emblem])+'</g></svg>'
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)


func _build_hero_powers(parent: Control) -> void:
	hero_powers = VBoxContainer.new()
	hero_powers.name = "InlineHeroPowers"
	hero_powers.add_theme_constant_override("separation",8)
	parent.add_child(hero_powers)
	hero_powers.add_child(_display("Habilidades",21,PAPER))
	hero_powers.add_child(_label("PODERES EQUIPADOS",13,GOLD))
	for i in 3:
		var plate := PanelContainer.new()
		var background: StyleBoxFlat = director.box(Color("#2c2130"),Color("#624759"),1,7)
		background.set_content_margin_all(7)
		plate.add_theme_stylebox_override("panel",background)
		hero_powers.add_child(plate)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		plate.add_child(row)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(37,37)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		hero_skill_icons.append(icon)
		var detail := VBoxContainer.new()
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.add_theme_constant_override("separation",1)
		row.add_child(detail)
		var title := _label("",15,PAPER)
		detail.add_child(title)
		hero_skill_names.append(title)
		var note := _label("",13,SOFT)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(note)
		hero_skill_details.append(note)
	var workshop := _action(hero_powers,"HeroEditPowers","Cambiar poderes",director.open_lobby_gear.bind(1))
	workshop.custom_minimum_size.y = 40
	var tree := _action(hero_powers,"HeroAbilityTree","Árbol de habilidades",director.toggle_progression)
	tree.custom_minimum_size.y = 40
	hero_powers.hide()

func _build_hero_attributes(parent: Control) -> void:
	hero_attributes = VBoxContainer.new()
	hero_attributes.name = "InlineHeroAttributes"
	hero_attributes.add_theme_constant_override("separation",7)
	parent.add_child(hero_attributes)
	hero_attributes.add_child(_display("Atributos",21,PAPER))
	attribute_points = _label("",15,GOLD)
	hero_attributes.add_child(attribute_points)
	var p: Node = director.progression
	for id: StringName in p.STAT_IDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",6)
		hero_attributes.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation",0)
		row.add_child(info)
		info.add_child(_label(p.STAT_TITLES[id],15,PAPER))
		var value := _label("",13,SOFT)
		info.add_child(value)
		var remove := _action(row,"HeroStatRemove_"+String(id),"−",_adjust_hero_stat.bind(id,-1))
		remove.custom_minimum_size = Vector2(38,41)
		remove.tooltip_text = "Recuperar 1 punto de "+p.STAT_TITLES[id]
		var add := _action(row,"HeroStatAdd_"+String(id),"+",_adjust_hero_stat.bind(id,1))
		add.custom_minimum_size = Vector2(38,41)
		add.tooltip_text = p.STAT_INCREMENTS[id]
		attribute_rows[id] = {"value":value,"add":add,"remove":remove}
	_rule(hero_attributes)
	attribute_note = _label("",13,SOFT)
	attribute_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	attribute_note.custom_minimum_size.y = 36
	hero_attributes.add_child(attribute_note)
	hero_attributes.hide()

func _apply_page(hero_page: bool) -> void:
	sheet_page.visible = hero_page
	sheet_layout.visible = hero_page
	if ui_hidden:
		_toggle_view()
	_frame_stage()
	home_page.visible = not hero_page
	mission_content.visible = not hero_page
	gear_content.visible = false
	hero_powers.visible = hero_page
	hero_attributes.visible = hero_page

func _adjust_hero_stat(id: StringName, delta: int) -> void:
	if in_roster and director.current_map < 0 and not director.loading_map:
		director.progression.adjust_stat(id,delta)

static func _percent(value: float) -> String:
	return ("%.2f" % (value*100.0)).rstrip("0").rstrip(".").replace(".",",")+"%"

func _refresh_hero_attributes(p: Node) -> void:
	var points: int = p.available_stat_points()
	attribute_points.text = ("1 punto disponible" if points == 1 else "%d puntos disponibles" % points)
	attribute_note.text = "Gana XP y sube de nivel para conseguir puntos." if points == 0 else "Se guardan al tocar +. Recupera puntos con −."
	var values := {
		&"vitalidad":"%d HP" % p.max_health(),
		&"potencia":"+"+_percent(p.power_bonus(false)),
		&"magia":"+"+_percent(p.power_bonus(true)),
		&"defensa":_percent(p.damage_reduction()),
		&"critico":_percent(p.crit_chance())
	}
	for id: StringName in p.STAT_IDS:
		var rank: int = p.stat_rank(id)
		var row: Dictionary = attribute_rows[id]
		row.value.text = "%s  ·  %d/%d" % [values[id],rank,p.STAT_LIMIT]
		row.add.disabled = points == 0 or rank >= p.STAT_LIMIT
		row.remove.disabled = rank == 0

func _display(value: String, font_size: int, ink: Color) -> Label:
	var l := _label(value,font_size,ink)
	l.add_theme_font_override("font",DISPLAY_FONT)
	return l

func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = Color("#a57a61a5")
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

func _maps() -> void:
	if selected_hero == &"":
		selected_hero = &"alise"
	director._open_lobby_maps()

func _depart_featured() -> void:
	if selected_hero == &"":
		selected_hero = &"alise"
	director._depart(mission_stage)

func _panel(parent: Control, width: float) -> VBoxContainer:
	var plate := PanelContainer.new()
	plate.custom_minimum_size.x = width
	var style: StyleBoxFlat = director.box(Color("#1d1523f3"),Color("#91654f"),1,12)
	style.set_content_margin_all(16)
	plate.add_theme_stylebox_override("panel",style)
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(plate)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	plate.add_child(box)
	return box

func set_modal(blocked: bool) -> void:
	content.visible = not blocked and not on_title()
	stage.interactive = not blocked and not on_title()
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
	_apply_page(false)
	_empty(actions)
	_empty(roster)
	hero_status.text = "PISTOLERA    /    CRIMSON BURST"
	if greeted and is_visible_in_tree() == false and not on_title():
		_greet.call_deferred() # Back from a mission.
	# Home actions are stable nodes in the scene and dock; the character
	# sheet keeps its own selection actions.
	refresh_loadout()

func show_roster() -> void:
	in_roster = true
	_apply_page(true)
	_empty(actions)
	_empty(roster)
	hero_status.text = "PLANTEL   /   1 PERSONAJE JUGABLE"
	var choose := _action(roster,"SelectAlise","Alise  ·  Pistolera",_select_alise,true)
	select_button = _action(actions,"ConfirmHero","Elegir misión   ›",director._open_lobby_maps,true)
	_action(actions,"RosterBack","Volver al inicio",func(): show_home.call_deferred())
	select_button.disabled = selected_hero != &"alise"
	if not select_button.disabled:
		choose.text = "Alise  ·  Seleccionada"

func _select_alise() -> void:
	selected_hero = &"alise"
	(roster.get_node("SelectAlise") as Button).text = "Alise  ·  Seleccionada"
	hero_status.text = "ALISE LISTA PARA PARTIR"
	select_button.disabled = false

func _toggle_lancer() -> void:
	director.progression.set_lancer_support(not director.progression.lancer_support_enabled)

func _refresh_featured(p: Node) -> void:
	var stage := 0
	var cleared := 0
	for i in range(1,MAP_PREVIEWS.size()):
		if p.mission_completed(i):
			cleared += 1
		elif stage == 0:
			stage = i
	if stage == 0:
		stage = MAP_PREVIEWS.size()-1
	var id: String = director.MAPS[stage][0]
	mission_number.text = "MISIÓN  %s" % id
	mission_progress.text = "%d/4 superadas" % cleared
	mission_name.text = director.MAPS[stage][1]
	mission_goal.text = director.MISSION_GOALS[stage]
	if stage != mission_stage:
		mission_stage = stage
		mission_image.texture = load(MAP_PREVIEWS[stage])
	if not in_roster and is_instance_valid(next_button):
		next_button.text = ("Empezar  " if cleared == 0 else ("Repetir  " if cleared == 4 else "Ir a misión  "))+id

func refresh_loadout() -> void:
	var p: Node = director.progression
	title_progress.text = "Alise   Nv. %d" % p.level
	profile_xp.max_value = p.xp_for_next(p.level)
	profile_xp.value = p.level_xp()
	profile_xp.tooltip_text = "%d / %d XP" % [int(profile_xp.value),int(profile_xp.max_value)]
	build_level.text = "%d HP" % p.max_health()
	_refresh_featured(p)
	_refresh_hero_attributes(p)
	weapon_image.texture = WEAPON_ART.TEXTURES[p.equipped_weapon]
	weapon_button.text = "%s  ›" % p.WEAPON_NAMES[p.equipped_weapon]
	team_status.text = "COMPAÑERO   /   LANCERO" if p.lancer_support_enabled else "COMPAÑERO   /   SIN EQUIPAR"
	team_toggle.text = "Retirar Lancero" if p.lancer_support_enabled else "Equipar Lancero"
	stage.companion = p.lancer_support_enabled and not in_roster
	medallion.ring = profile_xp.value/maxf(1.0,profile_xp.max_value)
	medallion.queue_redraw()
	badges[&"arbol"].visible = p.unspent_points() > 0
	badges[&"stats"].visible = p.available_stat_points() > 0
	team_note.text = "Dispara cuando levante a un esbirro." if p.lancer_support_enabled else "Puede acompañarte en las expediciones."
	team_note.add_theme_color_override("font_color",AQUA_TEXT if p.lancer_support_enabled else SOFT)
	stats_button.text = "Atributos  ·  %d" % p.available_stat_points()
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
		hero_skill_icons[i].texture = art
		hero_skill_names[i].text = "%d  ·  %s" % [i+1,SKILL_ART.NAMES[slot]]
		hero_skill_names[i].tooltip_text = SKILL_ART.DETAILS[slot]
		var summaries := ["Marca al enemigo.", "Deja fuego en el suelo.", "Refuerza tus disparos.",
			"Tres barridos cercanos.", "Remata con poca vida.", "Bloquea y contraataca."]
		hero_skill_details[i].text = summaries[slot]
