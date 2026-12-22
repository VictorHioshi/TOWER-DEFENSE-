extends Node2D
## Presentation only: damage and cooldowns live in CrimsonSkills.
const DORSAL_ART := preload("res://crimson_dorsal_art.gd")
const Magitech := preload("res://alise_hand_weapon.gd")
const CANNONS := Magitech.TEXTURES
const SUPPORT_MUZZLE_FRACTIONS := [Vector2(29.0/31.0,9.0/19.0),Vector2(53.0/55.0,12.0/25.0),Vector2(36.0/38.0,12.0/24.0)]
const BURN_MARK: Texture2D = preload("res://assets/crimson/burn_mark.svg")
const EMBER := Color("#e72942")
const ORANGE := Color("#ff862c")
const GOLD := Color("#ffd274")
const CORE := Color("#fff0ca")
const ASH := Color("#82586b")
const GLASS := Color("#ffc4a9")
const CRIMSON_INK := Color("#24091c")
const CRIMSON_EDGE := Color("#ff3964")
const ROSE := Color("#ff80ac")
const ROSE_CORE := Color("#fff1f8")
const MAX_PARTICLES := 144
const MAX_MOTIFS := 15
const BURST_RELEASE := 0.22
const EMBER_CONTACT := 0.34
const EMBER_BEAT := 0.17
const EMBER_LANES: Array[float] = [-46.0,31.0,-18.0,52.0]
const DASH_WAKE_LIMIT := 8
const DASH_WAKE_LIFE := 0.29
enum Ink { SPARK, CINDER, SHARD, SMOKE, CASING }
class Particle:
	var at := Vector2.ZERO
	var velocity := Vector2.ZERO
	var gravity := 0.0
	var age := 0.0
	var life := 0.25
	var radius := 1.0
	var angle := 0.0
	var spin := 0.0
	var ink := Ink.SPARK
	var tint := Color.WHITE
const DURATIONS := {
	&"reticula": 1.0, &"reticula_tiro": 0.24, &"ascuas": 1.30,
	&"recarga": 0.82, &"recarga_tiro": 0.16, &"recarga_humo": 0.54, &"danza": 0.68, &"ejecucion": 0.89,
	&"escudo": 0.60, &"escudo_impact": 0.36, &"burst": 1.10,
	&"marca_impacto": 0.36, &"danza_giro": 0.29, &"contra": 0.40, &"rafaga": 0.51, &"embestida": 0.52, &"embestida_contact": 0.24, &"canon_tiro": 0.16
}
# Each palette separates the familiar three forms without a broad screen tint.
const CANNON_IGNITION_COLORS := [Color("#ffad65"), Color("#fff1a0"), Color("#ff643f")]
const CANNON_FLASH_TAIL := [0.085, 0.113, 0.150]
var ticks := 0.0
var last_position := Vector2.ZERO
var motifs: Array[Dictionary] = []
var particles: Array[Particle] = []
var particle_pool: Array[Particle] = []
var _cannon_fire_indices := PackedInt32Array()
var _cannon_fire_points := PackedVector2Array()
var _cannon_fire_colors := PackedColorArray()
var _collect_cannon_fire := false
var previous_shield := 0.0
var infernal_active := false
var infernal_embers := 0.0
var hover_lift := 0.0
var dorsal_ink := 0.0
var dorsal_tip := Vector2.INF
var dorsal_facing := 1.0

var air_flame := 0.0
var cast_serial := 0
var ambient_age := 0.0
var dash_sample := Vector2.INF
var dash_wake: Array[Dictionary] = []
var wake_sample := Vector2.INF
var skill_dash := false
var had_ink := false
var entry := 0.0
var cannon_beat := -1.0
var warning_floor := Rect2()
var cannon_generation := 0
var drawn_cannon_form := -1
var morph_age := 1.0
const MORPH_TIME := 0.18
const CANNON_KICK := 0.115
@onready var player: Node2D = $"../Alise"
@onready var skills: Node = $"../Alise/CrimsonSkills"
@onready var rig: Node2D = $"../Alise/Rig"
@onready var golem: Node2D = $"../Golem"
@onready var render_profile: Node = get_node_or_null("/root/VFXManager")

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# No RefCounted allocations in the simultaneous ignition beat.
	for i in MAX_PARTICLES:
		particle_pool.append(Particle.new())
	z_index = 2
	last_position = player.global_position
	var dorsal := DORSAL_ART.new()
	dorsal.name = "DorsalCannon"
	add_child(dorsal)
	dorsal.setup(player,skills)
	skills.ability_fx.connect(_effect)
	skills.cannon_volley.connect(_cannon_volley)
	skills.cannon_hit.connect(_cannon_contact)
	skills.rush_contact.connect(_rush_contact)
	skills.shield_guarded.connect(_shield_guarded)
	skills.infernal_shot.connect(_infernal_shot)
	skills.reticle_round.connect(_reticle_round)

func _cannon_volley(first: Vector2, second: Vector2, direction: float) -> void:
	cannon_beat = ticks
	if skills.dorsal_held and skills.dorsal_channel_active() and skills.dorsal_gesture_age() > 0.10:
		return # One unbroken visual ray, not discrete muzzle-flash pulses.
	_effect(&"canon_tiro",first,second,direction)

func _cannon_contact(at: Vector2, direction: float) -> void:
	cast_serial += 1
	_emit(to_local(at), 4, cast_serial, Ink.CINDER, GOLD, Vector2(-direction,-0.24), 0.68, 86.0, 0.22)
	queue_redraw()

func _rush_contact(at: Vector2, direction: float) -> void:
	_effect(&"embestida_contact",at,at,direction)
	_emit(to_local(at),8,cast_serial,Ink.SHARD,GOLD,Vector2(direction,-0.38),1.15,160.0,0.25)

func _shield_guarded(at: Vector2, direction: float) -> void:
	previous_shield = 0.0
	var side := -1.0 if direction < 0.0 else 1.0
	_effect(&"escudo_impact",at,at,side)

func _reticle_round(muzzle: Vector2, impact: Vector2, direction: float, index: int, hit: bool) -> void:
	_effect(&"reticula_tiro",muzzle,impact,direction)
	var beat: Dictionary = motifs.back()
	beat.index = index
	beat.hit = hit
	var ender := index == 3
	_emit(to_local(muzzle),6 if ender else 4,cast_serial,Ink.SPARK,EMBER,Vector2(direction,-0.04),0.46,
		235.0 if ender else 173.0,0.25)
	if hit:
		_emit(to_local(impact),12 if ender else 6,cast_serial+9,Ink.SHARD,GOLD,Vector2(-direction,-0.24),1.65,
			211.0 if ender else 139.0,0.34)
	for mark in motifs:
		if mark.id == &"reticula":
			mark.to = to_local(impact)
			mark.last_shot = index

func _infernal_shot(muzzle: Vector2, direction: float, weapon: int) -> void:
	_effect(&"recarga_tiro",muzzle,muzzle,direction)
	motifs.back().weapon = clampi(weapon,0,2)
	var at := to_local(muzzle)
	var force: float = [168.0,225.0,263.0][clampi(weapon,0,2)]
	_emit(at,5,cast_serial,Ink.SPARK,EMBER,Vector2(direction,-0.12),0.49,force,0.27)
	_emit(at+Vector2(-19.0*direction,1.0),1,cast_serial+9,Ink.CASING,GOLD,
		Vector2(-direction,-0.95),0.14,113.0,0.55)

func _update_infernal(dt: float) -> void:
	var on: bool = skills.reload_left > 0.0
	var at := to_global(_reload_chamber(to_local(last_position), player.facing))
	if infernal_active and not on:
		_effect(&"recarga_humo",at,at,player.facing)
	infernal_active = on
	if not on:
		infernal_embers = 0.0
		return
	infernal_embers += dt
	if infernal_embers >= 0.09:
		infernal_embers = fmod(infernal_embers,0.09)
		cast_serial += 1
		_emit(to_local(at),2,cast_serial,Ink.CINDER,EMBER,Vector2(-player.facing*0.27,-1.0),0.42,64.0,0.39)

func cannon_kick() -> float:
	if cannon_beat < 0.0:
		return 0.0
	return 1.0-smoothstep(0.0,CANNON_KICK,ticks-cannon_beat)

func _effect(id: StringName, origin: Vector2, target: Vector2, direction: float) -> void:
	if not DURATIONS.has(id):
		return
	if motifs.size() >= MAX_MOTIFS:
		motifs.pop_front()
	cast_serial += 1
	var a := to_local(origin)
	var b := to_local(target)
	motifs.append({"id":id,"time":0.0,"life":DURATIONS[id],"from":a,"to":b,"dir":direction,"seed":cast_serial,"active_pulses":0})
	match id:
		&"reticula":
			# Charge embers stay near Alise, never at an unconfirmed target.
			motifs.back().last_shot = -1
			_emit(a,12,cast_serial,Ink.CINDER,EMBER,Vector2(direction,-0.57),1.32,71.0,0.31)
		&"ascuas":
			motifs.back().floor = to_local(skills.ascuas_floor)
		&"recarga":
			_emit(_reload_chamber(a, direction), 6, cast_serial, Ink.SHARD, GOLD, Vector2(-direction, -0.4), 0.69, 70.0, 0.42)
		&"recarga_humo":
			_emit(a,8,cast_serial,Ink.SMOKE,ASH,Vector2.UP,0.69,65.0,0.54)
		&"danza":
			_emit(a, 20, cast_serial, Ink.SPARK, ORANGE, Vector2.RIGHT, PI, 200.0, 0.46)
		&"escudo":
			# The shell can absorb a hit in the same physics tick it opens.
			previous_shield = skills.shield_left
			_emit(a + Vector2(0, -18-hover_lift), 9, cast_serial, Ink.CINDER, GLASS, Vector2.UP, 1.1, 100.0, 0.56)
		&"escudo_impact":
			_emit(b, 14, cast_serial, Ink.SHARD, GLASS, Vector2(direction, -0.29), 0.85, 181.0, 0.53)
		&"burst":
			_emit(a + Vector2(17 * direction, -25), 8, cast_serial, Ink.CINDER, GOLD, Vector2.UP, 1.32, 54.0, 0.46)
		&"rafaga":
			var starts: PackedVector2Array = skills.rafaga_nozzles
			var locked := PackedVector2Array()
			cannon_beat = ticks
			for i in range(starts.size()):
				var barrel := to_local(starts[i])
				locked.append(barrel)
				_emit(barrel,10,cast_serial+i*13,Ink.SPARK,GOLD,Vector2(direction,-0.02),0.49,304.0,0.37)
				_emit(barrel,3,cast_serial+i*19,Ink.SMOKE,ASH,Vector2(direction,-0.66),0.44,84.0,0.34)
			motifs.back().muzzles = locked
			motifs.back().form = skills.cannon_form()
		&"canon_tiro":
			var form: int = skills.cannon_form()
			motifs.back().form = form
			for i in range(2):
				var at := a if i == 0 else b
				var spread: float = [0.54,0.19,0.77][form]
				var speed: float = [175.0,238.0,197.0][form]
				_emit(at,4 if form<2 else 5,cast_serial+i*11,Ink.SPARK,CANNON_IGNITION_COLORS[form],
					Vector2(direction,0.11),spread,speed,0.22)
				_emit(at,2,cast_serial+i*17,Ink.SMOKE,ASH,Vector2(direction,-0.54),0.42,73.0,0.23)
		&"embestida":
			skill_dash = true
			motifs.back().to = a
			dash_sample = Vector2.INF
			_emit(a + Vector2(0, 33), 11, cast_serial, Ink.SMOKE, EMBER, Vector2(-direction, -0.30), 0.85, 122.0, 0.52)
	queue_redraw()

