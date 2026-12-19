extends Node2D
@onready var motor = get_node("../../Alise")
var finger := -1
var origin := Vector2(150,570)
var knob := Vector2(150,570)
const R := 76.0
const CROUCH_ENTER := 41.0
const CROUCH_EXIT := 29.0
const JUMP := Vector2(1160,535)
const SWITCH := Vector2(990,360)
const WEAPON_RECTS := [Rect2(30,65,175,58),Rect2(215,65,175,58),Rect2(400,65,175,58)]
var attack_finger := -1
func _process(_dt: float) -> void:
	if attack_finger >= 0:
		motor.touch_attack = true
	queue_redraw()
const ATTACK := Vector2(1160,360)
const DASH := Vector2(990,610)
func _ready() -> void:
	queue_redraw()
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			for i in range(3):
				if WEAPON_RECTS[i].has_point(event.position):
					motor.weapon = i
					motor.attack_left = 0.0
					return
			if event.position.distance_to(SWITCH) <= 65.0:
				motor.switch_weapon()
			elif event.position.distance_to(ATTACK) <= 70.0:
				attack_finger = event.index
				motor.touch_attack = true
			elif event.position.distance_to(JUMP) <= 76.0:
				motor.touch_jump = true
			elif event.position.distance_to(DASH) <= 72.0:
				motor.touch_dash = true
			elif event.position.x < 480.0 and event.position.y > 300.0 and finger == -1:
				finger = event.index
				origin = event.position
				knob = origin
				motor.touch_axis = 0.0
				motor.touch_crouch = false
		elif event.index == attack_finger:
			attack_finger = -1
		elif event.index == finger:
			finger = -1
			motor.touch_axis = 0.0
			motor.touch_crouch = false
			origin = Vector2(150,570)
			knob = origin
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == finger:
		var offset: Vector2 = (event.position-origin).limit_length(R)
		knob = origin + offset
		var threshold := CROUCH_EXIT if motor.touch_crouch else CROUCH_ENTER
		motor.touch_crouch = offset.y >= threshold and offset.y > absf(offset.x) * 1.1
		motor.touch_axis = clampf(offset.x/R,-1.0,1.0) if absf(offset.x)>10.0 else 0.0
		queue_redraw()
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(motor):
		finger = -1
		attack_finger = -1
		motor.touch_axis = 0.0
		motor.touch_crouch = false
		origin = Vector2(150,570)
		knob = origin
		queue_redraw()
func _draw() -> void:
	draw_circle(origin,R,Color(0.12,0.16,0.24,0.65))
	draw_arc(origin,R,0,TAU,64,Color(0.7,0.8,1.0,0.8),3,true)
	draw_circle(knob,30,Color(0.65,0.75,0.95,0.85))
	var font := ThemeDB.fallback_font
	var crouch_hint := "AGACHADA" if motor.is_crouching else "↓ AGACHAR"
	var hint_width := font.get_string_size(crouch_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(font, Vector2(origin.x - hint_width * 0.5, minf(origin.y + R + 23.0, 702.0)), crouch_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ffe0a8") if motor.is_crouching else Color("#cfddf1"))
	for i in range(3):
		var rect: Rect2 = WEAPON_RECTS[i]
		draw_rect(rect,Color(0.23,0.45,0.7,0.95) if motor.weapon == i else Color(0.12,0.16,0.24,0.9))
		draw_rect(rect,Color(0.8,0.9,1.0),false,2.0)
		var name_text: String = ["PISTOLAS","RIFLE","MAGNUM"][i]
		draw_string(font,rect.position+Vector2(12,36),name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color.WHITE)
	draw_string(font,Vector2(30,45),motor.WEAPON_NAMES[motor.weapon],HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color.WHITE)
	for item in [[JUMP,72.0,"SALTO"],[DASH,68.0,"DASH"],[ATTACK,65.0,"ATAQUE"],[SWITCH,60.0,"ARMA"]]:
		var pos: Vector2 = item[0]
		var radius: float = item[1]
		var label: String = item[2]
		draw_circle(pos,radius,Color(0.15,0.23,0.4,0.85))
		draw_arc(pos,radius,0,TAU,64,Color(0.7,0.85,1.0),3,true)
		var size := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,24)
		draw_string(font,pos+Vector2(-size.x/2,8),label,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color.WHITE)
