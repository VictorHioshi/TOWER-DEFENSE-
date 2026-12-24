extends CanvasLayer
## Slim portrait strip with the power's name. Sits by the skill buttons, clear
## of the fight, and never takes input.
const PORTRAIT := preload("res://assets/alise/evolution/burst_cutin_hd.webp")
const LIFE := 0.95
var age := LIFE
var title := ""
var board: Control
var lettering: Font

func _ready() -> void:
	layer = 8
	lettering = ThemeDB.fallback_font
	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	board.draw.connect(_paint)
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.hide()
	set_process(false)

func call_out(text: String) -> void:
	title = text
	age = 0.0
	board.show()
	set_process(true)

func _process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		board.hide()
		set_process(false)
	board.queue_redraw()

func _paint() -> void:
	var k := age/LIFE
	var enter := 1.0-pow(1.0-clampf(age/0.13,0.0,1.0),3.0)
	var fade := 1.0-smoothstep(0.74,1.0,k)
	var at := Vector2(112.0-260.0*(1.0-enter),150.0)
	var wide := 330.0
	var tall := 74.0
	const LEAN := 26.0
	var shape := PackedVector2Array([at+Vector2(LEAN,0),at+Vector2(wide,0),at+Vector2(wide-LEAN,tall),at+Vector2(0,tall)])
	board.draw_colored_polygon(shape,Color(0.10,0.02,0.07,0.88*fade))
	# Eyes band of the portrait, cut with the same lean; face to the right.
	var sheet := PORTRAIT.get_size()
	var band := Rect2(sheet*Vector2(0.17,0.255),sheet*Vector2(0.50,0.50*sheet.x/sheet.y*tall/wide))
	var slide := Vector2(10.0*k,0)
	var uv := PackedVector2Array()
	for p in shape:
		var q := (p-at)/Vector2(wide,tall)
		uv.append((band.position+slide+band.size*q)/sheet)
	board.draw_polygon(shape,PackedColorArray([Color(1,1,1,0.95*fade)]),uv,PORTRAIT)
	board.draw_polygon(shape,PackedColorArray([Color(0.25,0.01,0.08,0.10*fade),Color(0.25,0.01,0.08,0.10*fade),Color(0.12,0.0,0.05,0.35*fade),Color(0.12,0.0,0.05,0.95*fade)]))
	board.draw_line(shape[0],shape[1],Color("#ffb14e",fade),2.5,true)
	board.draw_line(shape[3],shape[2],Color("#ff3049",fade),3.5,true)
	var size_px := 22
	while size_px > 13 and lettering.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x > wide-58.0:
		size_px -= 1
	var pen := at+Vector2(16.0,tall-13.0)
	board.draw_string_outline(lettering,pen,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,5,Color(0.14,0.01,0.06,fade))
	board.draw_string(lettering,pen,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,Color(1.0,0.95,0.86,fade))