func _process(dt: float) -> void:
	ticks += dt
	var paused: bool = is_instance_valid(player.combat_fx) and player.combat_fx.is_hitstopped()
	var step: float = 0.0 if paused else dt
	if step > 0.0:
		for i in range(particles.size() - 1, -1, -1):
			particles[i].age += step
			if particles[i].age >= particles[i].life:
				particle_pool.append(particles[i])
				particles.remove_at(i)
	for i in range(motifs.size() - 1, -1, -1):
		var fx := motifs[i]
		fx.time += step
		_pulses(fx)
		if fx.time >= fx.life:
			motifs.remove_at(i)
	var lift: Variant = rig.get("burst_hover_offset")
	hover_lift = float(lift) if lift != null and player.state != &"dash" else 0.0
	var shield: float = skills.shield_left
	previous_shield = shield
	var active: bool = skills.burst_left > 0.0
	var channel: bool = skills.dorsal_channel_active()
	if channel:
		var end: Vector2 = skills.dorsal_contact
		if end.is_finite():
			var next_dir: float = skills.dorsal_direction
			if not dorsal_tip.is_finite() or dorsal_ink < 0.01 or next_dir != dorsal_facing:
				dorsal_tip = end
			else:
				dorsal_tip = dorsal_tip.lerp(end,1.0-exp(-dt*31.0))
			dorsal_facing = next_dir
	dorsal_ink = move_toward(dorsal_ink,1.0 if channel and dorsal_tip.is_finite() else 0.0,dt*(24.0 if channel else 19.0))

	# Preserve one continuous air effect through both jumps and aerial
	# fire; only the drawn feet/ring care about the ground.
	var in_air: bool = active and rig.burst_airborne()
	if in_air:
		air_flame = move_toward(maxf(air_flame, 0.64), 1.0, step * 14.0)
	else:
		air_flame = move_toward(air_flame, 0.0, step * 10.0)
	_update_cannon_form(active, step)
	var released := active
	for fx in motifs:
		if fx.id == &"burst" and fx.time < BURST_RELEASE:
			released = false
			break
	entry = move_toward(entry, 1.0 if released else 0.0, dt * (4.5 if released else 7.0))
	if is_instance_valid(player):
		last_position = player.global_position
	_update_infernal(step)
	if released and step > 0.0:
		ambient_age += step
		if ambient_age >= 0.11:
			ambient_age = fmod(ambient_age, 0.11)
			var dir: float = rig.visual_facing if in_air else player.facing
			var at := to_local(last_position) + (Vector2(-20.0 * dir, -10.0-hover_lift) if in_air else Vector2(-dir * 9.0, 42.0))
			_emit(at, 2, int(ticks * 60.0), Ink.CINDER, GOLD, Vector2(-dir * 0.3, -1), 0.72, 84.0, 0.63)
	else:
		ambient_age = 0.0
	if not paused and player.state == &"dash":
		for fx in motifs:
			if skill_dash and fx.id == &"embestida" and fx.time < 0.25:
				fx.to = to_local(last_position)
				var dash_lift: float = maxf(0.0, float(rig.get("burst_hover_offset")))
				fx.lift = dash_lift
				var here := to_local(last_position) + Vector2(0, 33)
				if dash_sample == Vector2.INF or here.distance_squared_to(dash_sample) >= 23.0 * 23.0:
					dash_sample = here
					_emit(here - Vector2(0.0, dash_lift), 3, int(ticks * 60), Ink.CINDER, ORANGE,
						Vector2(-player.facing, -0.28), 0.53, 146.0, 0.51)
				break
	_update_dash_wake(step, active)
	var active_ink: bool = infernal_active or not dash_wake.is_empty() or not particles.is_empty() or not motifs.is_empty() or entry > 0.0 or shield > 0.0 or not skills.burn_targets.is_empty() or skills.scorch_left > 0.0 or skills.mark_left > 0.0
	if active_ink or had_ink:
		queue_redraw()
	had_ink = active_ink

func _update_dash_wake(step: float, active: bool) -> void:
	if step <= 0.0:
		return
	for i in range(dash_wake.size()-1,-1,-1):
		dash_wake[i].age += step
		if dash_wake[i].age >= DASH_WAKE_LIFE:
			dash_wake.remove_at(i)
	if not active or player.state != &"dash" or skill_dash:
		wake_sample = Vector2.INF
		if player.dash_left <= 0.0:
			skill_dash = false
		return
	var at := last_position
	if wake_sample != Vector2.INF and wake_sample.distance_squared_to(at) < 31.0 * 31.0:
		return
	var dir: float = player.facing
	var echo: Dictionary = {}
	if rig.has_method("burst_dash_echo"):
		echo = rig.call("burst_dash_echo")
	if dash_wake.size() >= DASH_WAKE_LIMIT:
		dash_wake.pop_front()
	var sample_lift: Variant = rig.get("burst_hover_offset")
	var lift := float(sample_lift) if sample_lift != null else 0.0
	dash_wake.append({"at":at, "age":0.0, "dir":dir, "pose":rig.global_transform, "echo":echo, "lift":lift})
	wake_sample = at
	_emit(to_local(at) + Vector2(-32.0*dir, 5.0-lift), 3, int(ticks * 60.0), Ink.CINDER,
		GOLD, Vector2(-dir,-0.24), 0.62, 173.0, 0.43)

func _dash_comet() -> void:
	# Samples stay where the player was rather than following the camera or a
	# new facing direction; the tails curl out behind their recorded dash.
	for fx in dash_wake:
		var u: float = fx.age / DASH_WAKE_LIFE
		var fade := 1.0-smoothstep(0.0,1.0,u)
		var d: float = fx.dir
		var head := to_local(fx.at) + Vector2((-29.0-u*28.0)*d,-10.0-u*4.0-float(fx.lift))
		var length := lerpf(132.0,209.0,u)
		for i in range(3):
			var f := float(i)
			var tip := head + Vector2((-f*10.0)*d, (f-1.0)*17.0)
			var l := length * (1.0-f*0.14)
			var sweep := (-1.0 if i == 0 else 1.0) * (5.0+f*10.0+u*21.0)
			var w := (10.0-f*1.9)*fade
			if w < 0.1:
				continue
			var spine := PackedVector2Array([tip, tip+Vector2(-l*0.21*d,sweep*0.12),
				tip+Vector2(-l*0.53*d,sweep*0.67),tip+Vector2(-l*0.81*d,sweep*0.83),
				tip+Vector2(-l*d,sweep*1.42)])
			var trim := _floor_decor(spine[3],38.0) if i==2 else 1.0
			draw_polyline(spine,Color(EMBER,fade*0.21*trim),w*3.1,true)
			draw_polyline(spine,Color(ORANGE,fade*0.34*trim),w*1.65,true)
			if u < 0.59:
				draw_polyline(spine,Color(GOLD,fade*0.68),maxf(1.0,w*0.39),true)
				draw_polyline(PackedVector2Array([spine[0],spine[1],spine[2]]),Color(CORE,fade*0.66),maxf(0.7,w*0.16),true)
		var echo: Dictionary = fx.echo
		# Wait for separation from the live body before showing the echo.
		var separation: float = last_position.distance_squared_to(fx.at)
		if u > 0.15 and u < 0.77 and separation > 36.0*36.0 and not echo.is_empty():
			var pose: Transform2D = global_transform.affine_inverse()*fx.pose
			draw_set_transform_matrix(pose)
			draw_texture_rect_region(echo.texture, echo.dest, echo.source, Color(1.0,0.46,0.36, fade*0.26))
			draw_set_transform(Vector2.ZERO)

func _pulses(fx: Dictionary) -> void:
	var beat: int = fx.active_pulses
	var at: Vector2 = fx.to
	var seed: int = fx.seed
	if fx.id == &"ascuas":
		while beat < EMBER_LANES.size() and fx.time >= EMBER_CONTACT + beat * EMBER_BEAT:
			var x: float = EMBER_LANES[beat]
			var ground := at + Vector2(x, -3)
			_emit(ground, 12, seed + beat * 9, Ink.CINDER, ORANGE, Vector2.UP, 1.23, 134.0, 0.53)
			_emit(ground, 5, seed + beat * 9 + 4, Ink.SMOKE, ASH, Vector2.UP, 0.9, 59.0, 0.55)
			beat += 1
	elif fx.id == &"ejecucion" and beat == 0 and fx.time >= 0.25:
		var ground := Vector2(at.x, _floor_y(at.y + 48.0) - 2.0)
		_emit(ground, 21, seed, Ink.SHARD, ORANGE, Vector2.UP, 1.0, 240.0, 0.70)
		_emit(ground, 9, seed + 5, Ink.SMOKE, ASH, Vector2.UP, 1.2, 75.0, 0.71)
		beat = 1
	elif fx.id == &"burst" and beat == 0 and fx.time >= BURST_RELEASE:
		var here := to_local(player.global_position)
		_emit(here + Vector2(0, 41), 23, seed, Ink.CINDER, GOLD, Vector2.UP, 1.08, 250.0, 0.80)
		_emit(here + Vector2(0, -27), 16, seed + 3, Ink.SHARD, EMBER, Vector2.UP, 2.0, 180.0, 0.52)
		beat = 1
	fx.active_pulses = beat

func _floor_y(fallback: float) -> float:
	var boss := get_tree().get_first_node_in_group(&"training_boss") as Node2D
	return to_local(boss.global_position).y if is_instance_valid(boss) else fallback

func _variation(i: int, seed: int) -> float:
	return fposmod(sin(float(i * 73 + seed * 19) * 0.33371) * 345.936, 1.0)

func _emit(at: Vector2, count: int, seed: int, ink: int, tint: Color, axis: Vector2, spread: float, speed: float, life: float) -> void:
	if count <= 0:
		return
	var detail: float = render_profile.decorative_scale() if is_instance_valid(render_profile) else 1.0
	count = maxi(1,roundi(float(count)*detail))
	var cap := maxi(24,roundi(float(MAX_PARTICLES)*detail))
	while particles.size() > cap:
		particle_pool.append(particles.pop_front())
	var aim := axis.angle()
	for i in range(count):
		var particle: Particle
		if particles.size() >= cap:
			particle = particles.pop_front()
		elif not particle_pool.is_empty():
			particle = particle_pool.pop_back()
		else:
			# Only reachable if a debug tool clears the active array directly.
			particle = Particle.new()
		particle.age = 0.0
		var q := _variation(i, seed)
		var w := _variation(i + 33, seed + 13)
		var angle := aim + lerpf(-spread, spread, (i + q) / float(count))
		particle.at = at + Vector2(q * 12.0 - 6.0, w * 9.0 - 5.0)
		particle.velocity = Vector2.from_angle(angle) * lerpf(speed * 0.35, speed, w)
		particle.gravity = 270.0 if ink == Ink.SHARD or ink == Ink.CASING else (108.0 if ink == Ink.CINDER else 28.0)
		particle.life = life * lerpf(0.62, 1.0, q)
		particle.radius = lerpf(2.0, 4.9, w) if ink == Ink.SMOKE else lerpf(0.7, 2.8, q)
		particle.angle = angle
		particle.spin = lerpf(-9.0, 9.0, q)
		particle.tint = tint.lerp(GOLD, w * 0.45) if ink != Ink.SMOKE else tint
		particle.ink = ink
		particles.append(particle)

