extends CenterContainer
## A compact, non-interactive XP meter that stays visible during play.

var profile: Node
var bar: ProgressBar
var caption: Label

func _ready() -> void:
	name = "XPProgressMeter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile = get_node("/root/Progression")
	bar = ProgressBar.new()
	bar.name = "DungeonXP"
	bar.custom_minimum_size = Vector2(215.0, 18.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background",_style(Color("#211a2b"),Color("#c69276"),1))
	bar.add_theme_stylebox_override("fill",_style(Color("#ac6b4f"),Color("#efb482"),1))
	add_child(bar)
	caption = Label.new()
	caption.name = "XPAmount"
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color",Color("#fff2df"))
	caption.add_theme_color_override("font_outline_color",Color("#241a27"))
	caption.add_theme_constant_override("outline_size",4)
	caption.add_theme_font_size_override("font_size",12)
	bar.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	profile.changed.connect(refresh)
	refresh()

func refresh() -> void:
	var needed: int = profile.xp_for_next(profile.level)
	if needed <= 0:
		bar.max_value = 1
		bar.value = 1
		caption.text = "XP  ·  Nivel máximo"
	else:
		var current: int = profile.level_xp()
		bar.max_value = needed
		bar.value = current
		caption.text = "XP  %d / %d" % [current,needed]

func _style(fill: Color, border: Color, border_size: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_size)
	style.set_corner_radius_all(5)
	return style
