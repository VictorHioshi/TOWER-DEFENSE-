extends CanvasLayer
## Consecutive confirmed hits. Presentation only: no damage, score or timing.
const HOLD := 2.2
const SHOW_FROM := 2
const RANKS := [[60,"DEMONIO CARMESÍ",Color("#ff4f63")],[35,"IMPARABLE",Color("#ff8a4c")],
	[20,"FEROZ",Color("#ffc05e")],[8,"BIEN",Color("#bfe9ff")]]
var hits := 0
var left := 0.0
var pop := 0.0
var board: Control
var lettering: Font

func _ready() -> void:
	layer = 9
	lettering = load("res://assets/ui/Cinzel.ttf") as Font
	if lettering == null: # A bare script run may not have imported fonts.
		lettering = ThemeDB.fallback_font
	board = Control.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_paint)
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.hide()

func register() -> void:
	hits += 1
	left = HOLD
	pop = 1.0
	board.visible = hits >= SHOW_FROM
	board.queue_redraw()

func clear() -> void:
	hits = 0
	left = 0.0
	board.hide()

func rank() -> Array:
	for entry: Array in RANKS:
		if hits >= int(entry[0]):
			return entry
	return []

func _process(delta: float) -> void:
	if hits == 0:
		return
	left -= delta
	pop = maxf(0.0,pop-delta*7.0)
	if left <= 0.0:
		clear()
	elif board.visible:
		board.queue_redraw()

func _paint() -> void:
	var grade := rank()
	var tint: Color = grade[2] if not grade.is_empty() else Color("#fff1dc")
	var fade := smoothstep(0.0,0.35,left)
	var number := str(hits)
	var digits := lettering.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,54).x
	# Left of the skill column on every aspect ratio, right edge aligned.
	var anchor := Vector2(board.size.x-196.0,196.0)
	board.draw_set_transform(anchor,-0.05,Vector2.ONE*(1.0+pop*pop*0.30))
	_text(number,Vector2(-digits-62.0,0),54,tint,fade)
	_text("GOLPES",Vector2(-56.0,-2.0),15,Color("#fff1dc"),fade)
	board.draw_line(Vector2(-digits-62.0,9),Vector2(-digits-62.0+(digits+62.0)*clampf(left/HOLD,0.0,1.0),9),Color(tint,fade*0.9),3.0,true)
	if not grade.is_empty():
		var caption: String = grade[1]
		var w := lettering.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		_text(caption,Vector2(-w,31),18,tint,fade)
	board.draw_set_transform(Vector2.ZERO)

func _text(value: String, at: Vector2, points: int, tint: Color, fade: float) -> void:
	board.draw_string_outline(lettering,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,points,8,Color(0.10,0.04,0.09,fade))
	board.draw_string(lettering,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color(tint,fade))
