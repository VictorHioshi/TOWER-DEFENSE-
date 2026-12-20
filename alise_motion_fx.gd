extends Node2D
## Local world-space motion overlay. No ownership of input, camera or damage.
const ECHO_CAP := 6
const MARK_CAP := 7
const PARTICLE_CAP := 52
const ECHO_SPACING := 16.0
const ROSE := Color("#ff929d")
const GOLD := Color("#ffc06f")
const CRIMSON := Color("#bd2b47")
const DUST := Color("#b796aa")
const DASH_DUST := Color("#d3b294")
const SLASH_DARK := Color("#8f1439")
const SLASH_HOT := Color("#ff365e")
const CORE := Color("#ffe9be")
enum Cue { START, END, DODGE, DOUBLE_JUMP, LAND, DEATH, DASH_SLASH }

class Echo:
	var life := 0.0
	var duration := 0.19
	var transform := Transform2D.IDENTITY
	var texture: Texture2D
	var source := Rect2()
	var dest := Rect2()
	var tint := Color.WHITE

class Mark:
	var life := 0.0
	var duration := 0.2
	var position := Vector2.ZERO
	var direction := 1.0
	var power := 1.0
	var cue: int = Cue.START

class Dust:
	var life := 0.0
	var duration := 0.25
	var position := Vector2.ZERO
	var velocity := Vector2.ZERO
	var radius := 1.0
	var tint := DUST
	var shard := false

var _echoes: Array[Echo] = []
var _marks: Array[Mark] = []
var _dust: Array[Dust] = []
var _echo_cursor := 0
var _mark_cursor := 0
var _dust_cursor := 0
var _last_echo := Vector2.INF
var _slashed := false
var _seed := 0

func _ready() -> void:
	z_index = 0
	for i in range(ECHO_CAP):
		_echoes.append(Echo.new())
	for i in range(MARK_CAP):
		_marks.append(Mark.new())
	for i in range(PARTICLE_CAP):
		_dust.append(Dust.new())
	set_process(false)

func _wake() -> void:
	set_process(true)
	queue_redraw()

func dash_sample(world_from_rig: Transform2D, texture: Texture2D, source: Rect2, dest: Rect2, pose_index := -1) -> void:
	if not is_instance_valid(texture) or source.size.x <= 0.0 or source.size.y <= 0.0:
		return
	if pose_index >= 2 and not _slashed:
		_slashed = true
		_mark(world_from_rig.origin,signf(world_from_rig.x.x),Cue.DASH_SLASH,0.175,1.0)
	if _last_echo != Vector2.INF and _last_echo.distance_squared_to(world_from_rig.origin) < ECHO_SPACING * ECHO_SPACING:
		return
	_last_echo = world_from_rig.origin
	_echo(world_from_rig, texture, source, dest, ROSE, 0.185)

func _echo(world_from_rig: Transform2D, texture: Texture2D, source: Rect2, dest: Rect2, tint: Color, duration: float) -> void:
	if _echoes.is_empty():
		return
	var echo := _echoes[_echo_cursor]
	_echo_cursor = (_echo_cursor + 1) % ECHO_CAP
	echo.transform = global_transform.affine_inverse() * world_from_rig
	echo.texture = texture
	echo.source = source
	echo.dest = dest
	echo.tint = tint
	echo.duration = duration
	echo.life = duration
	_wake()

func dash_start(at: Vector2, direction: float) -> void:
	_last_echo = Vector2.INF
	_slashed = false
	_mark(at, direction, Cue.START, 0.19, 1.0)
	_burst(at + Vector2(0, 35), direction, 8, 93.0, 0.27, 1.0, false, DASH_DUST)

func dash_end(at: Vector2, direction: float) -> void:
	_last_echo = Vector2.INF
	_mark(at, direction, Cue.END, 0.22, 0.68)
	_burst(at + Vector2(0, 32), direction, 5, 78.0, 0.22, 0.65, false, DASH_DUST)

func dodge(at: Vector2, direction: float) -> void:
	_mark(at, direction, Cue.DODGE, 0.22, 1.0)
	_burst(at + Vector2(0, 39), direction, 8, 93.0, 0.27, 0.78, false)

