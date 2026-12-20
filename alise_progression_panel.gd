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
var mastery_buttons: Array[Button] = []
var weapon_buttons: Array[Button] = []
var skill_selectors: Array[OptionButton] = []
var mastery_points: Label
var stats_tab: Control
var tabs: TabContainer
var stat_available: Label
var stat_help: Label
var stat_rows: Dictionary = {}
var link_summary: Label
const GOLD := Color("#efc18e")
const PALE := Color("#fff1e0")
const WEAPON_TRAITS: Array[String] = [
	"Más tiempo para completar el enlace.",
	"El disparo atraviesa a otro rival con el 55% de daño.",
	"Mayor presión de daño contra guardias armadas.",
]
const MASTERY_TRAITS: Array[String] = [
	"Rematar un enlace da +12 a la carga, fuera de Burst.",
	"El impacto aéreo marca; tu siguiente bala suma 16 de daño base.",
	"Un disparo durante la apertura rompe la armadura por 1,5 s.",
]
const BASIC_NAMES: Array[String] = ["Retícula", "Ascuas", "Recarga", "Danza", "Ejecución", "Escudo"]

func prepare(owner_node: Node) -> void:
	director = owner_node
	progression = director.get_node("/root/Progression")
	name = "AliseProgressionPanel"
	add_theme_stylebox_override("panel",director.box(Color("#171321"),Color("#c7916b"),1,14))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -330
	offset_right = 330
	offset_top = -255
	offset_bottom = 255
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,17)
	add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	margin.add_child(body)
	var gold := Color("#efc18e")
	var pale := Color("#fff1e0")
	body.add_child(director.note("ALISE  ·  PROGRESO",22,gold))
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
	tabs = TabContainer.new()
	tabs.name = "ProgressionPages"
	tabs.add_theme_font_size_override("font_size",17)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size.y = 315.0
	body.add_child(tabs)
	_build_weapons(tabs)
	_build_loadout(tabs)
	var general := _page(tabs,"Pasivas generales")
	combat_label = director.note("",15,gold)
	general.add_child(combat_label)
	points_label = director.note("",16,pale)
	general.add_child(points_label)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",7)
	general.add_child(grid)
	for id: StringName in progression.PASSIVE_ORDER:
		var entry: Dictionary = progression.PASSIVES[id]
		var card: Button = director.button("")
		card.name = "Passive_" + String(id)
		card.custom_minimum_size = Vector2(176,56)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_font_size_override("font_size",14)
		card.add_theme_color_override("font_disabled_color",Color("#c8aeb8"))
		card.tooltip_text = "%s. Requiere nivel %d." % [entry.description,entry.rank]
		card.pressed.connect(_buy.bind(id))
		passive_buttons[id] = card
		grid.add_child(card)
	var reserve: Label = director.note("Otras clases en diseño, aún no jugables",13,gold)
	general.add_child(reserve)
	var list: Label = director.note("Mago · Asesino · Lancero · Arquero · Guerrero · Nigromante · Defensor",12,pale)
	general.add_child(list)
	_build_stats(tabs)
	var close: Button = director.button("Volver al juego  ·  P")
	close.name = "CloseProgression"
	close.custom_minimum_size.y = 37
	close.pressed.connect(director.toggle_progression)
	body.add_child(close)
	progression.changed.connect(refresh)
	refresh()
	hide()

func _page(tabs: TabContainer, title: String) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.name = title
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,12)
	tabs.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",10)
	margin.add_child(col)
	return col

