extends Control
## Academy-style lobby, using the same character, saved loadout and game actions.
const HERO_HALL := preload("res://assets/ui/alise_hall_portrait.webp")
const LANCER_HALL := preload("res://assets/ui/lancero_hall.webp")
const HALL_TRIM := preload("res://assets/world1/terrain_14.png")
const LANDSCAPE := preload("res://assets/world1/map_14.jpg")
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

class HallGlass extends Control:
	func _draw() -> void:
		var cx := size.x*0.5
		var h := size.y
		var w := minf(210.0,size.x*0.2)
		var rim := Color("#c1895769")
		var silhouette := Color("#1c11267d")
		var arch := PackedVector2Array([Vector2(cx-w,h),Vector2(cx-w,h*0.48),Vector2(cx-w*0.76,h*0.27),Vector2(cx,h*0.08),Vector2(cx+w*0.76,h*0.27),Vector2(cx+w,h*0.48),Vector2(cx+w,h)])
		draw_colored_polygon(arch,Color("#4727402e"))
		draw_polyline(arch,rim,2.0,true)
		for side in [-1.0,1.0]:
			var left: float = cx+float(side)*minf(size.x*0.40,535.0)-17.0
			draw_rect(Rect2(left,h*0.1,34.0,h*0.9),silhouette)
			draw_line(Vector2(left+17.0,h*0.1),Vector2(left+17.0,h),Color("#c1895746"),1.4,true)
		draw_line(Vector2(cx-w*0.5,h*0.225),Vector2(cx-w*0.5,h*0.68),rim,1.2,true)
		draw_line(Vector2(cx+w*0.5,h*0.225),Vector2(cx+w*0.5,h*0.68),rim,1.2,true)
		draw_line(Vector2(cx-w,h*0.48),Vector2(cx+w,h*0.48),rim,1.2,true)
		SEAL.paint(self,Vector2(cx,h*0.32),58.0,Color("#ffc88863"))

class AliseDisplay extends Control:
	const FRAMES: Array[Texture2D] = [
		preload("res://assets/characters/alise/sprites/idle/alise_idle_00.png"),
		preload("res://assets/characters/alise/sprites/idle/alise_idle_01.png"),
		preload("res://assets/characters/alise/sprites/idle/alise_idle_02.png"),
		preload("res://assets/characters/alise/sprites/idle/alise_idle_03.png")
	]
	# All idle frames share this crop and baseline, so the boots never drift.
	const BODY_RECT := Rect2(70,64,186,270)
	const ORDER := [0,1,2,3,2,1]
	var clock := 0.0

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		clock = fposmod(clock+dt,30.0)
		queue_redraw()

	func _draw() -> void:
		var base := Vector2(size.x*0.5,size.y-23)
		var scale_factor := minf(1.30,minf((size.y-25.0)/270.0,(size.x-36.0)/186.0))
		var body_size := BODY_RECT.size*scale_factor
		var center := base-Vector2(0.0,body_size.y*0.55)
		var amber := Color("#e6ae73")
		# Warm light behind the silhouette, not over the face or armor.
		draw_set_transform(center,0.0,Vector2(0.76,1.18))
		for band in range(14,0,-1):
			draw_circle(Vector2.ZERO,float(band)*12.0,Color("#f8bd8310") if band < 7 else Color("#ffc78b07"),true)
		draw_set_transform(base,0.0,Vector2(1.0,0.23))
		draw_circle(Vector2.ZERO,136.0,Color("#211526d6"),true)
		draw_arc(Vector2.ZERO,136.0,0.0,TAU,64,Color(amber,0.66),2.1,true)
		SEAL.paint(self,Vector2.ZERO,118.0,Color(amber,0.53),clock*TAU/30.0)
		draw_set_transform(base,0.0,Vector2(1.0,0.19))
		draw_circle(Vector2(34.0,-10.0),57.0,Color("#1b102db2"),true)
		draw_circle(Vector2(34.0,-10.0),41.0,Color("#150c20b8"),true)
		draw_set_transform(Vector2.ZERO)
		var pose := FRAMES[ORDER[int(clock*4.0)%ORDER.size()]]
		var anchor := Vector2(body_size.x*0.51,body_size.y*0.96)
		draw_texture_rect_region(pose,Rect2(base-anchor,body_size),BODY_RECT,Color.WHITE,false,true)
		for index in 5:
			var rise := fposmod(clock*13.0+float(index)*25.0,130.0)/130.0
			var pos := base+Vector2(cos(float(index)*2.39+clock*TAU/15.0)*128.0,-rise*126.0)
			draw_circle(pos,1.5,Color(amber,0.43*sin(rise*PI)),true)