func double_jump(at: Vector2, direction: float) -> void:
	_mark(at + Vector2(0, 35), direction, Cue.DOUBLE_JUMP, 0.31, 0.87)
	_burst(at + Vector2(0, 34), direction, 8, 105.0, 0.26, 0.69, true)

func land(feet: Vector2, strength: float = 1.0) -> void:
	var load := clampf(strength, 0.25, 1.2)
	_mark(feet, 1.0, Cue.LAND, 0.24, load)
	_burst(feet, 1.0, 6, 85.0, 0.27, load, false)
	_burst(feet, -1.0, 6, 85.0, 0.27, load, false)

func death(at: Vector2, direction: float) -> void:
	_mark(at, direction, Cue.DEATH, 0.39, 1.0)
	_burst(at, direction, 18, 137.0, 0.48, 1.0, true)

func death_echo(world_from_rig: Transform2D, texture: Texture2D, source: Rect2, dest: Rect2) -> void:
	_echo(world_from_rig, texture, source, dest, Color("#dc6888"), 0.36)

func _mark(at: Vector2, direction: float, cue: int, duration: float, power: float) -> void:
	if _marks.is_empty():
		return
	var mark := _marks[_mark_cursor]
	_mark_cursor = (_mark_cursor + 1) % MARK_CAP
	mark.position = to_local(at)
	mark.direction = -1.0 if direction < 0.0 else 1.0
	mark.cue = cue
	mark.duration = duration
	mark.life = duration
	mark.power = power
	_wake()

func _noise(index: int) -> float:
	return fposmod(sin(float(index) * 21.78345) * 964.312, 1.0)

func _burst(at: Vector2, direction: float, count: int, speed: float, duration: float, power: float, shard: bool, base_tint := DUST) -> void:
	if _dust.is_empty():
		return
	var origin := to_local(at)
	for i in range(count):
		_seed = (_seed + 1) % 16384
		var q := _noise(_seed)
		var k := _noise(_seed + 2063)
		var dust := _dust[_dust_cursor]
		_dust_cursor = (_dust_cursor + 1) % PARTICLE_CAP
		dust.position = origin + Vector2(lerpf(-8.0, 8.0, q), -k * 6.0)
		var lateral := (q - 0.45) * (1.75 if shard else 1.0)
		dust.velocity = Vector2((lateral - 0.53 * direction) * speed, -lerpf(28.0, speed, k)) * (0.66 + power * 0.34)
		dust.duration = duration * lerpf(0.6, 1.0, q)
		dust.life = dust.duration
		dust.radius = lerpf(1.6, 5.7, k) * power
		dust.tint = GOLD.lerp(CRIMSON, k * 0.76) if shard else base_tint
		dust.shard = shard
	_wake()

func _process(delta: float) -> void:
	var remaining := false
	for echo in _echoes:
		if echo.life > 0.0:
			echo.life = maxf(0, echo.life - delta)
			if echo.life <= 0.0:
				echo.texture = null
			else:
				remaining = true
	for mark in _marks:
		mark.life = maxf(0, mark.life - delta)
		remaining = remaining or mark.life > 0.0
	for dust in _dust:
		dust.life = maxf(0, dust.life - delta)
		remaining = remaining or dust.life > 0.0
	queue_redraw()
	if not remaining:
		set_process(false)

