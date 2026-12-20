extends Control
## The world director owns the actual preparation. This surface has no fake progress.
const SEAL := preload("res://sun_seal.gd")
const ART: Array[Texture2D] = [
	preload("res://assets/world1/map_11.jpg"),
	preload("res://assets/world1/map_12.jpg"),
	preload("res://assets/world1/map_13.jpg"),
	preload("res://assets/world1/map_14.jpg"),
]
const TIPS := [
	"Las oleadas entran al caer el último enemigo. Usa las plataformas para cambiar de altura.",
	"Mantén abajo y pulsa Salto para atravesar solo la plataforma en la que estás.",
	"Los grifos quedan expuestos después del picado. Esquiva primero y contraataca.",
	"Esquiva mientras el Gólem tenga la coraza cerrada. Ataca en la abertura.",
]
const DUO_TIPS := [
	"Cuando el Lancero levante a un enemigo, dispara hacia arriba para activar el remate.",
	"Mantén abajo y pulsa Salto para atravesar solo la plataforma en la que estás.",
	"Los grifos quedan expuestos después del picado. Esquiva primero y contraataca.",
	"Acierta un disparo durante la abertura del Gólem para que el Lancero remate.",
]
const GOLD := Color("#efc28b")
const PALE := Color("#fff0dc")
var poster: TextureRect
var destination: Label
var party: Label
var tip: Label
var stage := 0
var angle := 0.0
var reveal := 0.0

func prepare() -> void:
	name = "MissionDeparture"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	poster = TextureRect.new()
	poster.name = "DestinationArt"
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(poster)
	poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color("#13101de0"),Color("#20142316"),Color("#18101d70"),Color("#120e19")])
	fade.offsets = PackedFloat32Array([0.0,0.34,0.63,1.0])
	var shade := GradientTexture2D.new()
	shade.gradient = fade
	shade.fill_to = Vector2(0,1)
	shade.width = 4
	shade.height = 256
	var veil := TextureRect.new()
	veil.texture = shade
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dock := CenterContainer.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dock.anchor_top = 0.51
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.custom_minimum_size.x = 580
	stack.add_theme_constant_override("separation",7)
	dock.add_child(stack)
	stack.add_child(_label("EXPEDICIÓN   /   MUNDO I",15,GOLD))
	destination = _label("",40,PALE)
	stack.add_child(destination)
	party = _label("",17,GOLD)
	stack.add_child(party)
	tip = _label("",18,PALE)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(tip)
	stack.add_child(_label("PREPARANDO LA MISIÓN",13,GOLD))
	var ornaments := Control.new()
	ornaments.name = "GateOrnaments"
	ornaments.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ornaments)
	ornaments.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ornaments.draw.connect(_paint_gate.bind(ornaments))
	resized.connect(ornaments.queue_redraw)
	hide()
	set_process(false)

func _label(value: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_color_override("font_outline_color",Color("#1d1526"))
	label.add_theme_constant_override("outline_size",6)
	return label

func begin(index: int, stage_title: String, duo: bool) -> void:
	stage = index
	reveal = 0.0
	angle = 0.0
	poster.texture = ART[index-1]
	destination.text = stage_title
	party.text = "ALISE   +   LANCERO" if duo else "ALISE"
	tip.text = DUO_TIPS[index-1] if duo else TIPS[index-1]
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	show()
	grab_focus()
	set_process(true)
	get_node("GateOrnaments").queue_redraw()

func ready_to_enter() -> void:
	stage = 0
	reveal = 0.001
	release_focus()
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	if stage > 0:
		angle = fposmod(angle+dt*0.85,TAU)
	elif reveal > 0.0:
		reveal = minf(reveal+dt/0.22,1.0)
		modulate.a = 1.0-smoothstep(0.0,1.0,reveal)
		if reveal >= 1.0:
			hide()
			poster.texture = null
			set_process(false)
	get_node("GateOrnaments").queue_redraw()

func _paint_gate(canvas: Control) -> void:
	var s := canvas.size
	var center := Vector2(s.x*0.5,s.y*0.39)
	# Framed like the two halves of a cathedral door. The trim moves outward on reveal.
	var edge := s.x*(0.052-0.06*reveal)
	for direction in [-1.0,1.0]:
		var x: float = s.x*0.5+float(direction)*(s.x*0.5-edge)
		var outside: float = 0.0 if direction < 0.0 else x
		canvas.draw_rect(Rect2(outside,0.0,maxf(edge,0.0),s.y),Color("#211622e8"))
		canvas.draw_line(Vector2(x,12),Vector2(x,s.y-12),Color("#c0996c"),1.6,true)
	canvas.draw_circle(center,59.0,Color("#1a111bdc"),true,-1.0,true)
	SEAL.paint(canvas,center,53.0,GOLD,angle)