class HallPortrait extends Control:
	func _draw() -> void:
		var portrait := HERO_HALL
		var h := size.y*1.46
		var w := h*float(portrait.get_width())/float(portrait.get_height())
		var center := Vector2(size.x*0.46,size.y*0.51)
		for band in range(15,0,-1):
			draw_circle(center,float(band)*13.0,Color("#f7ba7410"),true)
		draw_texture_rect(portrait,Rect2(Vector2((size.x-w)*0.48,3),Vector2(w,h)),false)

class HallParty extends Control:
	var companion := false
	func _draw() -> void:
		var y := size.y*0.87
		# A shared marble balcony grounds both party members.
		var edge := y+22.0
		var floor := PackedVector2Array([Vector2(8,y-35),Vector2(size.x-8,y-35),
			Vector2(size.x,edge),Vector2(0,edge)])
		draw_colored_polygon(floor,Color("#8c7766d9"))
		draw_polyline(PackedVector2Array([Vector2(8,y-35),Vector2(size.x-8,y-35),Vector2(size.x,edge),Vector2(0,edge),Vector2(8,y-35)]),Color("#d1b48d"),1.5,true)
		for f in [0.25,0.5,0.75]:
			draw_line(Vector2(size.x*f,y-35),Vector2(size.x*f,edge),Color("#4c3d47aa"),1,true)
		draw_line(Vector2(0,y-8),Vector2(size.x,y-8),Color("#53424d9a"),1,true)
		draw_rect(Rect2(0,edge,size.x,maxf(3,size.y-edge)),Color("#332b35c9"))
		var trim_height := minf(43.0,maxf(3.0,size.y-edge))
		draw_texture_rect_region(HALL_TRIM,Rect2(Vector2(0,edge),Vector2(size.x,trim_height)),
			Rect2(81,414,617,95),Color.WHITE,false,true)
		var base := Vector2(size.x*(0.33 if companion else 0.5),y)
		var ally := Vector2(size.x*0.74,y-8.0)
		_circle_floor(base,92.0,Color("#e9b47d"))
		if companion:
			_circle_floor(ally,82.0,Color("#76bcb1"))
			var h := 196.0
			var w := h*float(LANCER_HALL.get_width())/float(LANCER_HALL.get_height())
			draw_texture_rect(LANCER_HALL,Rect2(ally-Vector2(w/2.0,h),Vector2(w,h)),false,Color("#92ddd0"))
		var hero := AliseDisplay.FRAMES[0]
		var h := 238.0
		var rect := AliseDisplay.BODY_RECT
		var body := rect.size * (h/rect.size.y)
		draw_texture_rect_region(hero,Rect2(base-Vector2(body.x*0.51,body.y*0.96),body),rect,Color.WHITE,false,true)
	func _circle_floor(center: Vector2, radius: float, ink: Color) -> void:
		draw_set_transform(center,0.0,Vector2(1.0,0.22))
		draw_circle(Vector2.ZERO,radius,Color("#211526a8"),true)
		draw_arc(Vector2.ZERO,radius,0,TAU,60,Color(ink,0.64),2,true)
		SEAL.paint(self,Vector2.ZERO,radius-10.0,Color(ink,0.55))
		draw_set_transform(Vector2.ZERO)


var director: Node
var content: CenterContainer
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
var hall_glass: Control
var team_status: Label
var home_page: VBoxContainer
var sheet_layout: HBoxContainer
var group_display: HallParty
var home_team_caption: Label
var home_mission_box: VBoxContainer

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
	shade.colors = PackedColorArray([Color("#14101cf6"),Color("#21132247"),Color("#171019f1")])
	shade.offsets = PackedFloat32Array([0.0,0.51,1.0])
	var wash := GradientTexture2D.new()
	wash.gradient = shade
	wash.width = 256
	wash.height = 4
	wash.fill_to = Vector2(1,0)
	var tint := TextureRect.new()
	tint.texture = wash
	tint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill(tint)
	var glass := HallGlass.new()
	hall_glass = glass
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill(glass)
	glass.resized.connect(glass.queue_redraw)
	content = CenterContainer.new()
	_fill(content)
	var root := VBoxContainer.new()
	root.custom_minimum_size = Vector2(1170,611)
	root.add_theme_constant_override("separation",15)
	content.add_child(root)
	_build_lobby_header(root)
	_rule(root)
	var layout := HBoxContainer.new()
	sheet_layout = layout
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation",24)
	root.add_child(layout)
	_build_expedition_card(layout)
	_build_hero_stage(layout)
	_build_gear_card(layout)
	_build_home_page(root)
	_rule(root)
	var footer := HBoxContainer.new()
	root.add_child(footer)
	var location := _label("SALÓN DEL ALBA   /   DREARIA",13,GOLD)
	location.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(location)
	var key_hint := _label("Saltar: arriba   ·   Ataque: Z   ·   Burst: B",13,SOFT)
	key_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_hint.visible = not DisplayServer.is_touchscreen_available()
	footer.add_child(key_hint)
	director.progression.changed.connect(refresh_loadout)
	show_home()