func _draw() -> void:
	for echo in _echoes:
		if echo.life <= 0.0 or echo.texture == null:
			continue
		var alpha := pow(echo.life / echo.duration, 1.6) * 0.37
		draw_set_transform_matrix(echo.transform)
		draw_texture_rect_region(echo.texture, echo.dest, echo.source, Color(echo.tint, alpha))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for mark in _marks:
		if mark.life > 0.0:
			_draw_mark(mark)
	for dust in _dust:
		if dust.life <= 0.0:
			continue
		var k := 1.0 - dust.life / dust.duration
		var t := dust.duration - dust.life
		var point := dust.position + dust.velocity * t + Vector2(0, (170.0 if dust.shard else 69.0) * t * t)
		var fade := pow(1.0 - k, 1.4)
		if dust.shard:
			var v := Vector2.from_angle(dust.velocity.angle() + 4.0 * t)
			var edge := v.orthogonal() * dust.radius * 0.51
			var reach := v * dust.radius * (1.7 - 0.5 * k)
			draw_colored_polygon(PackedVector2Array([point-reach, point+edge, point+reach, point-edge]), Color(dust.tint, fade*0.76))
		else:
			draw_circle(point, dust.radius * (1.0 + 1.7 * k), Color(dust.tint, fade * 0.27), true, -1.0, true)

func _draw_mark(mark: Mark) -> void:
	var t := 1.0 - mark.life / mark.duration
	var a := pow(1.0-t, 1.35) * mark.power
	var d := mark.direction
	var p := mark.position
	match mark.cue:
		Cue.START, Cue.END, Cue.DODGE:
			var length := lerpf(44.0, 93.0, t)
			var tint := GOLD if mark.cue == Cue.DODGE else ROSE
			for i in range(3):
				var s := float(i) - 1.0
				var from := p + Vector2(s * -13.0*d, 11.0 + s*12.0)
				draw_line(from, from + Vector2(-d*length*(1.0-absf(s)*0.25), s*6.0), Color(tint, a*0.70), 1.45, true)
			draw_line(p + Vector2(-18*d, 4), p + Vector2(23*d, 0), Color(CORE, a*a*0.62), 2.6, true)
		Cue.DASH_SLASH:
			# Separate from the keyed character, so echoes never repeat the arc.
			var radius := lerpf(40.0,59.0,t)
			var turn := lerpf(-0.25,0.29,t)
			var center := p + Vector2(-8.0*d*(0.65+t),3.0)
			draw_set_transform(center, -0.21*d, Vector2(d*1.39,0.78))
			var segments := [Vector2(3.38+turn,5.77+turn),Vector2(0.12+turn,1.98+turn)]
			for segment: Vector2 in segments:
				for j in 15:
					var u := float(j)/15.0
					var v := float(j+1)/15.0
					var p0 := Vector2.from_angle(lerpf(segment.x,segment.y,u))*radius
					var p1 := Vector2.from_angle(lerpf(segment.x,segment.y,v))*radius
					var taper := pow(sin(PI*(u+v)*0.5),0.9)
					draw_line(p0,p1,Color(SLASH_DARK,a*0.82),maxf(1.0,taper*9.0),true)
					draw_line(p0,p1,Color(SLASH_HOT,a*0.92),maxf(1.0,taper*5.6),true)
					if j > 3 and j < 11:
						draw_line(p0,p1,Color(ROSE,a*0.86),maxf(0.8,taper*1.7),true)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		Cue.DOUBLE_JUMP, Cue.LAND:
			var extent := lerpf(13.0, 60.0 if mark.cue == Cue.DOUBLE_JUMP else 47.0, t) * mark.power
			var tint := GOLD if mark.cue == Cue.DOUBLE_JUMP else DUST
			draw_set_transform(p, 0.0, Vector2(1.0, 0.27))
			draw_arc(Vector2.ZERO, extent, 0.0, TAU, 24, Color(tint, a*0.64), 1.9, true)
			draw_arc(Vector2.ZERO, extent*0.65, 0.0, TAU, 18, Color(CORE, a*0.42), 1.15, true)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		Cue.DEATH:
			var extent := lerpf(11.0, 57.0, t)
			draw_arc(p, extent, 0.21, PI*0.86, 13, Color(CRIMSON,a*0.75), 2.2, true)
			draw_arc(p, extent, PI*1.23, TAU*0.94, 13, Color(ROSE,a*0.62), 1.5, true)

func active_counts() -> Vector3i:
	var count := Vector3i.ZERO
	for item in _echoes:
		count.x += int(item.life > 0.0)
	for item in _marks:
		count.y += int(item.life > 0.0)
	for item in _dust:
		count.z += int(item.life > 0.0)
	return count