func _particle_ink() -> void:
	for p in particles:
		var u := p.age / p.life
		var fade := 1.0 - smoothstep(0.19, 1.0, u)
		var at := p.at + p.velocity * p.age * (1.0 - 0.26 * u) + Vector2(0, p.gravity * p.age * p.age * 0.5)
		var r := p.radius
		match p.ink:
			Ink.SPARK:
				var axis := p.velocity.normalized()
				draw_line(at - axis * r * (3.0 + 6.0 * fade), at, Color(p.tint, fade * 0.72), maxf(0.8, r * fade), true)
				if fade > 0.58:
					draw_circle(at, r * 0.55, Color(CORE, fade * 0.84), true, -1, true)
			Ink.CINDER:
				var strength := fade * 0.94
				var burn := p.tint.lerp(EMBER, clampf(u*0.62, 0.0, 1.0))
				draw_circle(at, r * (1.0 + u * 0.45), Color(burn, strength * 0.28), true, -1, true)
				draw_circle(at, maxf(0.5, r * fade * 0.56), Color(CORE.lerp(burn, u), strength), true, -1, true)
			Ink.SHARD:
				var axis := Vector2.from_angle(p.angle + p.age * p.spin) * (r * 2.6)
				var side := axis.orthogonal() * 0.32
				draw_colored_polygon(PackedVector2Array([at-axis, at+side, at+axis*0.7, at-side]), Color(p.tint, fade * 0.87))
				if fade > 0.63:
					draw_line(at-axis*0.16, at+axis*0.7, Color(CORE, fade * 0.62), 0.85, true)
			Ink.CASING:
				var long_axis := Vector2.from_angle(p.angle+p.age*17.0)*4.1
				var short_axis := long_axis.orthogonal()*0.34
				draw_colored_polygon(PackedVector2Array([at-long_axis-short_axis,at+long_axis-short_axis,
					at+long_axis+short_axis,at-long_axis+short_axis]),Color(ORANGE,fade*0.92))
				draw_line(at-long_axis*0.28+short_axis,at+long_axis+short_axis,Color(CORE,fade*0.76),1.0,true)
			Ink.SMOKE:
				var smoke_radius := r * (1.2 + u * 2.5)
				draw_circle(at, smoke_radius, Color(p.tint, fade * 0.14 * _floor_decor(at, smoke_radius)), true, -1, true)

func aura_line(points: PackedVector2Array, tint: Color, opacity: float, width: float) -> void:
	draw_polyline(points, Color(tint, opacity * 0.20), width * 3.0, true)
	draw_polyline(points, Color(tint, opacity), width, true)

func arc(at: Vector2, radius: float, a: float, b: float, tint: Color, opacity: float, width: float) -> void:
	if opacity <= 0.001:
		return
	# Short decorative segments do not need a complete circle's tessellation.
	var segments := clampi(ceili(absf(b-a)*radius*0.21), 7, 40)
	draw_arc(at,maxf(radius,1.0),a,b,segments,Color(tint,opacity),width,true)

func ray(a: Vector2,b: Vector2,gain: float,width: float,tint: Color=ORANGE) -> void:
	if gain <= 0.001:
		return
	draw_line(a,b,Color(EMBER,gain * 0.27),width * 3.4,true)
	draw_line(a,b,Color(tint,gain * 0.80),width * 1.6,true)
	draw_line(a,b,Color(CORE,gain),width * 0.45,true)

func burst_at(at: Vector2,d: float) -> void:
	if entry <= 0.0:
		if skills.burst_left > 0.0 and cannon_kick() > 0.0:
			_draw_cannons(d)
		return
	var feet := at + Vector2(0,44)
	var moving: float = absf(player.velocity.x) / 390.0
	var speed := clampf(moving,0.0,1.75)
	var body_dir: float = rig.visual_facing if air_flame > 0.0 else d
	var hair := at+Vector2(-18*body_dir,-27-hover_lift)
	var suspension := smoothstep(0.0,16.0,hover_lift)
	if suspension > 0.0 and player.is_on_floor():
		draw_set_transform(feet + Vector2(0,2),0.0,Vector2(1.0,0.19))
		draw_circle(Vector2.ZERO,36.0+suspension*6.0,Color(0.10,0.035,0.08,suspension*entry*0.56),true,-1,true)
		draw_circle(Vector2.ZERO,28.0,Color(EMBER,suspension*entry*0.15),true,-1,true)
		draw_set_transform(Vector2.ZERO)
		for i in range(5):
			var u := fposmod(ticks*1.5 + float(i)*0.2,1.0)
			var spark := feet + Vector2(sin(ticks*2.0+i*2.2)*22.0, -6.0-u*(hover_lift+9.0))
			draw_circle(spark,1.45,Color(GOLD,suspension*entry*sin(u*PI)*0.68),true,-1,true)
	# Flames are attached to the hem, not an outline or floating strips.
	var hot := entry * (1.0-air_flame*0.88)
	if hot > 0.02:
		for i in range(3):
			var f := float(i)
			var u := fposmod(ticks * (2.45 + f*0.26) + f*0.34,1.0)
			var rise := sin(u*PI)
			var root := at + Vector2((-11.0-f*6.3)*body_dir,24.0-f*4.0-hover_lift)
			var flicker := sin(ticks*10.2+f*2.2)
			var height := (27.0+f*6.0)*rise
			var lean := (-15.0-f*6.0-speed*13.0)*body_dir
			var width := (8.0-f*0.9)*rise
			_burst_flame_tongue(root,height,lean,flicker,width,Color(EMBER,hot*rise*0.9))
			_burst_flame_tongue(root,height*0.78,lean*0.69,flicker,width*0.64,Color(ORANGE,hot*rise*0.94))
			_burst_flame_tongue(root,height*0.46,lean*0.44,flicker,width*0.28,Color(GOLD,hot*rise*0.90))
	if air_flame > 0.001:
		_draw_air_flames(at, body_dir, speed, entry * air_flame)
	# The planted ring never travels up with her. It comes back as the
	# cape fire settles after landing. A floor-height dash keeps its ring.
	var dash_near_ground: bool = player.state == &"dash" and absf(_floor_y(feet.y + 50.0) - feet.y) < 24.0
	if player.is_on_floor() or dash_near_ground:
		var floor_gain := entry * (1.0-air_flame) * _floor_decor(feet,56.0)
		draw_set_transform(feet,0.0,Vector2(1.0,0.29))
		arc(Vector2.ZERO,49,0,TAU,EMBER,floor_gain*0.44,5)
		arc(Vector2.ZERO,50,ticks*5,ticks*5+1.9,GOLD,floor_gain*0.76,2.8)
		arc(Vector2.ZERO,56,ticks*5+PI,ticks*5+PI+1.2,ORANGE,floor_gain*0.57,2.2)
		draw_set_transform(Vector2.ZERO)
	var motes := 6 if is_instance_valid(render_profile) and render_profile.mobile_render_level >= 2 else 11
	for i in range(motes):
		var u := fposmod(ticks * (0.75+float(i%4)*0.1) + float(i)*0.147,1.0)
		var px := feet + Vector2(sin(float(i)*3.1+ticks*2.0)*46.0 - speed*u*26.0*body_dir,-u*118.0)
		draw_circle(px,1.3+float(i%3)*0.42,Color(GOLD,entry*sin(u*PI)*0.82),true,-1,true)
	if suspension > 0.0 and air_flame < 0.65:
		var orbit_at := feet + Vector2(0.0, -18.0-hover_lift*0.57)
		var age: float = skills.dorsal_shot_age
		var pulse := 1.0-smoothstep(0.035,0.20,age)
		var visible_ink := entry*suspension*(1.0-air_flame)*_floor_decor(feet,56.0)
		_draw_burst_orbit(orbit_at, body_dir, visible_ink, pulse)
	_draw_cannons(d)

func _burst_flame_tongue(root: Vector2, height: float, lean: float, flicker: float, width: float, ink: Color) -> void:
	if height < 1.5 or width < 0.5 or ink.a < 0.02:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(9):
		var u := float(i)/8.0
		var edge := width * lerpf(0.64,1.0,sin(u*PI)) * pow(1.0-u,0.82)
		var sx := lean * u * u + sin(TAU*u) * flicker * u * width * 0.85
		var middle := root + Vector2(sx,-height*u)
		left.append(middle-Vector2(edge,0))
		if i < 8:
			right.append(middle+Vector2(edge,0))
	right.reverse()
	left.append_array(right)
	draw_colored_polygon(left,ink)

func _draw_burst_orbit(center: Vector2, d: float, ink: float, pulse: float) -> void:
	if ink < 0.015:
		return
	# Three tapered gold/carmine ribbons, kept below the hand and face.
	# Each is a single bounded strip (no emitters, lighting pass or glow buffer).
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var tris := PackedInt32Array()
	var ribbons := 2 if is_instance_valid(render_profile) and render_profile.mobile_render_level>=2 else 3
	for layer in range(ribbons):
		var start := pts.size()
		var stride := ticks*(3.8+float(layer)*0.36)*d + float(layer)*TAU/3.0
		for i in range(10):
			var u := float(i)/9.0
			var a := stride-u*2.32*d
			var wiggle := sin(ticks*11.0+u*8.0+layer)*2.5
			var point := center + Vector2(cos(a)*(48.0+layer*3.0+9.0*pulse),
				sin(a)*(14.0+layer*2.2)+wiggle-u*8.0)
			var w := sin(u*PI)*(3.2+pulse*4.4)
			var alpha := ink*smoothstep(0.0,0.24,u)*(1.0-smoothstep(0.68,1.0,u))
			var warm := GOLD.lerp(CORE,0.46+pulse*0.33)
			pts.append(point+Vector2(0.0,-w*1.18))
			pts.append(point)
			pts.append(point+Vector2(0.0,w*1.32))
			cols.append(Color(ORANGE,0.04*alpha))
			cols.append(Color(warm,(0.57+pulse*0.32)*alpha))
			cols.append(Color(EMBER,0.11*alpha))
			if i > 0:
				var b := start+(i-1)*3
				tris.append_array(PackedInt32Array([b,b+1,b+4,b,b+4,b+3,b+1,b+2,b+5,b+1,b+5,b+4]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),tris,pts,cols)