func _build_lobby_header(root: Control) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",13)
	root.add_child(top)
	var mast := VBoxContainer.new()
	mast.custom_minimum_size.x = 296
	mast.add_theme_constant_override("separation",-2)
	mast.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(mast)
	mast.add_child(_display("Age of Defenders",25,PAPER))
	mast.add_child(_label("D E M O N   S O U L S",12,GOLD))
	var nav := HBoxContainer.new()
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation",6)
	top.add_child(nav)
	nav_home = _nav(nav,"LobbyNavHome","Inicio",func(): show_home.call_deferred())
	_nav(nav,"LobbyNavMaps","Expediciones",_maps)
	nav_hero = _nav(nav,"LobbyNavHero","Personaje",func(): show_roster.call_deferred())
	_nav(nav,"LobbyPractice","Entrenamiento",director._open_practice)
	var profile := VBoxContainer.new()
	profile.custom_minimum_size.x = 159
	profile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	profile.add_theme_constant_override("separation",5)
	top.add_child(profile)
	title_progress = _label("",15,PAPER)
	title_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	profile.add_child(title_progress)
	profile_xp = ProgressBar.new()
	profile_xp.custom_minimum_size.y = 6
	profile_xp.show_percentage = false
	profile_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile_xp.add_theme_stylebox_override("background",director.box(Color("#332332"),Color("#534050"),1,3))
	profile_xp.add_theme_stylebox_override("fill",director.box(Color("#d2a070"),Color.TRANSPARENT,0,3))
	profile.add_child(profile_xp)

func _nav(parent: Control, id: String, label: String, callback: Callable) -> Button:
	var btn := _action(parent,id,label,callback)
	btn.custom_minimum_size = Vector2(105 if label.length() <= 8 else 134,43)
	btn.add_theme_font_size_override("font_size",15)
	btn.add_theme_stylebox_override("normal",director.box(Color("#23192780"),Color("#715364"),1,6))
	btn.add_theme_stylebox_override("hover",director.box(Color("#4b3041"),GOLD,1,6))
	return btn

func _select_nav(hero_page: bool) -> void:
	for btn in [nav_home,nav_hero]:
		if not is_instance_valid(btn):
			continue
		var active: bool = (btn == nav_hero) == hero_page
		btn.add_theme_stylebox_override("normal",director.box(
			Color("#523246") if active else Color("#23192780"),
			Color("#e0b17c") if active else Color("#715364"),1,6))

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
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation",4)
	layout.add_child(middle)
	var hero := AliseDisplay.new()
	hero.name = "AnimatedAlise"
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hero.custom_minimum_size = Vector2(410,360)
	hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_child(hero)
	var identity := _display("Alise",37,PAPER)
	identity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(identity)
	hero_status = _label("",14,GOLD)
	hero_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(hero_status)
	roster = HBoxContainer.new()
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
	var edit := _action(powers,"LobbyEditPowers","Cambiar poderes",director.open_lobby_gear.bind(1))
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
	var tree := _action(upgrades,"LobbyAbilityTree","Árbol de habilidades",director.toggle_progression)
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree.add_theme_font_size_override("font_size",13)
	tree.custom_minimum_size.y = 42
	stats_button = _action(upgrades,"LobbyStats","Estadísticas",director.open_lobby_stats)
	stats_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_button.add_theme_font_size_override("font_size",13)
	stats_button.custom_minimum_size.y = 42
	solar_prize = _action(right,"LobbyFinalePrize","Reclamar premio solar",director._show_finale_reward,true)
	_build_hero_attributes(side)