func _build_weapons(tabs: TabContainer) -> void:
	var col := _page(tabs,"Armas")
	col.add_child(director.note("El arma equipada se aplica al entrar a una etapa.",15,PALE))
	mastery_points = director.note("",15,GOLD)
	col.add_child(mastery_points)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	col.add_child(row)
	for w in progression.WEAPON_NAMES.size():
		var card := VBoxContainer.new()
		card.custom_minimum_size.x = 184.0
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_constant_override("separation",7)
		row.add_child(card)
		var pick: Button = director.button("")
		pick.name = "EquipWeapon_%d" % w
		pick.custom_minimum_size.y = 42.0
		pick.pressed.connect(_equip.bind(w))
		card.add_child(pick)
		weapon_buttons.append(pick)
		_wrapped(card, WEAPON_TRAITS[w], PALE, 42.0)
		var spec: Dictionary = progression.PASSIVES[progression.WEAPON_PASSIVE_IDS[w]]
		card.add_child(director.note(String(spec.title),15,GOLD))
		_wrapped(card, MASTERY_TRAITS[w], PALE, 64.0)
		var buy: Button = director.button("")
		buy.name = "MasterWeapon_%d" % w
		buy.custom_minimum_size.y = 40.0
		buy.pressed.connect(_buy_weapon.bind(w))
		card.add_child(buy)
		mastery_buttons.append(buy)

func _wrapped(parent: VBoxContainer, words: String, tone: Color, height: float) -> void:
	var label: Label = director.note(words,14,tone)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.y = height
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)

func _build_loadout(tabs: TabContainer) -> void:
	var col := _page(tabs,"Poderes activos")
	col.add_child(director.note("Equipa tres poderes. Los cambios en pausa se aplican al volver.",15,PALE))
	col.add_child(director.note("También puedes probar las seis habilidades en la arena de práctica.",14,GOLD))
	for slot in 3:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",12)
		col.add_child(row)
		var key_name: Label = director.note("Espacio %d" % (slot+1),16,PALE)
		key_name.custom_minimum_size.x = 115.0
		row.add_child(key_name)
		var select := OptionButton.new()
		select.name = "ActivePower_%d" % slot
		select.custom_minimum_size.y = 45.0
		select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		select.add_theme_font_size_override("font_size",16)
		select.get_popup().add_theme_font_size_override("font_size",16)
		select.get_popup().add_theme_constant_override("v_separation",18)
		for title in BASIC_NAMES:
			select.add_item(title)
		select.item_selected.connect(_set_power.bind(slot))
		row.add_child(select)
		skill_selectors.append(select)
	link_summary = director.note("",14,GOLD)
	link_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(link_summary)

func _build_stats(container: TabContainer) -> void:
	var col := _page(container,"Estadísticas")
	stats_tab = col.get_parent()
	col.add_theme_constant_override("separation",7)
	stat_available = director.note("",19,GOLD)
	col.add_child(stat_available)
	stat_help = director.note("",14,PALE)
	col.add_child(stat_help)
	for id: StringName in progression.STAT_IDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		col.add_child(row)
		var title: Label = director.note(progression.STAT_TITLES[id],16,PALE)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.custom_minimum_size.x = 122
		row.add_child(title)
		var value: Label = director.note("",15,GOLD)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(value)
		var rank_readout: Label = director.note("",14,PALE)
		rank_readout.custom_minimum_size.x = 58
		row.add_child(rank_readout)
		var remove: Button = director.button("−")
		remove.name = "StatRemove_"+String(id)
		remove.custom_minimum_size = Vector2(44,40)
		remove.pressed.connect(_adjust_stat.bind(id,-1))
		row.add_child(remove)
		var add: Button = director.button("+")
		add.name = "StatAdd_"+String(id)
		add.custom_minimum_size = Vector2(44,40)
		add.pressed.connect(_adjust_stat.bind(id,1))
		row.add_child(add)
		stat_rows[id] = {"value":value,"rank":rank_readout,"remove":remove,"add":add}
	col.add_child(director.note("+1 punto de estadística por nivel, aparte de las pasivas.",14,GOLD))

func show_stats() -> void:
	tabs.current_tab = stats_tab.get_index()
	refresh()

func _adjust_stat(id: StringName, delta: int) -> void:
	if director.current_map < 0:
		progression.adjust_stat(id,delta)

func _percent(value: float) -> String:
	return ("%.2f" % (value*100.0)).rstrip("0").rstrip(".").replace(".",",")+"%"