func _draw_air_flames(at: Vector2, d: float, speed: float, power: float) -> void:
	# Three procedural ribbons stay behind the shoulder and coat instead
	# of a fullscreen tint. Follow vertical speed but never vanish at apex.
	var vertical: float = clampf(player.velocity.y / 760.0, -1.0, 1.0)
	var drift := 7.0 + speed * 13.0
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in range(3):
		var band := float(i)
		var wave := sin(ticks * (13.0 + band * 1.7) + band * 2.3)
		var root := at + Vector2((-17.0-band*5.5)*d,-26.0+band*13.0-hover_lift)
		var bend := root + Vector2((-17.0-drift*0.26)*d, 13.0-band*2.5-vertical*14.0)
		var tip := root + Vector2((-32.0-drift-band*8.0+wave*4.0)*d,
			band*5.0 - 17.0 - vertical*26.0 + wave*9.0)
		var hook := tip + Vector2(d*(9.0+band*2.0), 9.5+band*2.0)
		for layer in range(2):
			var start := points.size()
			for sample in range(7):
				var u := float(sample) / 6.0
				var cu := 1.0-u
				var xy := root*cu*cu*cu + bend*3.0*cu*cu*u + hook*3.0*cu*u*u + tip*u*u*u
				var along := (bend-root)*cu*cu + (hook-bend)*2.0*cu*u + (tip-hook)*u*u
				var width := (9.8-band*1.55) * (0.18 + sin(u*PI)*0.82) * (1.0-u*0.91)
				var opacity := (0.52+0.48*sin(u*PI)) * (1.0-smoothstep(0.65,1.0,u))
				var core := layer == 1
				var n := along.normalized().orthogonal() * width * (0.40 if core else 1.0)
				var tint := CORE.lerp(ORANGE, u) if core else EMBER.lerp(ORANGE, smoothstep(0.0,0.60,u))
				var alpha := power * (0.83 if core else 0.71) * (1.0-band*0.12) * opacity
				points.append(xy-n)
				points.append(xy+n)
				colors.append(Color(tint,alpha))
				colors.append(Color(tint,alpha))
				if sample > 0:
					var a := start + (sample-1)*2
					indices.append_array(PackedInt32Array([a,a+1,a+2,a+1,a+3,a+2]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,colors)

func _update_cannon_form(active: bool, delta: float) -> void:
	if not active:
		drawn_cannon_form = -1
		morph_age = MORPH_TIME
		return
	var form: int = skills.cannon_form()
	if drawn_cannon_form >= 0 and form != drawn_cannon_form:
		morph_age = 0.0
		cannon_generation += 1
		cast_serial += 1
		for i in range(2):
			var dir: float = player.facing
			var pose: Transform2D = skills.cannon_pose(i, dir)
			_emit(to_local(pose.origin), 8, cast_serial + i * 13, Ink.CINDER, ORANGE,
				Vector2(-dir * 0.25, -1.0), 1.5, 106.0, 0.31)
	drawn_cannon_form = form
	morph_age = minf(MORPH_TIME, morph_age + delta)

func _draw_cannons(d: float) -> void:
	var kick := cannon_kick()
	var reveal := maxf(entry,kick * 0.90)
	var inverse := global_transform.affine_inverse()
	var held_ray: bool = skills.dorsal_held and skills.dorsal_channel_active()
	var mobile: bool = is_instance_valid(render_profile) and render_profile.mobile_render_level > 0
	var form: int = skills.cannon_form()
	var mount: Vector2 = SUPPORT_MUZZLE_FRACTIONS[form]
	var ignition := 1.0 - smoothstep(0.0, MORPH_TIME, morph_age)
	for i in range(2):
		var f := float(i)
		var pose: Transform2D = inverse * skills.cannon_draw_pose(i,d)
		var local_kick: float = 0.0 if held_ray else skills.cannon_recoil(i)
		var w: float = skills.cannon_width(i)
		var h: float = skills.cannon_height(i)
		# The muzzle pivot is invariant while the body compresses behind it.
		var squeeze := 1.0 - local_kick * (0.102 + f * 0.018)
		var pivot := w * 0.48
		var x := pivot + (-w*0.5-pivot) * squeeze
		draw_set_transform_matrix(pose)
		if mobile:
			var tail := Vector2(-w*0.47 - 18.0 - sin(ticks*8.0+i)*4.0,-h*0.17)
			draw_colored_polygon(PackedVector2Array([Vector2(-w*0.26,-h*0.19),
				Vector2(-w*0.43,-h*0.32),tail,Vector2(-w*0.39,h*0.08)]),Color(EMBER,reveal*0.61))
			draw_line(tail.lerp(Vector2(-w*0.26,-h*0.19),0.3),Vector2(-w*0.26,-h*0.19),Color(GOLD,reveal*0.74),2.3,true)
		else:
			burn_trailing_body(w,h,form,i,reveal,ignition)
		var image: Texture2D = Magitech.pistol_texture(i == 1) if form == 0 else CANNONS[form]
		var skin_h := minf(47.0,w*float(image.get_height())/maxf(1.0,image.get_width())*0.88)
		draw_texture_rect(image,Rect2(pivot-w*squeeze*mount.x,-skin_h*mount.y,w*squeeze,skin_h),false,
			Color(1, 1, 1, reveal * (0.85 + 0.15 * f)))
		if mobile:
			draw_line(Vector2(x+w*squeeze*0.45,-h*0.10),Vector2(pivot,-h*0.10),Color(ORANGE,reveal*0.49),1.8,true)
		else:
			_cannon_energy(form,x,w*squeeze,h,i,reveal,local_kick,ignition)
		draw_circle(Vector2(pivot-1.0, 0), 2.25 + local_kick * 2.0 + ignition * 1.4,
			Color(CORE, reveal * (0.31 + 0.52 * local_kick)), true, -1, true)
		if infernal_active:
			draw_circle(Vector2(pivot-4,0),12.0,Color(EMBER,reveal*0.24),true,-1,true)
			draw_line(Vector2(pivot-15,0),Vector2(pivot+2,0),Color(EMBER,reveal*0.88),2.25,true)
		if ignition > 0.03:
			draw_ignition(Vector2(pivot * 0.28, -1.0), w, ignition * reveal)
	draw_set_transform(Vector2.ZERO)

# Compact illumination follows the barrel through its recoil/morph, not Alise's camera.
func _cannon_energy(form: int, left: float, span: float, h: float, index: int, visible: float,
		kick: float, ignition: float) -> void:
	var tint: Color = CANNON_IGNITION_COLORS[form]
	var phase := ticks * (2.20 if form==1 else 1.55)+float(index)*0.41
	var flicker := 0.5+0.5*sin(phase*TAU)
	var power := visible*clampf(0.38+0.33*kick+0.30*ignition,0.0,0.93)
	match form:
		0:
			# Two tiny hearths pulse on the short pistol body in counterpoint.
			for i in range(2):
				var node := Vector2(left+span*(0.41+0.26*float(i)), -h*0.09)
				var beat := flicker if i == 0 else 1.0-flicker
				draw_circle(node,4.5+2.0*beat,Color(tint,power*0.22),true,-1,true)
				_flame_triangle(node+Vector2(-2.8,0),node+Vector2(2.8,-2.8),node+Vector2(2.3,2.6),Color(CORE,power*(0.37+0.42*beat)))
		1:
			# Rifle: twin straight rails and one moving heat packet, clipped to their length.
			var lo := left+span*0.37
			var hi := left+span*0.88
			for height in [-0.23,-0.075]:
				var y: float = h*height
				draw_line(Vector2(lo,y),Vector2(hi,y),Color(tint,power*0.39),1.4,true)
				var p := lerpf(lo,hi,fposmod(phase+float(height),1.0))
				draw_line(Vector2(maxf(lo,p-12.0),y),Vector2(minf(hi,p+5.0),y),Color(CORE,power*0.91),1.9,true)
		2:
			# Magnum: rotating weight around the large drum rather than a glowing rail.
			var drum := Vector2(left+span*0.475,-h*0.054)
			var radius := clampf(span*0.078,5.1,9.4)
			draw_circle(drum,radius*0.78,Color(tint,power*0.40),true,-1,true)
			for i in range(3):
				var theta := phase*2.3+TAU*float(i)/3.0
				arc(drum,radius,theta,theta+0.79,tint,power*0.93,1.7)
			flare(drum,3.0+1.2*kick,power*0.61,tint)

func burn_trailing_body(w: float, h: float, form: int, index: int, opacity: float, ignition: float) -> void:
	# Short gold tongues for pistols, long jets for rifles, thick plumes for the Magnum.
	var length: float = [21.0, 38.0, 30.0][form]
	var growth: float = [20.0, 16.0, 32.0][form]
	var form_width: float = [1.0, 0.78, 1.38][form]
	var ceiling := [-0.12, -0.12, -0.28]
	# Taper the flames toward the stock; the hot muzzle edge stays legible.
	_cannon_fire_indices.resize(0)
	_cannon_fire_points.resize(0)
	_cannon_fire_colors.resize(0)
	_collect_cannon_fire = true
	for i in range(3):
		var f := float(i) * 0.5
		var pulse := 0.5 + 0.5*sin(ticks*(9.8 + f*3.1) + i*2.1 + index*1.9)
		var start := Vector2(w * (0.36 - f * 0.30), h*float(ceiling[form]))
		var trail := length * (0.69 + f*0.42) + ignition*9.0
		var rise := growth * (0.51 + f*0.53) + pulse*4.2
		if form == 1:
			rise *= 0.50 # A directional jet stays tight to the rifle on small screens.
		var bend := start+Vector2(-trail*0.36,-rise*0.31+sin(ticks*11.2+i)*2.8)
		var tip := start+Vector2(-trail,-rise)
		tapered_flame(start, bend, tip+Vector2(-3,-4), 7.0*form_width, Color(EMBER, opacity*(0.54+0.18*ignition)))
		var width := (3.8+2.0*f)*form_width
		var alpha := opacity*(0.66+0.14*pulse)
		tapered_flame(start,bend,tip,width,Color(ORANGE,alpha*0.84))
		tapered_flame(start,bend,bend.lerp(tip,0.83),width*0.39,Color(GOLD,alpha*0.92))
		if i%2 == 0:
			var u := fposmod(ticks*1.75+f+index*0.32,1.0)
			draw_circle(start.lerp(tip+Vector2(-7,-9),u),1.65-u*0.77,Color(GOLD,opacity*sin(u*PI)),true,-1,true)

	_collect_cannon_fire = false
	if not _cannon_fire_points.is_empty():
		# All three two-tone tongues share a transform and material. One batch,
		# not up to 27 separate triangle submissions per floating cannon.
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),
			_cannon_fire_indices,_cannon_fire_points,_cannon_fire_colors)

func draw_ignition(center: Vector2, width: float, fade: float) -> void:
	var spread := lerpf(width * 0.46, width * 0.19, fade)
	draw_line(center-Vector2(spread, 0), center+Vector2(spread, 0), Color(ORANGE,fade*0.68),3.0,true)
	draw_circle(center, 3.8 + 5.0 * fade, Color(CORE,fade*0.74),true,-1,true)

# A tapered two-tone flame, not a uniformly thick line.
func flame_ribbon(start: Vector2, bend: Vector2, tip: Vector2, width: float, alpha: float) -> void:
	if alpha <= 0.015 or start.is_equal_approx(tip):
		return
	tapered_flame(start,bend,tip,width,Color(ORANGE,alpha*0.84))
	tapered_flame(start,bend,bend.lerp(tip,0.83),width*0.39,Color(GOLD,alpha*0.92))
	draw_line(start,bend,Color(CORE,alpha*0.71),maxf(0.7,width*0.19),true)

func tapered_flame(start: Vector2, bend: Vector2, tip: Vector2, width: float, tint: Color) -> void:
	var normal := (tip-start).normalized().orthogonal() * width
	var low := start-normal*0.35
	var high := start+normal*0.42
	var waist_low := bend-normal*0.57
	var waist_high := bend+normal*0.83
	# Skewed ribbons are independent triangles so tight turns can't cross a polygon.
	_flame_triangle(low,high,waist_high,tint)
	_flame_triangle(low,waist_high,waist_low,tint)
	_flame_triangle(waist_low,waist_high,tip,tint)