func _build_home_page(root: VBoxContainer) -> void:
	home_page = VBoxContainer.new()
	home_page.name = "HallHome"
	home_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	home_page.add_theme_constant_override("separation",9)
	root.add_child(home_page)
	var vista := HBoxContainer.new()
	vista.name = "HallVista"
	vista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vista.add_theme_constant_override("separation",13)
	home_page.add_child(vista)
	var left := Control.new()
	left.custom_minimum_size.x = 372
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	vista.add_child(left)
	var portrait := HallPortrait.new()
	portrait.name = "HallAlisePortrait"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(portrait)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait.resized.connect(portrait.queue_redraw)
	var name_plate := VBoxContainer.new()
	name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(name_plate)
	name_plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	name_plate.offset_top = -88
	name_plate.offset_left = 15
	name_plate.offset_right = -6
	name_plate.add_child(_display("ALISE",36,PAPER))
	name_plate.add_child(_label("CAZADORA CARMESÍ  ·  PISTOLERA",13,GOLD))
	var mid := VBoxContainer.new()
	mid.name = "HallTeam"
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.custom_minimum_size.x = 360
	mid.add_theme_constant_override("separation",5)
	vista.add_child(mid)
	var hall_title := _display("Guardia del Alba",23,PAPER)
	hall_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(hall_title)
	home_team_caption = _label("",13,AQUA_TEXT)
	home_team_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(home_team_caption)
	group_display = HallParty.new()
	group_display.name = "HallPartyDisplay"
	group_display.custom_minimum_size.y = 259
	group_display.size_flags_vertical = Control.SIZE_EXPAND_FILL
	group_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(group_display)
	group_display.resized.connect(group_display.queue_redraw)
	var subline := _label("SANTUARIO DE DREARIA",13,GOLD)
	subline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(subline)
	var right := _panel(vista,278)
	right.add_child(_display("Próxima expedición",18,PAPER))
	# The original mission nodes are retained and updated from the same save.
	mission_content.reparent(right,false)
	home_mission_box = right
	mission_name.custom_minimum_size.y = 0
	mission_goal.custom_minimum_size.y = 32
	next_button = _action(right,"LobbyFeaturedMission","Empezar misión",_depart_featured,true)
	_action(right,"LobbyAllMissions","Mapa de expediciones",_maps)
	solar_prize.reparent(right,false)
	var tray := PanelContainer.new()
	var back: StyleBoxFlat = director.box(Color("#211624e6"),Color("#b1845b"),1,11)
	back.set_content_margin_all(8)
	tray.add_theme_stylebox_override("panel",back)
	home_page.add_child(tray)
	var dock := HBoxContainer.new()
	dock.name = "HallCommandDock"
	dock.add_theme_constant_override("separation",7)
	tray.add_child(dock)
	var roster_access := _action(dock,"OpenRoster","Personaje",func(): show_roster.call_deferred())
	_style_dock(roster_access,"hero")
	for spec in [[weapon_button,"weapon"],[find_child("LobbyEditPowers",true,false),"power"],
		[find_child("LobbyAbilityTree",true,false),"tree"],[stats_button,"stats"],[team_toggle,"party"]]:
		var button: Button = spec[0]
		button.reparent(dock,false)
		_style_dock(button,spec[1])

func _style_dock(button: Button, emblem: String) -> void:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(145,72)
	button.add_theme_font_size_override("font_size",15)
	button.add_theme_stylebox_override("normal",director.box(Color("#322132"),Color("#795c61"),1,7))
	button.add_theme_stylebox_override("hover",director.box(Color("#613340"),GOLD,1,7))
	button.icon = _dock_icon(emblem)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override("icon_max_width",35)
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
	_select_nav(hero_page)
	hall_glass.visible = hero_page
	sheet_layout.visible = hero_page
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
	_apply_page(false)
	_empty(actions)
	_empty(roster)
	hero_status.text = "PISTOLERA    /    CRIMSON BURST"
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
	title_progress.text = "ALISE  ·  NV. %d" % p.level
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
	group_display.companion = p.lancer_support_enabled
	group_display.queue_redraw()
	home_team_caption.text = "ALISE  ·  LANCERO ALIADO" if p.lancer_support_enabled else "ALISE  ·  1/2 PUESTOS OCUPADOS"
	team_note.text = "Dispara cuando levante a un esbirro." if p.lancer_support_enabled else "Puede acompañarte en las expediciones."
	team_note.add_theme_color_override("font_color",AQUA_TEXT if p.lancer_support_enabled else SOFT)
	stats_button.text = "Stats  ·  %d pts." % p.available_stat_points()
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
