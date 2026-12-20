extends PanelContainer
## Presentation only: campaign owns settlement, pause and navigation.
signal continue_requested
signal lobby_requested
const GOLD := Color("#f4cb90")
const PALE := Color("#fff0e2")
const SOFT := Color("#dbc0cc")
var title_label: Label
var summary_label: Label
var xp_value: Label
var level_value: Label
var time_value: Label
var points_label: Label
var continue_button: Button

func prepare(director: Node) -> void:
	name = "WorldOneDebrief"
	add_theme_stylebox_override("panel",director.box(Color("#191321"),Color("#b38b69"),1,18))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -312
	offset_right = 312
	offset_top = -184
	offset_bottom = 172
	var pad := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		pad.add_theme_constant_override("margin_"+side,18)
	add_child(pad)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",11)
	pad.add_child(body)
	body.add_child(director.note("MUNDO I   /   MISIÓN COMPLETADA",16,GOLD))
	title_label = director.note("",31,PALE)
	title_label.name = "MissionTitle"
	body.add_child(title_label)
	summary_label = director.note("",17,SOFT)
	summary_label.name = "MissionSummary"
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.custom_minimum_size.y = 38
	body.add_child(summary_label)
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation",10)
	body.add_child(metrics)
	xp_value = _metric(director,metrics,"MissionXP","EXPERIENCIA",GOLD)
	level_value = _metric(director,metrics,"MissionLevel","NIVEL DE ALISE",PALE)
	time_value = _metric(director,metrics,"MissionTime","TIEMPO EN MISIÓN",Color("#c9b4e6"))
	points_label = director.note("",17,PALE)
	points_label.name = "MissionPoints"
	points_label.custom_minimum_size.y = 31
	body.add_child(points_label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	body.add_child(actions)
	var home_button: Button = director.button("Volver al lobby")
	home_button.name = "DebriefLobby"
	home_button.custom_minimum_size.y = 52
	home_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_button.pressed.connect(func(): lobby_requested.emit())
	actions.add_child(home_button)
	continue_button = director.button("Siguiente misión  ›")
	continue_button.name = "DebriefContinue"
	continue_button.custom_minimum_size.y = 52
	continue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	continue_button.add_theme_stylebox_override("normal",director.box(Color("#5f313e"),GOLD,1,8))
	continue_button.pressed.connect(func(): continue_requested.emit())
	actions.add_child(continue_button)
	hide()

func _metric(director: Node,row: HBoxContainer,id: String,caption: String,tint: Color) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 74
	card.add_theme_stylebox_override("panel",director.box(Color("#281d31"),Color("#624857"),1,9))
	row.add_child(card)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation",3)
	card.add_child(lines)
	var value: Label = director.note("",25,tint)
	value.name = id
	lines.add_child(value)
	lines.add_child(director.note(caption,12,SOFT))
	return value

func show_report(report: Dictionary) -> void:
	title_label.text = String(report.get("title","Misión completada"))
	summary_label.text = String(report.get("summary","Objetivo completado."))
	var team_links := int(report.get("team_links",0))
	if team_links > 0:
		summary_label.text += "\nEnlaces con el Lancero: %d" % team_links
	xp_value.text = "+%d XP" % maxi(0,int(report.get("xp",0)))
	var before := maxi(1,int(report.get("level_before",1)))
	var after := maxi(before,int(report.get("level_after",before)))
	level_value.text = "%d → %d" % [before,after] if after > before else str(after)
	var seconds := maxi(0,int(report.get("elapsed",0.0)))
	time_value.text = "%02d:%02d" % [floori(float(seconds)/60.0),seconds%60]
	var points := PackedStringArray()
	var stat_points := maxi(0,int(report.get("stat_points",0)))
	var passive_points := maxi(0,int(report.get("passive_points",0)))
	if stat_points > 0:
		points.append("+%d para estadísticas" % stat_points)
	if passive_points > 0:
		points.append("+%d para pasivas" % passive_points)
	points_label.text = "Puntos ganados: "+"   ·   ".join(points) if not points.is_empty() else "Sin puntos nuevos en esta misión."
	continue_button.visible = not bool(report.get("final_stage",false))
	show()