func _flame_triangle(a: Vector2, b: Vector2, c: Vector2, tint: Color) -> void:
	if absf((b-a).cross(c-a)) > 0.07:
		if _collect_cannon_fire:
			var first := _cannon_fire_points.size()
			_cannon_fire_indices.append(first)
			_cannon_fire_indices.append(first+1)
			_cannon_fire_indices.append(first+2)
			_cannon_fire_points.append(a)
			_cannon_fire_points.append(b)
			_cannon_fire_points.append(c)
			for i in 3:
				_cannon_fire_colors.append(tint)
			return
		# Already a triangle; don't re-triangulate near-collinear world
		# coordinates on the far side of the arena.
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),
			PackedInt32Array([0,1,2]),PackedVector2Array([a,b,c]),PackedColorArray([tint,tint,tint]))

func _boss_warning_floor() -> Rect2:
	var actor: Node2D
	for foe in get_tree().get_nodes_in_group(&"training_boss"):
		if foe.forecast_progress()>=0.0:
			actor = foe
			break
	if not is_instance_valid(actor) or actor.hp <= 0:
		return Rect2()
	var feet := to_local(actor.global_position)
	if actor.has_method(&"forecast_span"):
		var span: Vector2 = actor.forecast_span()
		return Rect2(feet+Vector2(minf(span.x,span.y)-7,-26),Vector2(absf(span.x-span.y)+14,43))
	if actor.mode == actor.SLAM_READY:
		var radius: float = actor.SLAM_RANGE + 8.0
		return Rect2(feet + Vector2(-radius,-21.0), Vector2(radius*2.0,32.0))
	if actor.mode == actor.CHARGE_READY:
		var end := feet.x + float(actor.charge_finish-actor.charge_origin) + float(actor.facing*actor.CHARGE_RADIUS)
		var left := minf(feet.x,end)-13.0
		return Rect2(left,feet.y-26.0,absf(end-feet.x)+26.0,43.0)
	return Rect2()

func _floor_decor(at: Vector2, radius: float) -> float:
	# Only background fill in the telegraph footprint is dimmed. Confirmed
	# impact sparks, main rays, HUD and the Golem's own draw commands stay intact.
	if not warning_floor.has_area():
		return 1.0
	var spread := maxf(1.0, radius)
	var footprint := Rect2(at-Vector2(spread,spread*.34), Vector2(2.0*spread,spread*.68))
	return 0.24 if warning_floor.intersects(footprint) else 1.0

func ground_wave(at: Vector2, radius: float, gain: float, thickness: float) -> void:
	if gain <= 0.02:
		return
	draw_set_transform(at,0.0,Vector2(1,0.27))
	arc(Vector2.ZERO,radius,0,TAU,EMBER,gain*0.54,thickness*2.9)
	arc(Vector2.ZERO,radius,0,TAU,GOLD,gain*0.79,thickness)
	arc(Vector2.ZERO,radius*0.67,-0.2,2.35,CORE,gain*0.52,1.2)
	draw_set_transform(Vector2.ZERO)

func _draw_afflicted() -> void:
	var seen_numbers := 0
	var view := get_viewport_rect().grow(36.0)
	var world_to_canvas := get_canvas_transform()
	var since: float = skills.burn_elapsed-float(skills.burn_beats)
	for entry in skills.burn_targets.values():
		var enemy = entry.enemy.get_ref()
		if not is_instance_valid(enemy) or enemy.hp <= 0:
			continue
		var live_aim: Vector2 = enemy.aim_point() if enemy.has_method(&"aim_point") else enemy.global_position + Vector2(0,-82)
		if not view.has_point(world_to_canvas*live_aim):
			continue
		var hub := to_local(live_aim)
		var beat := ambient_age*5.4+fposmod(hub.x*0.033,TAU)
		var radius := 22.0 if enemy.has_method(&"aim_point") else 38.0
		var alpha := 0.42+0.13*sin(beat)
		# Three small flame tongues in one shared texture draw per foe.
		var wobble := Vector2(4.0*sin(beat),3.0*cos(beat*1.2))
		var size := Vector2(radius * 2.5,35.0 + 4.0*sin(beat*1.4))
		draw_texture_rect(BURN_MARK,Rect2(hub+wobble-size*Vector2(0.5,0.53),size),
			false,Color(1,1,1,alpha*1.72))
		if entry.last > 0 and since >= 0.0 and since < 0.43 and seen_numbers < 5:
			var label := str(entry.last)
			var font := ThemeDB.fallback_font
			var dy := lerpf(-16,-34,since/0.43)
			var anchor := hub+Vector2(radius+2.0,dy)
			var opacity := 1.0-smoothstep(0.14,0.43,since)
			draw_string_outline(font,anchor,label,HORIZONTAL_ALIGNMENT_LEFT,-1,13,3,Color("#381324",opacity))
			draw_string(font,anchor,label,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(GOLD,opacity))
			seen_numbers += 1

func _draw() -> void:
	if not is_instance_valid(player) or not is_instance_valid(skills):
		return
	_draw_afflicted()
	warning_floor = _boss_warning_floor()
	_draw_skill_status()
	var at := to_local(last_position)
	var facing: float = player.facing
	_dash_comet()
	if infernal_active:
		_infernal_aura(at,facing)
	burst_at(at, facing)
	_draw_dorsal_channel()
	var center := at + Vector2(0,-15-hover_lift)
	if skills.shield_left > 0.0:
		_guard_shell(center, skills.shield_left)
	for fx in motifs:
		draw_effect(fx,at)
	_particle_ink()

func _draw_dorsal_channel() -> void:
	if dorsal_ink < 0.01 or not dorsal_tip.is_finite() or dorsal_facing != player.facing:
		return
	var end := to_local(dorsal_tip)
	var pose: Transform2D = skills.dorsal_cannon_pose(dorsal_facing)
	var nozzle := to_local(pose * skills.DORSAL_ART.BARREL)
	var strength := dorsal_ink
	# Three soft-edged beam strips in one batched draw. The bright core
	# remains lit; no projectile pulse recreates the attack presentation.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var tip := end+Vector2(dorsal_facing*(-3.0-i*7.0),side*2.0)
		_append_channel(points,colors,indices,to_local(skills.cannon_nozzle(i,dorsal_facing)),tip,4.8,strength*0.78)
	_append_channel(points,colors,indices,nozzle,end,12.0,strength)
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,colors)

func _append_channel(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
		a: Vector2,b: Vector2,width: float,gain: float) -> void:
	if a.distance_squared_to(b) < 28.0:
		return
	var normal := (b-a).normalized().orthogonal()*width*(0.96+0.04*sin(ticks*8.0))
	var span := PackedFloat32Array([-0.89,-0.48,-0.22,-0.08,0.08,0.22,0.48,0.89])
	var palette := PackedColorArray([Color(EMBER,0),Color(EMBER,gain*0.68),Color(ORANGE,gain*0.96),
		Color(CORE,gain),Color(CORE,gain),Color(ORANGE,gain*0.96),Color(EMBER,gain*0.68),Color(EMBER,0)])
	var start := points.size()
	for j in span.size():
		points.append(a+normal*span[j])
		points.append(b+normal*span[j])
		colors.append(palette[j])
		colors.append(palette[j])
		if j>0:
			var k := start+(j-1)*2
			indices.append_array(PackedInt32Array([k,k+1,k+3,k,k+3,k+2]))


func _draw_skill_status() -> void:
	if skills.scorch_left > 0.0:
		var floor_hub := to_local(skills.scorch_at+Vector2(0,51))
		var gain := smoothstep(0.0,0.32,skills.scorch_left)
		var radius: float = skills.SCORCH_RADIUS
		ground_wave(floor_hub,radius,gain*_floor_decor(floor_hub,radius),2.3)
		for i in range(3):
			var wave := sin(ticks*11.0+float(i)*2.1)
			var width := radius*0.64
			var height := 32.0+wave*6.0
			var base := floor_hub+Vector2(float(i-1)*width,0)
			draw_texture_rect(BURN_MARK,Rect2(base-Vector2(width*0.5,height),Vector2(width,height)),
				false,Color(1,1,1,gain*(0.72+0.15*wave)))
	var target: Node2D = skills.marked_enemy()
	if target == null:
		return
	var at := to_local(skills._foe_aim(target))
	if not get_viewport_rect().grow(12.0).has_point(get_global_transform_with_canvas()*at):
		return
	var drift := 1.5*sin(ticks*8.0)
	var alpha := smoothstep(0.0,0.28,skills.mark_left)
	for side in [-1.0,1.0]:
		var x: float = side*(27.0+drift)
		arc(at, absf(x),PI if side<0 else -0.73,PI+0.73 if side<0 else 0.73,CORE,alpha*0.83,2.0)
		draw_line(at+Vector2(x,0),at+Vector2(x+side*7,0),Color(GOLD,alpha),2.1,true)
	var font := ThemeDB.fallback_font
	var label := "MARCADO"
	var pos := at+Vector2(-font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x*0.5,-32)
	draw_string_outline(font,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,11,4,Color("#281325",alpha))
	draw_string(font,pos,label,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color(CORE,alpha))

