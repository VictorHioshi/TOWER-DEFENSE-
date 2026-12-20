extends PanelContainer
## A deliberately informational class list: no dormant classes can be selected.

var director: Node
var progression: Node
var rank_label: Label
var xp_bar: ProgressBar
var xp_label: Label
var points_label: Label
var combat_label: Label
var passive_buttons: Dictionary = {}

func prepare(owner_node: Node) -> void:
	director = owner_node
	progression = director.get_node("/root/Progression")
	name = "AliseProgressionPanel"
	add_theme_stylebox_override("panel",director.box(Color("#171321"),Color("#c7916b"),1,14))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -330
	offset_right = 330
	offset_top = -215
	offset_bottom = 215
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,17)
	add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	margin.add_child(body)
	var gold := Color("#efc18e")
	var pale := Color("#fff1e0")
	body.add_child(director.note("ALISE  ·  PISTOLERO",22,gold))
	rank_label = director.note("",16,pale)
	body.add_child(rank_label)
	xp_bar = ProgressBar.new()
	xp_bar.show_percentage = false
	xp_bar.custom_minimum_size.y = 8.0
	xp_bar.add_theme_stylebox_override("background",director.box(Color("#331f32"),Color("#69434e"),1,3))
	xp_bar.add_theme_stylebox_override("fill",director.box(Color("#d99e69"),Color("#d99e69"),0,3))
	body.add_child(xp_bar)
	xp_label = director.note("",14,pale)
	body.add_child(xp_label)
	combat_label = director.note("",15,gold)
	body.add_child(combat_label)
	points_label = director.note("",16,pale)
	body.add_child(points_label)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",7)
	body.add_child(grid)
	for id: StringName in progression.PASSIVE_ORDER:
		var entry: Dictionary = progression.PASSIVES[id]
		var card: Button = director.button("")
		card.name = "Passive_" + String(id)
		card.custom_minimum_size = Vector2(190,54)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_font_size_override("font_size",14)
		card.add_theme_color_override("font_disabled_color",Color("#c8aeb8"))
		card.tooltip_text = "%s. Requiere nivel %d." % [entry.description,entry.rank]
		card.pressed.connect(_buy.bind(id))
		passive_buttons[id] = card
		grid.add_child(card)
	var reserve: Label = director.note("Otras clases en diseño, aún no jugables",13,gold)
	body.add_child(reserve)
	var list: Label = director.note("Mago · Asesino · Lancero · Arquero · Guerrero · Nigromante · Defensor",12,pale)
	body.add_child(list)
	var close: Button = director.button("Volver al juego  ·  P")
	close.name = "CloseProgression"
	close.custom_minimum_size.y = 37
	close.pressed.connect(director.toggle_progression)
	body.add_child(close)
	progression.changed.connect(refresh)
	refresh()
	hide()

func _buy(id: StringName) -> void:
	progression.unlock(id)

func refresh() -> void:
	if not is_instance_valid(rank_label):
		return
	var level: int = progression.level
	rank_label.text = "Nivel %d / %d" % [level,progression.MAX_LEVEL]
	var span := maxi(1,progression.xp_for_next(level))
	xp_bar.max_value = float(span)
	xp_bar.value = float(progression.level_xp()) if level < progression.MAX_LEVEL else 1.0
	xp_label.text = "%d / %d XP para el próximo nivel" % [progression.level_xp(),span] if level < progression.MAX_LEVEL else "Nivel máximo"
	var stats: Dictionary = progression.class_burst_stats()
	combat_label.text = "Crítico %d%%  ·  +%d%% daño de crítico  |  Burst +%d%% físico / +%d%% defensa / +%d%% magia" % [
		roundi(progression.crit_chance()*100.0),roundi(progression.BASE_CRIT_DAMAGE*100.0),
		roundi(float(stats.physical)*100.0),roundi(float(stats.defense)*100.0),roundi(float(stats.magic)*100.0)]
	points_label.text = "%d punto(s) de pasiva  ·  elige una mejora" % progression.unspent_points() if progression.unspent_points() > 0 else "Gana XP venciendo enemigos y saliendo de una mazmorra."
	for id: StringName in progression.PASSIVE_ORDER:
		var entry: Dictionary = progression.PASSIVES[id]
		var card: Button = passive_buttons[id]
		var learned: bool = progression.owned.has(id)
		var footer := "Aprendida" if learned else ("Aprender · 1 punto" if progression.can_unlock(id) else "Nivel %d" % entry.rank)
		if not learned and entry.requires != &"" and not progression.owned.has(entry.requires):
			footer = "Antes: " + String(progression.PASSIVES[entry.requires].title)
		card.text = "%s\n%s\n%s" % [entry.title,entry.description,footer]
		card.disabled = not progression.can_unlock(id)
		var fill := Color("#603647") if learned else Color("#342639")
		card.add_theme_stylebox_override("disabled",director.box(fill,Color("#a8806a") if learned else Color("#5f4c60"),1,8))
