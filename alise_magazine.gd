extends Node2D
## Ammunition with an active reload. A tap inside the bright window finishes the
## reload at once and empowers the next magazine; holding fire just waits.
## Off by default, the campaign turns it on: fixtures keep endless fire.
signal reloaded(perfect: bool)
const CAPACITY := [16, 32, 7]
const RELOAD := [0.90, 1.15, 1.25]
const WINDOW := Vector2(0.46, 0.70)
const PERFECT_DAMAGE := 1.25
const IDLE_REFILL := 1.6
var enabled := false
var rounds: Array[int] = [16, 32, 7]
var reload_left := 0.0
var empowered := false
var missed := false
var rest := 0.0
var glow := 0.0
var _slot := 0

func _ready() -> void:
	z_index = 24

func unlimited() -> bool:
	var kit: Node = get_parent().crimson_skills
	return not enabled or (is_instance_valid(kit) and kit.burst_left > 0.0)

func can_fire() -> bool:
	return unlimited() or (reload_left <= 0.0 and rounds[_slot] > 0)

func progress() -> float:
	return clampf(1.0-reload_left/RELOAD[_slot],0.0,1.0)

func spend() -> float:
	rest = 0.0
	if unlimited():
		return 1.0
	rounds[_slot] -= 1
	if rounds[_slot] <= 0:
		_begin()
	queue_redraw()
	return PERFECT_DAMAGE if empowered else 1.0

func _begin() -> void:
	reload_left = RELOAD[_slot]
	missed = false

func fill(perfect := false) -> void:
	rounds[_slot] = CAPACITY[_slot]
	reload_left = 0.0
	empowered = perfect
	missed = false
	glow = 1.0
	queue_redraw()
	reloaded.emit(perfect)

## Returns true when the tap was used by the reload instead of a shot.
func tap() -> bool:
	if unlimited() or reload_left <= 0.0 or missed:
		return false
	var at := progress()
	if at >= WINDOW.x and at <= WINDOW.y:
		fill(true)
		get_parent().combat_sound.cue(5)
		return true
	# The first moments belong to a player still mashing the last shot.
	if at > 0.22:
		missed = true
	return true

func step(delta: float, weapon: int) -> void:
	if weapon != _slot:
		_slot = weapon
		reload_left = 0.0
		empowered = false
		if rounds[_slot] <= 0:
			_begin()
		queue_redraw()
	glow = maxf(0.0,glow-delta*2.6)
	if not enabled:
		return
	rest += delta
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			fill(false)
		queue_redraw()
	elif rest > IDLE_REFILL and rounds[_slot] < CAPACITY[_slot]:
		rest = 0.0
		_begin()
	elif glow > 0.0:
		queue_redraw()

func _draw() -> void:
	if not enabled:
		return
	const WIDE := 74.0
	var corner := Vector2(-WIDE*0.5,65.0)
	draw_rect(Rect2(corner-Vector2(1.5,1.5),Vector2(WIDE+3.0,7.0)),Color("#151121",0.85))
	if reload_left > 0.0:
		draw_rect(Rect2(corner+Vector2(WIDE*WINDOW.x,-1.0),Vector2(WIDE*(WINDOW.y-WINDOW.x),6.0)),Color("#ff5a55",0.35) if missed else Color("#ffd37a"))
		var at := corner.x+WIDE*progress()
		draw_line(Vector2(at,corner.y-3.5),Vector2(at,corner.y+7.5),Color.WHITE,2.0)
		return
	var part := float(rounds[_slot])/float(CAPACITY[_slot])
	var tint := Color("#ffd37a") if empowered else Color("#e9dccb")
	if part <= 0.25:
		tint = Color("#ff6a5c")
	draw_rect(Rect2(corner,Vector2(WIDE*part,4.0)),tint.lerp(Color.WHITE,glow))
	for i in range(1,mini(CAPACITY[_slot],16)):
		var x := corner.x+WIDE*float(i)/float(mini(CAPACITY[_slot],16))
		draw_line(Vector2(x,corner.y),Vector2(x,corner.y+4.0),Color("#151121"),0.8)