func draw_effect(fx: Dictionary, player_at: Vector2) -> void:
	var t: float = fx.time
	var k: float = clampf(t / fx.life, 0.0, 1.0)
	var fade: float = 1.0-k
	var a: Vector2 = fx.from
	var b: Vector2 = fx.to
	var d: float = fx.dir
	match fx.id:
		&"reticula":
			_reticle_mark(fx,t)
		&"reticula_tiro":
			_reticle_discharge(a,b,d,t,int(fx.index),bool(fx.hit))
		&"ascuas":
			_ember_rain(player_at + Vector2(19.0*d,-22.0-hover_lift),b,fx.get("floor",b),d,t)
		&"recarga":
			var chamber := _reload_chamber(player_at,d)
			_infernal_ignition(chamber,d,t)
			_draw_infernal_coat(player_at,d,t)
			_reload_seal(chamber,t)
		&"recarga_tiro":
			var hot := 1.0-smoothstep(0.014,0.13,t)
			if hot > 0.018:
				var reach: float = [26.0,38.0,49.0][int(fx.weapon)]
				flame_ribbon(a,a+Vector2(reach*0.42*d,-3.0),a+Vector2(reach*d,3.0),8.0,hot)
				ray(a,a+Vector2(reach*0.78*d,1.0),hot,3.0,EMBER)
				flare(a,17.0,hot,EMBER)
		&"danza":
			_crossfire(a,t)
		&"ejecucion":
			var floor_at := Vector2(b.x, _floor_y(b.y + 48.0))
			if t < 0.25:
				var focus := smoothstep(0.0,0.25,t)
				var span := lerpf(58.0,13.0,focus)
				ground_wave(floor_at,span,0.38+focus*0.50,2.1)
				for i in range(2):
					var side := -1.0 if i == 0 else 1.0
					var edge := floor_at+Vector2(side*span,-8)
					aura_line(PackedVector2Array([edge+Vector2(side*18,-7),edge,edge+Vector2(side*18,5)]),
						GOLD,0.61+focus*0.34,2.2)
				ray(a,b,(1.0-focus)*0.50,1.65,EMBER)
			else:
				_draw_ash_jet(a,b,d,t-0.25)
				var after := clampf((t-0.25)/0.57,0.0,1.0)
				_cracks(floor_at, after, fx.seed)
				var fracture := 1.0-smoothstep(0.04,0.39,after)
				if fracture > 0.03:
					for i in range(2):
						var side := -1.0 if i == 0 else 1.0
						var split := PackedVector2Array([floor_at,
							floor_at+Vector2(side*24.0,-5.0),floor_at+Vector2(side*52.0,4.0),
							floor_at+Vector2(side*85.0,-3.0)])
						aura_line(split,CORE,fracture*0.83,2.35)
				ground_wave(floor_at,28.0+after*135.0,fracture,2.65)
				var shock := 1.0-smoothstep(0.0,0.22,after)
				if shock > 0.02:
					var split_span := lerpf(23.0,112.0,smoothstep(0.0,0.24,after))
					for i in range(2):
						var side := -1.0 if i == 0 else 1.0
						var lip := floor_at+Vector2(side*split_span,-4.0)
						var fang := lip+Vector2(side*23.0,-19.0-20.0*shock)
						_flame_triangle(lip+Vector2(-8,6),fang,lip+Vector2(10,6),Color(ASH,shock*0.85))
						ray(lip,fang,shock*0.83,2.1,GOLD)
				if after < 0.53:
					var peak := 1.0 - after/0.53
					var spine := floor_at + Vector2(2,-45.0-peak*63.0)
					flame_ribbon(floor_at, floor_at.lerp(spine,0.52)+Vector2(-9,1),spine, 18.0, peak)
					flame_ribbon(floor_at-Vector2(13,0), floor_at+Vector2(-24,-25*peak),
						spine+Vector2(-20,24),9.0,peak*0.77)
					flame_ribbon(floor_at+Vector2(18,2), floor_at+Vector2(27,-24*peak),
						spine+Vector2(24,32),8.5,peak*0.76)
					flare(floor_at + Vector2(0,-2), 25.0, peak, GOLD)
					for i in range(2):
						var side := -1.0 if i == 0 else 1.0
						var foot := floor_at+Vector2(side*(23.0+after*29.0),2.0)
						var tip := foot+Vector2(side*19.0,-(30.0+i*15.0)*peak)
						ray(foot,tip,peak*0.64,3.1,ORANGE)
						draw_colored_polygon(PackedVector2Array([foot-Vector2(7,0),tip,foot+Vector2(8,0)]),Color(EMBER,peak*0.34))
		&"escudo", &"escudo_impact":
			var broke: bool = fx.id == &"escudo_impact"
			var hub := b if broke else player_at + Vector2(0,-14-hover_lift)
			if broke:
				_shield_fracture(hub,d,t,k)
				return
			for i in range(5):
				var angle := float(i)*TAU/5.0+t*1.1
				var radius := lerpf(37.0,68.0,k)
				arc(hub,radius,angle,angle+0.87,GOLD,fade*0.87,2.4)
				arc(hub,radius+5.0,angle-0.08,angle+0.43,EMBER,fade*0.62,2.0)
			var ignition := sin(clampf(k*1.85,0.0,1.0)*PI)
			if skills.shield_left > 0.0:
				ground_wave(hub+Vector2(0,56),34.0+k*57.0,ignition*0.72,1.9)
				for i in range(3):
					var f := float(i)-1.0
					var base := hub+Vector2(f*31.0,52.0)
					flame_ribbon(base,base+Vector2(f*9.0,-14.0),base+Vector2(f*16.0,-34.0),7.4,ignition*0.84)
		&"marca_impacto":
			flare(b,20.0+k*16.0,1.0-k,GOLD)
			for i in range(4):
				var axis := Vector2.from_angle(float(i)*TAU/4.0+0.62)
				ray(b+axis*9.0,b+axis*(18.0+k*37.0),1.0-k,2.4,GOLD)
		&"danza_giro":
			var hub := player_at+Vector2(0,-35)
			draw_set_transform(hub,0.0,Vector2(1.0,0.54))
			var radius := lerpf(35.0,148.0,1.0-(1.0-k)*(1.0-k))
			for side in [-1.0,1.0]:
				var angle: float = k*1.6+(PI if side<0 else 0.0)
				arc(Vector2.ZERO,radius,angle-0.46,angle+2.1,EMBER,(1.0-k)*0.7,8.0)
				arc(Vector2.ZERO,radius,angle-0.28,angle+1.7,CORE,1.0-k,2.2)
			draw_set_transform(Vector2.ZERO)
		&"contra":
			var hub := a
			for i in range(3):
				var angle := float(i-1)*0.38
				var axis := Vector2(d,0).rotated(angle)
				var tip := hub+axis*lerpf(48.0,149.0,k)
				flame_ribbon(hub+axis*31.0,hub+axis*74.0+Vector2(0,-9),tip,9.0-i*1.5,1.0-k)
			flare(hub+Vector2(47*d,0),21.0,1.0-k,GLASS)
		&"burst":
			_burst_release(player_at, t, d)
		&"rafaga":
			var muzzles: PackedVector2Array = fx.get("muzzles", PackedVector2Array())
			for i in range(muzzles.size()):
				var barrel := muzzles[i]
				var muzzle_fade := 1.0 - smoothstep(0.008,0.135,t)
				var heading := (b-barrel).normalized()
				var jet := heading*lerpf(26.0,103.0,smoothstep(0.0,0.10,t))
				_draw_cannon_shot(barrel,d,int(fx.get("form",0)),t,true)
				if muzzle_fade > 0.015:
					flame_ribbon(barrel,barrel+jet*0.47+Vector2(0,11.0),barrel+jet,9.0,muzzle_fade*0.82)
				if t < 0.32:
					var shell := 1.0-smoothstep(0.025,0.32,t)
					draw_set_transform(barrel+Vector2(d*76.0*t,0),0.0,Vector2(0.30,1.0))
					arc(Vector2.ZERO,10.0+99.0*t,0,TAU,GOLD,shell*0.83,2.3)
					arc(Vector2.ZERO,18.0+110.0*t,-1.75,0.66,EMBER,shell*0.73,4.6)
					draw_set_transform(Vector2.ZERO)
		&"canon_tiro":
			pass # Channel rays replace the round-by-round muzzle flare.
		&"embestida_contact":
			var crescent := PackedVector2Array([b+Vector2(-15.0*d,-28),b+Vector2(15.0*d,-12),b+Vector2(19.0*d,0),b+Vector2(9.0*d,18)])
			draw_polyline(crescent,Color(EMBER,fade*0.76),6.0,true)
			draw_polyline(crescent,Color(GOLD,fade*0.91),2.3,true)
			flare(b,22.0,fade*0.88,GOLD)
		&"embestida":
			var skill_active: bool = skill_dash and player.state == &"dash"
			var tip: Vector2 = fx.to + Vector2(28.0*d,-10.0 - float(fx.get("lift", 0.0)))
			var motor_fade := fade * (1.0 if skill_active else 0.22*(1.0-smoothstep(0.19,0.37,t)))
			var wake_length := lerpf(90.0,150.0,smoothstep(0.0,0.12,t))
			var path := tip - Vector2(wake_length*d,0.0)
			var ribbon := PackedVector2Array([tip + Vector2(26*d,-6),
				tip + Vector2(-29*d,-30), path + Vector2(18*d,-20), path + Vector2(0,-4),
				path + Vector2(26*d,16), tip + Vector2(-23*d,23)])
			draw_colored_polygon(ribbon,Color(ORANGE,motor_fade*0.31))
			flame_ribbon(tip+Vector2(24*d,-6),tip+Vector2(-45*d,-16),path,17.3,motor_fade*0.86)
			for i in range(3):
				var band := float(i)
				var p := tip + Vector2(d*(11.0-band*14.0),band*11.0-15.0)
				var trail := PackedVector2Array([p,p+Vector2(-40*d,-12+band*4),p+Vector2(-98*d,band*7-10),p+Vector2(-144*d,band*7-16)])
				var trim_floor := _floor_decor(trail[1], absf(trail[3].x-trail[1].x)*0.43) if i==2 else 1.0
				aura_line(trail, GOLD if i==0 else ORANGE,motor_fade*0.82*trim_floor,3.2)
				flame_ribbon(trail[0],trail[1],trail[3],9.0-band,motor_fade*0.78*trim_floor)
			if skill_active:
				var prow := tip + Vector2(d*39.0,0.0)
				flare(prow,18.0,motor_fade*0.82,GOLD)
				for w in range(2):
					var wing := -1.0 if w == 0 else 1.0
					var middle := tip + Vector2(-10.0*d,wing*24.0)
					var tail := tip + Vector2(-92.0*d,wing*(39.0+4.0*sin(t*34.0)))
					flame_ribbon(prow,middle,tail,12.0,motor_fade*0.83)
					flame_ribbon(prow,tip+Vector2(-6.0*d,wing*16.0),tail+Vector2(-21.0*d,wing*12.0),
						7.1,motor_fade*0.62)

# The shield reads as a volume: dark refracted edge, thin rim, curved meridians,
# and moving edge caustics. A clear center preserves Alise's silhouette.
func _draw_ash_jet(origin: Vector2, impact: Vector2, heading: float, age: float) -> void:
	var fade := 1.0-smoothstep(0.045,0.18,age)
	if fade <= 0.025:
		return
	var delta := impact-origin
	var axis := delta.normalized() if delta.length_squared() > 1.0 else Vector2(heading,0.0)
	var normal := axis.orthogonal()
	var nozzle := origin+axis*21.0+Vector2(0,-8.0)
	var span := minf(240.0,maxf(36.0,delta.length()-21.0))
	var tip := nozzle+axis*span*lerpf(0.72,1.0,smoothstep(0.0,0.075,age))
	for i in range(3):
		var side := float(i)-1.0
		var bend := nozzle.lerp(tip,0.39+0.09*float(i))+normal*side*(9.0+24.0*age)
		var edge := tip.lerp(nozzle,absf(side)*0.23)+normal*side*10.0
		tapered_flame(nozzle,bend,edge,18.0-5.0*absf(side),Color(CRIMSON_INK,fade*0.76))
		tapered_flame(nozzle,bend,edge,8.1-4.2*absf(side),Color(CRIMSON_EDGE,fade*0.72))
	draw_line(nozzle,nozzle.lerp(tip,0.54),Color(ROSE_CORE,fade*0.83),1.8,true)
	flare(nozzle,13.0,fade*0.72,CRIMSON_EDGE)