func _refresh_stats() -> void:
	var points: int = progression.available_stat_points()
	var editable: bool = director.current_map < 0
	stat_available.text = "Puntos de estadísticas: %d" % points
	stat_help.text = "Reparte o recupera puntos sin coste. Los valores son fuera de Burst." if editable else "Vuelve al inicio para redistribuir sin alterar esta partida."
	var current := {
		&"vitalidad":"%d HP" % progression.max_health(),
		&"potencia":"+"+_percent(progression.power_bonus(false)),
		&"magia":"+"+_percent(progression.power_bonus(true)),
		&"defensa":_percent(progression.damage_reduction()),
		&"critico":_percent(progression.crit_chance()),
	}
	for id: StringName in stat_rows:
		var item: Dictionary = stat_rows[id]
		var rank: int = progression.stat_rank(id)
		item.value.text = current[id]+"   ·   "+String(progression.STAT_INCREMENTS[id])+"/pto."
		item.rank.text = "%d/%d" % [rank,progression.STAT_LIMIT]
		item.add.disabled = not editable or points == 0 or rank >= progression.STAT_LIMIT
		item.remove.disabled = not editable or rank <= 0

func _equip(weapon: int) -> void:
	progression.equip_weapon(weapon)

func _buy_weapon(weapon: int) -> void:
	progression.unlock_weapon_passive(weapon)

func _set_power(power: int, slot: int) -> void:
	var powers: Array[int] = progression.active_skills.duplicate()
	powers[slot] = power
	if progression.set_active_skills(powers):
		director.apply_equipped_powers()
	refresh()

func _refresh_loadout() -> void:
	mastery_points.text = "%s equipado  ·  %d puntos de pasiva" % [progression.WEAPON_NAMES[progression.equipped_weapon],progression.unspent_points()]
	for w in weapon_buttons.size():
		var selected: bool = progression.equipped_weapon == w
		var pick := weapon_buttons[w]
		pick.text = progression.WEAPON_NAMES[w]
		pick.add_theme_color_override("font_disabled_color",GOLD)
		pick.disabled = selected
		if selected:
			pick.add_theme_stylebox_override("disabled",director.box(Color("#613848"),GOLD,1,8))
		var id: StringName = progression.WEAPON_PASSIVE_IDS[w]
		var learned: bool = progression.weapon_passive(w) > 0
		var enabled: bool = progression.can_unlock(id)
		var buy := mastery_buttons[w]
		buy.text = "Aprendida" if learned else ("Aprender · 1 punto" if enabled else ("Nivel 2" if progression.level < 2 else "Sin puntos"))
		buy.disabled = not enabled
	for slot in skill_selectors.size():
		var select := skill_selectors[slot]
		var selected: int = progression.active_skills[slot]
		for i in BASIC_NAMES.size():
			select.set_item_disabled(i,i != selected and progression.active_skills.has(i))
		select.select(selected)
	var equipped: Array[int] = progression.active_skills
	var routes := PackedStringArray()
	if 0 in equipped:
		routes.append("Retícula → ataque" if 2 not in equipped else "Recarga → Retícula → ataque")
	if 1 in equipped and 3 in equipped:
		routes.append("Ascuas → Danza")
	link_summary.text = "Enlaces de este equipo: "+("ninguno entre los poderes elegidos." if routes.is_empty() else "  /  ".join(routes))

func _buy(id: StringName) -> void:
	progression.unlock(id)

func refresh() -> void:
	if not is_instance_valid(rank_label):
		return
	_refresh_loadout()
	_refresh_stats()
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
		var footer := "Aprendida" if learned else ("Aprender · 1 punto" if progression.can_unlock(id) else ("Nivel %d" % entry.rank if level < int(entry.rank) else "Sin puntos"))
		if not learned and entry.requires != &"" and not progression.owned.has(entry.requires):
			footer = "Antes: " + String(progression.PASSIVES[entry.requires].title)
		card.text = "%s\n%s\n%s" % [entry.title,entry.description,footer]
		card.disabled = not progression.can_unlock(id)
		var fill := Color("#603647") if learned else Color("#342639")
		card.add_theme_stylebox_override("disabled",director.box(fill,Color("#a8806a") if learned else Color("#5f4c60"),1,8))