func _reticle_mark(fx: Dictionary, age: float) -> void:
	var beat: int = fx.last_shot
	var aim: Vector2 = fx.to
	if beat < 3:
		aim = to_local(skills.reticle_aim_point(to_global(aim)))
	var lock := smoothstep(0.0,0.25,age)
	var fade := smoothstep(0.0,0.045,age)*(1.0-smoothstep(0.64,0.94,age))
	if fade <= 0.018:
		return
	var r := lerpf(54.0,20.0,lock)
	var spin := age*18.0/(1.0+age*3.0)
	var muzzle := to_local(skills._reticle_muzzle())
	var axis := (aim-muzzle).normalized()
	var beam := fade*(0.63+lock*0.33)
	if beat < 3:
		draw_line(muzzle,aim,Color(EMBER,beam*0.35),1.9,true)
		draw_line(muzzle,aim,Color(CORE,beam),0.65,true)
	# An upright oval seal and intersecting petals keep the target readable.
	var ellipse := Vector2(0.61,1.0)
	var outline := PackedVector2Array()
	var petals := PackedVector2Array()
	for i in range(29):
		var angle := TAU*float(i)/28.0
		outline.append(aim+Vector2.from_angle(angle)*ellipse*(r+5.0))
	for i in range(5):
		var angle := TAU*float(i)/4.0+spin*0.065
		var spoke := Vector2.from_angle(angle)
		petals.append(aim+spoke*ellipse*(r+11.0))
	aura_line(outline,ROSE,fade*0.77,1.45)
	aura_line(petals,ROSE,fade*0.77,1.25)
	for i in range(4):
		var pip := aim.lerp(petals[i],0.78)
		draw_circle(pip,2.65 if i>beat else 1.35,Color(ROSE_CORE,fade*(0.85 if i>beat else 0.28)),true)
	draw_line(aim-Vector2(r*0.77,0.0),aim+Vector2(r*0.77,0.0),Color(ROSE_CORE,fade*0.78),1.1,true)
	draw_line(aim-Vector2(0.0,r*1.09),aim+Vector2(0.0,r*1.09),Color(ROSE_CORE,fade*0.63),1.1,true)

func _reticle_discharge(from: Vector2, impact: Vector2, d: float, age: float, index: int, hit: bool) -> void:
	var last := index == 3
	var blaze := 1.0-smoothstep(0.027,0.115 if last else 0.082,age)
	if blaze > 0.018:
		var axis := (impact-from).normalized()
		if axis.is_zero_approx():
			axis = Vector2(d,0.0)
		var length := 36.0 if last else 22.0+float(index)*2.0
		flare(from,21.0 if last else 12.5,blaze,EMBER)
		ray(from,from+axis*length,blaze,4.0 if last else 1.65,EMBER)
	if not hit:
		return
	var shock := 1.0-smoothstep(0.02,0.22,age)
	if shock <= 0.018:
		return
	var radius := lerpf(6.0,51.0 if last else 27.0,smoothstep(0.0,0.18,age))
	arc(impact,radius,0.0,TAU,CRIMSON_EDGE,shock*0.72,3.4 if last else 2.2)
	arc(impact,radius*0.88,-0.77,1.50,ROSE,shock*0.92,1.7)
	flare(impact,20.0 if last else 11.0,shock*0.82,GOLD)

func _reload_chamber(at: Vector2, d: float) -> Vector2:
	var crouch_drop := 18.0 if player.is_crouching else 0.0
	var weapon_reach: float = [30.0,36.0,32.0][clampi(player.weapon,0,2)]
	return at + Vector2(weapon_reach*d,-24.0+crouch_drop-hover_lift)

func _infernal_ignition(hub: Vector2, d: float, age: float) -> void:
	var lock := smoothstep(0.016,0.18,age)
	var peak := 1.0-smoothstep(0.06,0.32,age)
	if peak <= 0.025:
		return
	for i in range(3):
		var s := float(i)-1.0
		var lift := s * lerpf(21.0,5.0,lock)
		var from := hub+Vector2(-lerpf(34.0,16.0,lock)*d,lift)
		var bend := hub+Vector2(-12.0*d,lift*0.8-4.0)
		flame_ribbon(from,bend,hub+Vector2(9.0*d,lift*0.28),4.8,peak*0.83)
	flare(hub+Vector2(8.0*d,0),12.0,peak*smoothstep(0.025,0.09,age),GOLD)
	# The ignition still reads as a brief red pulse and one rising column, but
	# both are local to the weapon instead of engulfing Alise or the arena.
	var release := smoothstep(0.0,0.22,age)
	var pulse := 1.0-smoothstep(0.045,0.24,age)
	arc(hub,lerpf(8.0,31.0,release),0.0,TAU,EMBER,pulse*0.74,2.3)
	var tongue := hub + Vector2(9.0*d,-4.0)
	flame_ribbon(tongue,tongue+Vector2(4.0*d,-17.0),tongue+Vector2(-5.0*d,-35.0),5.7,pulse*0.69)

func _draw_infernal_coat(at: Vector2, d: float, age: float) -> void:
	var strength := smoothstep(0.015,0.09,age)*(1.0-smoothstep(0.22,0.46,age))
	if strength <= 0.025:
		return
	var hem := at+Vector2(-13.0*d,26.0-hover_lift)
	for i in range(3):
		var u := float(i)
		var base := hem+Vector2((-10.0-u*8.0)*d,u*5.0)
		var bend := base+Vector2((-16.0+u*2.0)*d,-23.0-u*4.0)
		var tip := base+Vector2((-17.0+u*3.0+sin(age*29.0+u)*8.0)*d,-55.0-u*8.0)
		tapered_flame(base,bend,tip,9.5,Color(CRIMSON_INK,strength*0.64))
		tapered_flame(base,bend,tip,4.6,Color(CRIMSON_EDGE,strength*0.72))

func _infernal_aura(at: Vector2, d: float) -> void:
	var charge := smoothstep(0.0,0.19,skills.reload_left)
	var chamber := _reload_chamber(at,d)
	for i in range(3):
		var roll := sin(ticks*13.0+float(i)*1.96)
		var base := chamber+Vector2((float(i)*6.0-13.0)*d,3.5+roll*2.5)
		var flame_tip := base+Vector2((10.0+roll*4.0)*d,-8.0-roll*4.0)
		flame_ribbon(base,base+Vector2(4.0*d,-7.0),flame_tip,3.4,charge*(0.61+roll*.15))
	draw_line(chamber+Vector2(-15.0*d,1.0),chamber+Vector2(16.0*d,1.0),Color(EMBER,charge*.69),2.35,true)
	flare(chamber+Vector2(9.0*d,0.0),6.5+1.2*sin(ticks*15.0),charge*.66,ORANGE)
	# Small, broken arm/cape rim distinguishes the sustained buff from a dry
	# weapon without losing the sprite's texture or floor warnings.
	var crouch_drop := 12.0 if player.is_crouching else 0.0
	var trailing := at+Vector2(-13.0*d,-7.0+crouch_drop-hover_lift)
	var rim := PackedVector2Array([trailing+Vector2(7.0*d,-10.0),trailing,
		trailing+Vector2(-8.0*d,12.0),trailing+Vector2(-12.0*d,18.0)])
	draw_polyline(rim,Color(EMBER,charge*(0.30+0.06*sin(ticks*9.0))),1.6,true)

func _reload_seal(hub: Vector2, age: float) -> void:
	# Tapered assembly, a single full-panel flash within the glyph, then a closing seal.
	var build := smoothstep(0.0,0.26,age)
	var fade := 1.0-smoothstep(0.40,0.78,age)
	if fade <= 0.02:
		return
	var charge := sin(clampf((age-0.22)/0.32,0.0,1.0)*PI)
	var radius := lerpf(26.0,16.0,build)
	var spin := age*5.9
	for ring in range(2):
		for tooth in range(6):
			var angle := spin*(1.0 if ring == 0 else -1.18)+tooth*TAU/6.0
			arc(hub,radius+float(ring)*11,angle,angle+0.48,GOLD if ring == 0 else EMBER,fade*0.79,2.2)
	for i in range(6):
		var angle := TAU*float(i)/6.0 + spin
		var axis := Vector2.from_angle(angle)
		var socket := hub+axis*radius*0.55
		draw_circle(socket,3.9,Color(EMBER,fade*0.73),true,-1,true)
		draw_circle(socket,1.9+charge*1.15,Color(CORE,fade*(0.30+0.62*build)),true,-1,true)
		if age < 0.38:
			var retreat := lerpf(16.0,6.0,build)
			ray(socket+axis*retreat,socket+axis*3.0,fade*(0.40+0.33*charge),1.8,GOLD)
	flare(hub,10.0+12.0*charge,charge*0.86,GOLD)

func _draw_cannon_shot(at: Vector2, d: float, form: int, age: float, charged: bool) -> void:
	var tail: float = CANNON_FLASH_TAIL[form]
	var life := 1.0-smoothstep(0.012,tail+0.02*float(charged),age)
	if life <= 0.018:
		return
	var amp := 1.28 if charged else 1.0
	var tint: Color = CANNON_IGNITION_COLORS[form]
	match form:
		0:
			# Pistol: short snap and two petal tips, not a beam.
			flare(at,17.0*amp,life*0.9,tint)
			for i in range(2):
				var rise := (float(i)*2.0-1.0)*7.0
				flame_ribbon(at,at+Vector2(8.0*d,rise),at+Vector2(24.0*d*amp,rise*0.65),4.0,life*0.76)
		1:
			# Rifle: thin lance with a split rail exit.
			var tip := at+Vector2((35.0+8.0*(1.0-life))*d*amp,0)
			ray(at,tip,life,2.8,tint)
			flare(at,12.0*amp,life*0.84,tint)
			for i in range(2):
				var rise := (float(i)*2.0-1.0)*4.2
				draw_line(at+Vector2(2.0*d,rise),tip+Vector2(-6.0*d,rise*0.48),Color(tint,life*0.79),1.1,true)
		2:
			# Magnum: heavy funnel and a narrow side-on pressure hoop.
			var r := lerpf(8.0,21.0,1.0-life)*amp
			var head := at+Vector2(d*(12.0+13.0*(1.0-life)),0)
			flare(at,22.0*amp,life*0.86,tint)
			flame_ribbon(at,at+Vector2(11.0*d,-6.0),head+Vector2(14.0*d,2.0),8.0*amp,life*0.75)
			draw_set_transform(head,0.0,Vector2(0.43,1.0))
			arc(Vector2.ZERO,r,-PI,PI,tint,life*0.81,2.1)
			draw_set_transform(Vector2.ZERO)

func _shield_fracture(contact: Vector2, d: float, age: float, progress: float) -> void:
	var rim := 1.0-smoothstep(0.02,0.29,age)
	if rim <= 0.025:
		return
	flare(contact,25.0,rim*0.86,GLASS)
	for i in range(7):
		var direction := Vector2(d,(float(i)-3.0)*0.34).normalized()
		var edge := contact+direction*(5.0+progress*78.0)
		var wing := direction.orthogonal()*4.8*rim
		_flame_triangle(edge+direction*13,edge+wing,edge-direction*5,Color(GLASS,rim*0.84))
		_flame_triangle(edge+direction*13,edge-direction*5,edge-wing,Color(GOLD,rim*0.60))
		if i%2 == 0:
			ray(contact+direction*5,edge+direction*8,rim*0.68,1.7,GLASS)

func _guard_shell(center: Vector2, remaining: float) -> void:
	var opacity := smoothstep(0.0,0.25,remaining)
	if opacity <= 0.01:
		return
	var stretch := Vector2(1.0,1.08)
	draw_set_transform(center,0.0,stretch)
	arc(Vector2.ZERO,62.0,0.0,TAU,Color("#6e2424"),opacity*0.23,15.0)
	arc(Vector2.ZERO,66.0,0.0,TAU,ORANGE,opacity*0.65,3.3)
	arc(Vector2.ZERO,63.0,0.0,TAU,GLASS,opacity*0.37,1.05)
	arc(Vector2.ZERO,65.3,-2.7,-1.65,CORE,opacity*0.82,1.9)
	arc(Vector2.ZERO,60.0,0.30,1.79,GOLD,opacity*0.55,2.2)
	for i in range(3):
		var spin := ticks*1.42+float(i)*TAU/3.0
		var seam := PackedVector2Array()
		for j in range(10):
			var theta := PI*float(j)/9.0
			seam.append(Vector2(cos(spin)*sin(theta)*59.0,cos(theta)*62.0))
		draw_polyline(seam,Color(GLASS,opacity*(0.15+0.07*sin(spin))),1.12,true)
		var edge := Vector2.from_angle(spin)*65.0
		flare(edge,3.1+1.2*sin(spin*1.5),opacity*0.62,GOLD)
	draw_set_transform(Vector2.ZERO)

func _ember_rain(hand: Vector2, target: Vector2, floor_at: Vector2, d: float, age: float) -> void:
	var reveal := smoothstep(0.025,0.16,age)*(1.0-smoothstep(0.79,1.19,age))
	if reveal > 0.02:
		var width: float = skills.ASCUAS_RADIUS
		ground_wave(floor_at,width,reveal*0.64,1.4)
		for side in [-1.0,1.0]:
			var edge := floor_at+Vector2(float(side)*width,0)
			draw_polyline(PackedVector2Array([edge+Vector2(-9*float(side),-8),edge+Vector2(0,-8),edge+Vector2(0,5)]),
				Color(GOLD,reveal*0.78),1.8,true)
		if floor_at.y-target.y>20.0:
			draw_dashed_line(floor_at,target,Color(GOLD,reveal*0.48),1.4,9.0,true)
			draw_arc(target,21.0,0.0,TAU,24,Color(CORE,reveal*0.74),2.0,true)
	var prime := smoothstep(0.0,0.06,age)*(1.0-smoothstep(0.18,0.34,age))
	if prime > 0.01:
		# Charged petals rise above the hand, separate from enemy impact marks.
		for i in range(3):
			var s := float(i)-1.0
			flame_ribbon(hand,hand+Vector2(s*8,-21),hand+Vector2(s*34-4*d,-51),4.7,prime*0.9)
	for i in range(EMBER_LANES.size()):
		var contact := EMBER_CONTACT+EMBER_BEAT*float(i)
		var local := age-contact
		var x: float = EMBER_LANES[i]
		var impact_at := target+Vector2(x,0.0)
		if local < -0.25 or local > 0.44:
			continue
		if local < 0.0:
			var q := 1.0+local/0.25
			var fall := pow(q,1.63)
			var axis := Vector2((58.0+float(i%2)*25.0)*d,-236.0)
			var core := impact_at+axis*(1.0-fall)
			var tail := core+axis.normalized()*lerpf(21.0,96.0,q)
			var marker := smoothstep(0.0,0.24,q)*lerpf(0.32,0.83,q)
			ground_wave(impact_at,lerpf(17.0,7.0,q),marker,1.6)
			var bright := smoothstep(0.0,0.18,q)
			flare(core,lerpf(4.0,14.0,q),bright*0.8,GOLD)
			flame_ribbon(core,core.lerp(tail,0.34)+Vector2(6.0*d,0),tail,lerpf(5,13,q),bright)
		else:
			var bloom := (1.0-smoothstep(0.02,0.22,local))
			var char_fade := (1.0-smoothstep(0.14,0.44,local))*0.82
			ground_wave(impact_at,10.0+109.0*local,char_fade,1.8)
			if bloom > 0.03:
				draw_line(impact_at-Vector2(31.0,0),impact_at+Vector2(34.0,0),Color(CORE,bloom*0.65),2.5,true)
				for j in range(3):
					var side := float(j)-1.0
					var height := (64.0-28.0*absf(side))*(0.53+0.47*smoothstep(0.0,0.07,local))
					var cap := impact_at+Vector2(side*39.0+4.0*d,-height)
					flame_ribbon(impact_at+Vector2(side*6.0,2.0),impact_at.lerp(cap,0.44)+Vector2(5.0*d,0),cap,lerpf(5,13,bloom),bloom*0.95)
			var scar := PackedVector2Array([impact_at-Vector2(19,0),impact_at-Vector2(6,3),impact_at+Vector2(3,1),impact_at+Vector2(17,-2)])
			draw_polyline(scar,Color(EMBER,char_fade*0.74),2.15,true)

func _crossfire(origin: Vector2, age: float) -> void:
	# Existing damage is simultaneous. Two opposing passes are visual recoil/
	# tracer echoes from that single attack, not additional hits.
	var kick := 1.0-smoothstep(0.026,0.17,age)
	flare(origin,19.0,kick*0.91,GOLD)
	for pass_id in range(2):
		var lead := age-0.095*float(pass_id)
		if lead < 0.0 or lead > 0.51:
			continue
		var u := smoothstep(0.0,0.45,lead)
		var light := 1.0-smoothstep(0.105,0.51,lead)
		var twist := lead*(13.0 if pass_id == 0 else -10.0)+pass_id*PI*0.5
		var radius := lerpf(30.0,142.0,u)
		for side in range(2):
			var ribbon := PackedVector2Array()
			var heading := twist+float(side)*PI
			for j in range(11):
				var f := float(j)/10.0
				var v := Vector2.from_angle(heading+f*1.51)
				var length := radius*(0.57+f*0.43)
				ribbon.append(origin+Vector2(v.x,v.y*0.64)*length)
			aura_line(ribbon,EMBER if pass_id == 0 else GOLD,light*0.78,2.35)
			flame_ribbon(ribbon[5],ribbon[8],ribbon[10],7.6,light*0.78)
			for j in range(3):
				var v := Vector2.from_angle(heading+0.77+float(j)*0.26)
				var fan := origin+Vector2(v.x,v.y*0.64)*(radius*0.67)
				ray(fan,fan+v*(21.0+19.0*u),light*0.79,2.0,ORANGE if pass_id == 0 else CORE)
	var echo := 1.0-smoothstep(0.0,0.33,age)
	ground_wave(origin+Vector2(0,9),26.0+age*379.0,echo*0.81,2.1)

func _cracks(at: Vector2, age: float, seed: int) -> void:
	var fade := 1.0 - smoothstep(0.19,1.0,age)
	for i in range(9):
		var theta := float(i) * TAU / 9.0
		var v := Vector2.from_angle(theta)
		var r := lerpf(43.0, 78.0, _variation(i,seed))
		var sweep := (0.52+0.48*smoothstep(0.0,0.67,age)) * r
		var points := PackedVector2Array([at+v*5.0,at+Vector2(v.x*18.0-5.0,v.y*5.0),
			at+Vector2(v.x*sweep*0.64+6.0,v.y*sweep*0.16),at+Vector2(v.x*sweep,v.y*sweep*0.24)])
		aura_line(points, ORANGE.lerp(EMBER,age), fade*0.81, 1.7)
		var middle := points[2]
		draw_line(middle,middle+Vector2(v.x*13.0-8.0,v.y*7.0),Color(ORANGE,fade*0.46),1.3,true)

func _burst_release(at: Vector2, t: float, d: float) -> void:
	var hand := at + Vector2(19.0*d,-19.0)
	var eyes := at + Vector2(13.0*d,-43.0)
	if t < BURST_RELEASE:
		var charge := smoothstep(0.0,BURST_RELEASE,t)
		_draw_burst_coils(at,t,charge)
		for i in range(7):
			var f := float(i)/7.0
			var angle := f*TAU+t*8.0
			var r := lerpf(42.0,4.0,charge)
			var v := Vector2.from_angle(angle)
			var following := Vector2.from_angle(angle-0.48)
			ray(hand+following*r*1.31, hand+v*r, charge*0.65+0.15, 1.5, GOLD)
		flare(hand, lerpf(3.0, 19.0,charge), charge*0.90, GOLD)
		flare(eyes, 9.0, smoothstep(0.42,0.94,charge)*0.85, CORE)
		return
	var expansion := clampf((t-BURST_RELEASE)/0.71,0.0,1.0)
	_draw_burst_ignition(at,d,t-BURST_RELEASE)
	var ease_out := 1.0-pow(1.0-expansion,2.3)
	var fade := 1.0-smoothstep(0.1,1.0,expansion)
	var center := at + Vector2(0,-21.0)
	var radius := lerpf(14.0, 121.0, ease_out)
	for i in range(7):
		var heading := float(i) * TAU/7.0 + t*2.0
		arc(center, radius, heading, heading+0.58, ORANGE,fade*0.94,3.4)
		arc(center, radius-5.0, heading+0.07, heading+0.49, GOLD,fade*0.90,1.70)
		if expansion < 0.62:
			var v := Vector2.from_angle(heading + 0.15)
			ray(center+v*radius*0.69,center+v*radius*1.13,fade*0.63,2.35,GOLD)
	flare(eyes, 15.0, 1.0-smoothstep(0.025,0.17, t-BURST_RELEASE), CORE)
	if expansion <= 0.31:
		flare(center, lerpf(17.0,47.0,expansion), (1.0-expansion/0.31)*0.76,GOLD)

func _draw_burst_coils(at: Vector2, age: float, focus: float) -> void:
	var strength := smoothstep(0.0,0.08,age)
	var hub := at+Vector2(0,14.0-hover_lift)
	for i in range(2):
		var orbit := PackedVector2Array()
		for p in range(13):
			var u := float(p)/12.0
			var theta := float(i)*PI+age*11.0+u*2.43
			var radius := lerpf(30.0,53.0,u)*(0.8+focus*0.20)
			orbit.append(hub+Vector2(cos(theta)*radius,sin(theta)*radius*0.42-u*31.0))
		draw_polyline(orbit,Color(CRIMSON_INK,strength*0.83),7.0-1.0*i,true)
		draw_polyline(orbit,Color(CRIMSON_EDGE,strength*0.92),2.8-0.3*i,true)

func _draw_burst_ignition(at: Vector2, heading: float, age: float) -> void:
	var strength := 1.0-smoothstep(0.10,0.36,age)
	if strength <= 0.02:
		return
	var climb := smoothstep(0.0,0.13,age)
	for i in range(4):
		var n := float(i)-1.5
		var base := at+Vector2(n*15.0,35.0-hover_lift)
		var height := lerpf(26.0,102.0-absf(n)*15.0,climb)
		var bend := base+Vector2(n*4.0+heading*3.0,-height*0.53)
		var tip := base+Vector2(n*8.0+heading*7.0,-height)
		tapered_flame(base,bend,tip,11.0,Color(CRIMSON_INK,strength*0.58))
		tapered_flame(base,bend,tip,7.0,Color(CRIMSON_EDGE,strength*0.76))
		tapered_flame(base,bend,bend.lerp(tip,0.83),2.6,Color(ROSE_CORE,strength*0.68))

func flare(at: Vector2, r: float, gain: float, tint: Color) -> void:
	if gain <= 0.0 or r <= 0.02:
		return
	draw_circle(at,r*0.85,Color(tint,gain*0.17),true,-1,true)
	draw_circle(at,r*0.39,Color(tint,gain*0.39),true,-1,true)
	var points := PackedVector2Array([
		at+Vector2(-r,0),at+Vector2(-r*0.19,-r*0.14),at+Vector2(0,-r*0.65),at+Vector2(r*0.19,-r*0.14),
		at+Vector2(r,0),at+Vector2(r*0.19,r*0.14),at+Vector2(0,r*0.65),at+Vector2(-r*0.19,r*0.14)
	])
	draw_colored_polygon(points,Color(CORE.lerp(tint,0.18),gain))
