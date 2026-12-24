extends Node2D
## Local training-kit rules for Alise. Drawn effects are separate from confirmed damage.
signal ascuas_impact
signal ability_fx(id: StringName, origin: Vector2, target: Vector2, direction: float)
signal cannon_volley(a: Vector2, b: Vector2, direction: float)
signal cannon_hit(at: Vector2, direction: float)
signal shield_guarded(at: Vector2, direction: float)
signal infernal_shot(muzzle: Vector2, direction: float, weapon: int)
signal input_cast_resolved(id: StringName, outcome: int, reason: String)
signal rush_contact(at: Vector2, direction: float)
signal burst_judgement(from: Vector2, direction: float, charging: bool)
signal reticle_round(a: Vector2, b: Vector2, d: float, index: int, hit: bool)

const INPUT_REJECTED := 0
const INPUT_QUEUED := 1
const INPUT_CAST := 2
const INPUT_BUFFER := 0.17
const ASCUAS_RADIUS := 108.0
const SCORCH_RADIUS := 102.0
const SCORCH_LIFE := 2.65
const MARK_DURATION := 3.1

## Damage to meter. A full Burst now asks for about 700 dealt, not 185.
const METER_GAIN := 0.14
const JUDGEMENT_WARNING := 0.45
const JUDGEMENT_DAMAGE := 150
const JUDGEMENT_REACH := 660.0
const PERFECT_GUARD := 0.30

const RETICLE_BEATS := [0.25, 0.36, 0.47, 0.60]
const RETICLE_DAMAGE := [7, 7, 7, 15]
const RETICLE_REACH := 500.0
const RETICLE_HEIGHT := 105.0
const BURST_DURATION := 9.0
const BURN_RATE := 0.015
const BURN_BEATS := 9
const SHIELD_DURATION := 4.1
const SHIELD_FINALE_EXTENSION := 1.8
const VOLLEY_DAMAGE := 34
const RUSH_DAMAGE := 74
const RUSH_HALF_HEIGHT := 61.0
const RUSH_LEAD := 42.0
const RELOAD_DURATION := 3.2
const CANNON_COUNT := 2
const DORSAL_ART = preload("res://crimson_dorsal_art.gd")
var dorsal_clock := 0.0
var dorsal_shot_age := 100.0
var dorsal_pitch := 0.0
var dorsal_direction := 1.0
var dorsal_held := false
var dorsal_stream_age := 100.0
var dorsal_contact := Vector2.INF
const DORSAL_TAP_VISIBLE := 0.13

const CANNON_PASSIVE_DAMAGE := 3
const CANNON_LIFETIME := 0.52
const CANNON_CONVERGENCE := 128.0
const BASE_SKILLS: Array[StringName] = [&"reticula",&"ascuas",&"recarga",&"danza",&"ejecucion",&"escudo"]
const COOLDOWNS := {
	&"reticula": 4.8, &"ascuas": 7.5, &"recarga": 9.5, &"danza": 5.8,
	&"ejecucion": 9.2, &"escudo": 11.0, &"burst": 13.0,
	&"rafaga": 2.2, &"embestida": 3.1
}

var meter := 60.0
var burst_left := 0.0
var execution_age := 10.0
## Campaign strength. Above 1 the powers also throw foes off their feet.
var might := 1.0
var shield_age := 10.0
var _volley_followup_left := 0.0
var _burst_volley_used := false
# One snapshot shared by the timed status and the existing CrimsonArt pass.
# No per-enemy scenes, spawns or timers.
var burn_targets: Dictionary = {}
var burn_elapsed := 0.0
var burn_beats := 0
var shield_left := 0.0
var shield_charges := 0
var reload_left := 0.0
var _base_fire_lock := 0.0
var _cannon_clock := 0.0
var _cannon_recoil_age := 1.0
var _cannon_recoil_power := 1.0
var _reticle_target: WeakRef
var _reticle_dir := 1.0
var _reticle_index := -1
var _reticle_burst := false
var _reticle_roll := 1.0
var _dash_roll := 1.0
var _reticle_elapsed := 0.0
var _reticle_point := Vector2.ZERO
var rafaga_nozzles := PackedVector2Array()
var queued_skill: StringName = &""
var _input_queue_left := 0.0
var ascuas_floor := Vector2.ZERO
var scorch_at := Vector2.ZERO
var scorch_left := 0.0
var scorch_burst := false
var scorch_clock := 0.0
var mark_left := 0.0
var mark_target: WeakRef
var mark_power := 0
var mark_first_serial := 0
var dance_left := 0.0
var counter_left := 0.0
var _cooldowns: Dictionary = {}
var _pending: Array[Dictionary] = []
var _dash_left := 0.0
var _dash_at := Vector2.ZERO
var _dash_hit: Dictionary = {}
@onready var motor = get_parent()
@onready var _progression := get_node_or_null("/root/Progression")
@onready var infernal_sfx := get_node_or_null("InfernalReloadSFX") as AudioStreamPlayer

func _ready() -> void:
	ability_fx.connect(_present_reload_sound)

func _present_reload_sound(id: StringName, _at: Vector2, _end: Vector2, _direction: float) -> void:
	# El audio Dummy de Godot 4.4 no consume WAV en pruebas headless de tiempo fijo.
	if id == &"recarga" and is_instance_valid(infernal_sfx) and DisplayServer.get_name() != "headless":
		infernal_sfx.play()

func _exit_tree() -> void:
	if is_instance_valid(infernal_sfx):
		infernal_sfx.stop()


func _stat_roll() -> float:
	return _progression.roll() if _progression != null else 1.0

func _is_critical(roll: float) -> bool:
	return _progression != null and _progression.is_critical(roll)

func _stat_damage(amount: int, kind: StringName, in_burst: bool, roll: float) -> int:
	amount = roundi(amount*might)
	return _progression.outgoing_damage(amount, kind, in_burst, true, roll) if _progression != null else amount

func cooldown_left(id: StringName) -> float:
	return _cooldowns.get(id, 0.0)

func register_damage(amount: int) -> void:
	if amount > 0 and burst_left <= 0.0:
		meter = clampf(meter + float(amount) * METER_GAIN, 0.0, 100.0)

func attack_interval(base_interval: float) -> float:
	return base_interval * 0.74 if reload_left > 0.0 else base_interval

func allows_base_fire() -> bool:
	return _base_fire_lock <= 0.0

func base_shot_started(interval: float) -> void:
	# The shared lock prevents weapon switching from bypassing Recarga's cadence.
	if reload_left > 0.0:
		_base_fire_lock = maxf(_base_fire_lock, interval)

func dorsal_channel_active() -> bool:
	if burst_left <= 0.0 or motor.health <= 0 or motor.dash_left > 0.0 or motor.facing != dorsal_direction:
		return false
	# A held channel stays open across damage pulses, even if the next
	# scheduled tick is delayed by recoil, hitstop or a slow render frame.
	return dorsal_shot_age < DORSAL_TAP_VISIBLE or (dorsal_held and dorsal_shot_age < 100.0)

func sync_dorsal_intent(held: bool, direction: float, pitch: float) -> void:
	if held and not dorsal_held and dorsal_shot_age >= DORSAL_TAP_VISIBLE:
		# A genuinely new press must wait for its first accepted shot.
		dorsal_shot_age = 100.0
		dorsal_stream_age = 100.0
	dorsal_held = held
	if held and burst_left > 0.0 and dorsal_shot_age < 100.0:
		dorsal_direction = direction
		dorsal_pitch = pitch

func dorsal_gesture_age() -> float:
	# One command per channel opening, not the cadence of damage ticks.
	return dorsal_stream_age if dorsal_channel_active() else 100.0

func dorsal_aim_end(direction: float, pitch: float) -> Vector2:
	var origin: Vector2 = motor.global_position + Vector2(40.0*direction,-25.0+(motor.CROUCH_MUZZLE_DROP if motor.is_crouching else 0.0))
	var speed := 1500.0 if motor.weapon == 1 else 1150.0
	var gravity: float = [190.0,0.0,300.0][motor.weapon] if pitch > 0.0 else 0.0
	var heading := Vector2(direction*cos(pitch),-sin(pitch))*speed
	var foes := get_tree().get_nodes_in_group(&"training_boss")
	var previous := origin
	var steps := 6 if pitch > 0.0 else 1
	for i in range(1,steps+1):
		var t := 0.65*float(i)/steps
		var next := origin+heading*t+Vector2(0,gravity*0.5*t*t)
		var nearest := INF
		for actor in foes:
			if actor.hp <= 0:
				continue
			var bounds: Rect2 = actor.projectile_hitbox() if actor.has_method("projectile_hitbox") else Rect2(actor.global_position+Vector2(-52,-148),Vector2(104,148))
			var entry := _dorsal_segment_entry(previous,next,bounds)
			nearest = minf(nearest,entry)
		if nearest != INF:
			return previous.lerp(next,nearest)
		previous = next
	return previous

static func _dorsal_segment_entry(a: Vector2,b: Vector2,rect: Rect2) -> float:
	var low := 0.0
	var high := 1.0
	var delta := b-a
	for axis in range(2):
		if absf(delta[axis]) < 0.0001:
			if a[axis] < rect.position[axis] or a[axis] > rect.end[axis]:
				return INF
			continue
		var from := (rect.position[axis]-a[axis])/delta[axis]
		var until := (rect.end[axis]-a[axis])/delta[axis]
		low = maxf(low,minf(from,until))
		high = minf(high,maxf(from,until))
		if low > high:
			return INF
	return low

func dorsal_cannon_pose(direction: float) -> Transform2D:
	var rig := motor.get_node_or_null("Rig") as Node2D
	var lift := 0.0 if rig == null else float(rig.get("burst_hover_offset"))
	var upright: float = 13.0 if motor.is_crouching else 0.0
	var body: Vector2 = motor.global_position + Vector2(-35.0 * direction,
		-62.0-lift*0.72+upright+sin(dorsal_clock*5.0)*3.5)
	var pose := Transform2D(-0.045*direction,Vector2(direction,1.0),0.0,body)
	var live := direction == dorsal_direction and dorsal_channel_active()
	if live:
		var nozzle := pose * DORSAL_ART.BARREL
		var cue := smoothstep(0.0,0.06,dorsal_stream_age)
		var aim := (0.16-dorsal_pitch*0.91)*cue*direction
		if dorsal_contact.is_finite():
			var goal := (dorsal_contact-nozzle)*Vector2(direction,1.0)
			aim = clampf(goal.angle()+0.045,-0.83,0.74)*cue*direction
		pose.x = pose.x.rotated(aim)
		pose.y = pose.y.rotated(aim)
		pose.origin = nozzle - pose.basis_xform(DORSAL_ART.BARREL)
	return pose

func trigger_dorsal_shot(direction: float, pitch: float) -> Vector2:
	if not dorsal_channel_active():
		dorsal_stream_age = 0.0
	dorsal_shot_age = 0.0
	dorsal_pitch = pitch
	dorsal_direction = direction
	return dorsal_cannon_pose(direction) * DORSAL_ART.BARREL

func cannon_form() -> int:
	return clampi(motor.weapon, 0, 2)

func cannon_width(index: int) -> float:
	var size: float = [82.0, 118.0, 96.0][cannon_form()]
	return size - 6.0 if index == 0 else size + 8.0

func cannon_height(index: int) -> float:
	var ratio: float = [0.32, 0.26, 0.49][cannon_form()]
	return cannon_width(index) * ratio

func cannon_pose(index: int, direction: float) -> Transform2D:
	var f := float(clampi(index, 0, CANNON_COUNT - 1))
	var bob := sin(_cannon_clock * 5.3 + f * 2.2) * 5.0
	var form := cannon_form()
	var lift := 0.0
	var rig := motor.get_node_or_null("Rig") as Node2D
	if rig != null and motor.state != &"dash":
		lift = float(rig.get("burst_hover_offset"))
	var side := lerpf(-70.0, 55.0, f) + (4.0 if form == 1 else 0.0)
	var at: Vector2 = motor.global_position + Vector2(side * direction, -129.0 - f * 22.0 + bob - lift * 0.72)
	return Transform2D((-0.11 + 0.09 * f) * direction, Vector2(direction, 1.0), 0.0, at)

func cannon_nozzle(index: int, direction: float) -> Vector2:
	# Nozzle pivot matches the supplied artwork rather than the cannon's center.
	return cannon_pose(index, direction) * Vector2(cannon_width(index) * 0.48, 0.0)

# Presentation only. Launch timing, paths and nozzle positions all use cannon_pose.
func cannon_recoil(index: int) -> float:
	if burst_left <= 0.0:
		return 0.0
	var time := _cannon_recoil_age
	var near := index == 0
	var settle := 1.0 - smoothstep(0.012 if near else 0.036, 0.094 if near else 0.145, time)
	# Both take the impulse the moment the two shots leave; the far cannon's
	# heavier follow-through comes a beat later without moving its launch point.
	var response := 1.0 if near else lerpf(0.56, 0.94, smoothstep(0.0, 0.026, time))
	return _cannon_recoil_power * settle * response

func cannon_draw_pose(index: int, direction: float) -> Transform2D:
	var pose := cannon_pose(index, direction)
	var muzzle_local := Vector2(cannon_width(index) * 0.48, 0.0)
	var pinned := pose * muzzle_local
	var familiar := float(clampi(index, 0, CANNON_COUNT - 1))
	var drift := sin(2.0 * _cannon_clock * 5.3 + familiar * 2.13) * 0.017
	var held_ray := dorsal_held and dorsal_channel_active()
	var kick := 0.0 if held_ray else cannon_recoil(index) * (0.10 if index == 0 else 0.072)
	var roll := (drift - kick) * direction
	if held_ray and dorsal_contact.is_finite() and pinned.distance_squared_to(dorsal_contact)>25.0:
		# Track the same contact as the visible beam; retain the actual
		# nozzle pivot and all existing projectile collision paths.
		roll = clampf(pose.x.angle_to(dorsal_contact-pinned),-1.02,1.02)+drift*0.20
	pose.x = pose.x.rotated(roll)
	pose.y = pose.y.rotated(roll)
	pose.origin = pinned - pose.basis_xform(muzzle_local)
	return pose

func _cannon_recoils(manual: bool) -> void:
	_cannon_recoil_age = 0.0
	_cannon_recoil_power = 1.18 if manual else 1.0

func normal_shot_fired(muzzle: Vector2, direction: float, pitch: float) -> void:
	if burst_left <= 0.0:
		return
	# These follow a confirmed ordinary shot. They never invoke fire() or a skill.
	var a := cannon_nozzle(0, direction)
	var b := cannon_nozzle(1, direction)
	for index in range(CANNON_COUNT):
		var shot := preload("res://training_shot.gd").new()
		shot.direction = direction
		shot.kind = cannon_form()
		shot.damage_kind = &"fire"
		shot.damage_override = CANNON_PASSIVE_DAMAGE
		shot.life = CANNON_LIFETIME
		shot.phantom_cannon = true
		shot.burst_support = true
		shot.cannon_converge_distance = CANNON_CONVERGENCE
		shot.skill_source = self
		motor.get_parent().add_child(shot)
		shot.configure_cannon_path(a if index == 0 else b, muzzle.y)
		if pitch > 0.0:
			shot.aim_cannon_lane(muzzle, pitch)
	_cannon_recoils(false)
	cannon_volley.emit(a, b, direction)

func confirm_cannon_hit(at: Vector2, direction: float) -> void:
	cannon_hit.emit(at, direction)

func absorb_hit(source: Vector2 = Vector2.INF) -> bool:
	if shield_left <= 0.0:
		return false
	if shield_age <= PERFECT_GUARD:
		# Raised at the last moment: the world stops and the power comes back.
		_cooldowns[&"escudo"] = cooldown_left(&"escudo")*0.4
		meter = clampf(meter+8.0,0.0,100.0) if burst_left <= 0.0 else meter
		if is_instance_valid(motor.combat_fx):
			motor.combat_fx.hitstop_left = maxf(motor.combat_fx.hitstop_left,0.16)
		if is_instance_valid(motor.souls):
			motor.souls._say("BLOQUEO PERFECTO",Color("#fff1c5"))
	shield_charges = maxi(0,shield_charges-1)
	if shield_charges == 0:
		shield_left = 0.0
	var rig := motor.get_node_or_null("Rig") as Node2D
	var lift := float(rig.get("burst_hover_offset")) if rig != null else 0.0
	var hub: Vector2 = motor.global_position + Vector2(0.0, -15.0 - lift)
	var contact := (source - hub).normalized() if source.is_finite() else Vector2(motor.facing, -0.12).normalized()
	if contact.is_zero_approx():
		contact = Vector2(motor.facing, 0.0)
	var side: float = signf(contact.x) if absf(contact.x) > 0.08 else motor.facing
	shield_guarded.emit(hub + contact * 62.0, side)
	# Contact arms a short, directional retaliation. Expiry never attacks.
	_pending.append({"left":0.08,"id":&"contra","at":hub,"dir":side,"burst":burst_left>0.0})
	counter_left = 0.45
	return true

func refresh_equipped_powers() -> void:
	if queued_skill != &"" and not skill_equipped(queued_skill):
		queued_skill = &""
		_input_queue_left = 0.0

func skill_equipped(id: StringName) -> bool:
	var index := BASE_SKILLS.find(id)
	return COOLDOWNS.has(id) and (index < 0 or not motor.fixed_weapon_loadout() or index in motor.equipped_skill_slots)

func skill_on_bar(id: StringName) -> bool:
	return skill_equipped(id) and (id not in [&"rafaga",&"embestida"] or burst_left > 0.0)

# Both ends of a link must be on THIS arena's bar, not in the saved next build.
# The source additionally needs a live cast window, and the target must be usable.
func _can_suggest_link(source: StringName, target: StringName) -> bool:
	return skill_on_bar(source) and skill_on_bar(target) and cast_lock_reason(target).is_empty()

func suggested_link_skill() -> StringName:
	if queued_skill != &"" or motor.health <= 0:
		return &""
	if _volley_followup_left > 0.0 and _can_suggest_link(&"rafaga",&"embestida"):
		return &"embestida"
	if burst_left > 0.0 and not _burst_volley_used and _can_suggest_link(&"burst",&"rafaga"):
		return &"rafaga"
	if reload_left > 0.0 and _reticle_index < 0 and marked_enemy() == null and _can_suggest_link(&"recarga",&"reticula"):
		return &"reticula"
	if scorch_left > 0.0 and motor.global_position.distance_to(scorch_at+Vector2(0,52)) <= SCORCH_RADIUS and _can_suggest_link(&"ascuas",&"danza"):
		return &"danza"
	return &""

func confirm_volley_damage() -> void:
	if burst_left > 0.0:
		_volley_followup_left = 1.7

# Direct callers keep strict single-attempt semantics; only an actual input may queue.
func cast_lock_reason(id: StringName) -> String:
	if not COOLDOWNS.has(id):
		return "Habilidad desconocida"
	if motor.health <= 0:
		return "Alise está fuera de combate"
	if not skill_equipped(id):
		return "Equípala en el árbol"
	if id in [&"rafaga", &"embestida"] and burst_left <= 0.0:
		return "Requiere Crimson Burst activo"
	if id == &"burst":
		if burst_left > 0.0:
			return "Crimson Burst ya está activo"
		if meter < 100.0:
			return "Carga incompleta"
	if cooldown_left(id) > 0.0:
		return "Disponible en %.1fs" % (ceilf(cooldown_left(id)*10.0)*0.1)
	if id == &"embestida":
		if motor.is_crouching:
			return "Ponte de pie para embestir"
		if not motor.is_on_floor() and motor.air_dashes <= 0:
			return "Sin dash aéreo"
		if motor.dash_left > 0.0 or motor.dash_cooldown > 0.0:
			return "Espera a que termine el dash"
	return ""

func request_input_cast(id: StringName) -> int:
	var reason := cast_lock_reason(id)
	if not reason.is_empty():
		input_cast_resolved.emit(id,INPUT_REJECTED,reason)
		return INPUT_REJECTED
	if _is_hitstopped():
		if queued_skill != &"" and queued_skill != id:
			input_cast_resolved.emit(id,INPUT_REJECTED,"Otra habilidad en espera")
			return INPUT_REJECTED
		if queued_skill == &"":
			queued_skill = id
			_input_queue_left = INPUT_BUFFER
		input_cast_resolved.emit(id,INPUT_QUEUED,"Al terminar el impacto")
		return INPUT_QUEUED
	var accepted := try_cast(id,true)
	input_cast_resolved.emit(id,INPUT_CAST if accepted else INPUT_REJECTED,"Activada" if accepted else "No disponible")
	return INPUT_CAST if accepted else INPUT_REJECTED

func _step_input_queue(delta: float, frozen: bool) -> void:
	if queued_skill == &"":
		return
	_input_queue_left -= delta
	if frozen and _input_queue_left > 0.0:
		return
	var id := queued_skill
	queued_skill = &""
	if motor.health <= 0:
		input_cast_resolved.emit(id,INPUT_REJECTED,"Alise está fuera de combate")
		return
	if frozen:
		input_cast_resolved.emit(id,INPUT_REJECTED,"Vuelve a pulsar")
		return
	request_input_cast(id)

func try_cast(id: StringName, input_assist := false) -> bool:
	if _is_hitstopped() or not cast_lock_reason(id).is_empty():
		return false
	if id == &"embestida" and not motor.start_crimson_dash():
		return false
	_cooldowns[id] = COOLDOWNS[id]
	var direction: float = motor.facing
	var center: Vector2 = motor.global_position
	var muzzle := center + Vector2(direction * 35.0, -25.0 + (motor.CROUCH_MUZZLE_DROP if motor.is_crouching else 0.0))
	var at := center
	var origin := center
	match id:
		&"reticula":
			_reticle_dir = direction
			origin = _reticle_muzzle()
			var picked: Node2D = _aimed_target(origin, direction, RETICLE_REACH, RETICLE_HEIGHT)
			if picked == null and input_assist:
				_reticle_dir = -direction
				var rear_origin := _reticle_muzzle()
				picked = _aimed_target(rear_origin,_reticle_dir,RETICLE_REACH,RETICLE_HEIGHT)
				if is_instance_valid(picked):
					direction = _reticle_dir
					origin = rear_origin
				else:
					_reticle_dir = direction
			at = _foe_aim(picked) if is_instance_valid(picked) else origin + Vector2(direction * RETICLE_REACH, 0)
			_reticle_target = weakref(picked) if is_instance_valid(picked) else null
			_reticle_index = 0
			_reticle_burst = burst_left > 0.0
			_reticle_roll = _stat_roll()
			_reticle_elapsed = 0.0
			_reticle_point = at
		&"ascuas":
			var boss: Node2D = _aimed_target(center, direction, 535.0, 285.0)
			if boss == null and input_assist:
				boss = _aimed_target(center,-direction,535.0,285.0)
				if boss != null:
					direction = -direction
			ascuas_floor = boss.global_position if boss != null else Vector2(center.x + direction * 225.0,_floor_y(center.y+50.0))
			var airborne: bool = boss != null and boss.has_method(&"aim_point") and ascuas_floor.y-_foe_aim(boss).y>88.0
			at = _foe_aim(boss) if airborne else ascuas_floor
			var roll := _stat_roll()
			for i in range(4):
				_pending.append({"left": 0.34 + i * 0.17, "id": id, "at": at, "dir": direction, "burst": burst_left > 0.0, "roll": roll, "last": i == 3})
		&"recarga":
			reload_left = RELOAD_DURATION
			for offence in [&"reticula", &"ascuas", &"danza", &"ejecucion"]:
				var remaining := cooldown_left(offence)
				if remaining > 0.0:
					_cooldowns[offence] = maxf(0.0, remaining - 1.5)
		&"danza":
			var roll := _stat_roll()
			dance_left = 0.62
			_area_damage(center, 148.0, 120.0, 32, direction, false, true, &"physical", burst_left > 0.0, roll)
			# The outer two sweeps travel with Alise, not the origin of the cast.
			for i in range(2):
				_pending.append({"left":0.20+float(i)*0.23,"id":&"danza_giro","dir":direction,
					"burst":burst_left>0.0,"roll":roll,"last":i==1})
		&"ejecucion":
			var boss = _aimed_target(center, direction, 255.0, 110.0)
			at = boss.global_position + Vector2(0, -48.0) if boss != null else center + Vector2(direction * 174.0, 0)
			_pending.append({"left": 0.25, "id": id, "at": at, "dir": direction, "burst": burst_left > 0.0, "roll": _stat_roll()})
		&"escudo":
			var upgraded: bool = _progression != null and _progression.get("finale_reward") == &"escudo"
			shield_left = SHIELD_DURATION + (SHIELD_FINALE_EXTENSION if upgraded else 0.0)
			shield_charges = 2 if upgraded else 1
			shield_age = 0.0
		&"burst":
			meter = 0.0
			burst_left = BURST_DURATION
			dorsal_shot_age = 100.0
			dorsal_stream_age = 100.0
			dorsal_contact = Vector2.INF
			dorsal_pitch = 0.0
			_burst_volley_used = false
			_volley_followup_left = 0.0
			_ignite_arena()
		&"rafaga":
			_burst_volley_used = true
			_volley_followup_left = 0.0
			origin = muzzle
			at = muzzle + Vector2(direction * 460.0, 0)
			# Only sample an aim point at cast time; the twin paths can still miss.
			var target: Node2D = _aimed_target(muzzle,direction,530.0,225.0)
			if is_instance_valid(target):
				var aim := _foe_aim(target)
				if (aim.x-muzzle.x)*direction > 27.0:
					at = aim
			_base_fire_lock = maxf(_base_fire_lock, 0.19)
			rafaga_nozzles = PackedVector2Array([cannon_nozzle(0, direction), cannon_nozzle(1, direction)])
			_spawn_charged_shot(rafaga_nozzles[0], muzzle.y - 9.0, direction, muzzle.x, at + Vector2(0,-9.0))
			_spawn_charged_shot(rafaga_nozzles[1], muzzle.y + 7.0, direction, muzzle.x, at + Vector2(0,7.0))
			_cannon_recoils(true)
		&"embestida":
			_volley_followup_left = 0.0
			at = center + Vector2(direction * 205.0, 0)
			_dash_at = center + Vector2(0,-31.0)
			_dash_left = 0.24
			_dash_roll = _stat_roll()
			_dash_hit.clear()
	ability_fx.emit(id, origin, at, direction)
	return true

func _reticle_muzzle() -> Vector2:
	return motor.global_position + Vector2(_reticle_dir * (48.0 if motor.weapon == 1 else 40.0), -25.0 + (motor.CROUCH_MUZZLE_DROP if motor.is_crouching else 0.0))

func _reticle_locked_body(from: Vector2) -> Node2D:
	if _reticle_target == null:
		return null
	var body = _reticle_target.get_ref()
	if not is_instance_valid(body) or not body.is_inside_tree() or body.hp <= 0:
		return null
	var difference: Vector2 = _foe_aim(body) - from
	var forward := difference.x * _reticle_dir
	if forward < -20.0 or forward > RETICLE_REACH or absf(difference.y) > (176.0 if body.has_method(&"aim_point") else RETICLE_HEIGHT):
		return null
	return body

func reticle_aim_point(fallback: Vector2) -> Vector2:
	if _reticle_index < 0:
		return fallback
	var picked := _reticle_locked_body(_reticle_muzzle())
	if is_instance_valid(picked):
		return _foe_aim(picked)
	return _reticle_point

func _step_reticle(delta: float) -> void:
	if _reticle_index < 0:
		return
	_reticle_elapsed += delta
	var due: float = RETICLE_BEATS[_reticle_index]
	if _reticle_elapsed + 0.0001 < due:
		return
	var index := _reticle_index
	var from := _reticle_muzzle()
	var picked := _reticle_locked_body(from)
	var target := _foe_aim(picked) if is_instance_valid(picked) else _reticle_point
	# A lock that was lost never fires through Alise or reacquires a different enemy.
	if not is_instance_valid(picked) and (target.x - from.x) * _reticle_dir < 1.0:
		target = from + Vector2(_reticle_dir*RETICLE_REACH,0.0)
	var final := index == RETICLE_BEATS.size()-1
	var actual := 0
	if is_instance_valid(picked):
		var before: int = picked.hp
		if picked.accept_damage(_stat_damage(RETICLE_DAMAGE[index], &"physical", _reticle_burst, _reticle_roll)):
			actual = before - int(picked.hp)
			if actual > 0:
				register_damage(actual)
				if final and might > 1.0 and picked.has_method(&"toss"):
					picked.toss(1.0,_reticle_dir)
				if final and picked.hp > 0:
					mark_target = weakref(picked)
					mark_left = MARK_DURATION
					mark_power = 32 if _reticle_burst else 24
					mark_first_serial = motor.shot_count+1
	if actual > 0:
		if is_instance_valid(motor.combat_fx):
			motor.combat_fx.precision_contact(picked, target, _reticle_dir, actual, index, final, _is_critical(_reticle_roll))
	_reticle_point = target
	_reticle_index = -1 if final else index+1
	if final:
		_reticle_target = null
	reticle_round.emit(from, target, _reticle_dir, index, actual > 0)

func _is_hitstopped() -> bool:
	return is_instance_valid(motor.combat_fx) and motor.combat_fx.is_hitstopped()

func _foe_aim(foe: Node2D) -> Vector2:
	return foe.aim_point() if foe.has_method(&"aim_point") else foe.global_position+Vector2(0,-72)

func _aimed_target(at: Vector2, direction: float, reach: float, height: float):
	var target = null
	var closest := INF
	for boss in get_tree().get_nodes_in_group(&"training_boss"):
		if boss.hp <= 0:
			continue
		var delta: Vector2 = _foe_aim(boss) - at
		var forward := delta.x * direction
		var vertical := maxf(height,176.0) if reach==RETICLE_REACH and boss.has_method(&"aim_point") else height
		if forward < -20.0 or forward > reach or absf(delta.y) > vertical:
			continue
		var distance := delta.length_squared()
		if distance < closest:
			target = boss
			closest = distance
	return target

func _floor_y(fallback: float) -> float:
	for boss in get_tree().get_nodes_in_group(&"training_boss"):
		return boss.global_position.y
	return fallback

func _spawn_charged_shot(at: Vector2, lane_y: float, direction: float, cast_x: float, aim: Vector2) -> void:
	var shot := preload("res://training_shot.gd").new()
	shot.kind = 2
	shot.damage_override = VOLLEY_DAMAGE
	shot.crimson_enhanced = true
	shot.damage_kind = &"fire"
	shot.cannon_converge_distance = 83.0
	shot.direction = direction
	shot.skill_source = self
	motor.get_parent().add_child(shot)
	shot.configure_cannon_path(at, lane_y)
	shot.aim_manual_crimson_lane(cast_x,aim)

func marked_enemy() -> Node2D:
	var enemy = mark_target.get_ref() if mark_target != null else null
	return enemy if mark_left > 0.0 and is_instance_valid(enemy) and enemy.hp > 0 else null

func mark_bonus(enemy: Node, serial: int) -> int:
	return mark_power if serial >= mark_first_serial and marked_enemy() == enemy else 0

func apply_rifle_mastery_mark(enemy: Node, serial: int) -> void:
	# Do not overwrite the stronger Retícula, extend a live mark, or let a
	# shot that just spent one immediately re-arm it.
	if marked_enemy() != null or enemy.hp <= 0:
		return
	mark_target = weakref(enemy)
	mark_left = 2.6
	mark_power = 16
	mark_first_serial = serial+1

func mastery_pistol_charge() -> void:
	if burst_left <= 0.0:
		meter = clampf(meter+12.0,0.0,100.0)

func spend_mark(enemy: Node, serial: int, at: Vector2, direction: float) -> void:
	if mark_target == null or mark_target.get_ref() != enemy or serial < mark_first_serial or mark_left <= 0.0:
		return
	mark_left = 0.0
	mark_target = null
	ability_fx.emit(&"marca_impacto",at,at,direction)

func _hurt(boss: Node2D, damage: int, at: Vector2, direction: float, kind: int, critical: bool,
		show_number: bool, fire: bool) -> bool:
	var before: int = boss.hp
	if not boss.accept_damage(damage) or boss.hp >= before:
		return false
	register_damage(before - boss.hp)
	if show_number:
		var presenter := get_node_or_null("/root/VFXManager")
		if presenter != null:
			presenter.damage_number(at + Vector2(0,-23),before-boss.hp,kind==2,critical,fire)
	if kind >= 0 and is_instance_valid(motor.combat_fx):
		motor.combat_fx.impact(at, direction, kind)
	return true

func _area_damage(at: Vector2, radius: float, vertical: float, damage: int, direction: float, finisher: bool, radial: bool, kind: StringName, in_burst: bool, roll: float, use_live_height := false, quiet := false, side_only := false, toss := 0.0) -> void:
	var visible_contacts := 0
	var arena: Node = motor.get_parent()
	for boss in get_tree().get_nodes_in_group(&"training_boss"):
		if boss.hp <= 0 or not arena.is_ancestor_of(boss):
			continue
		var hit_at: Vector2 = _foe_aim(boss) if use_live_height and boss.has_method(&"aim_point") else boss.global_position + Vector2(0,-55)
		var offset := hit_at - at
		if absf(offset.x) > radius or absf(offset.y) > vertical or (side_only and offset.x*direction < -7.0):
			continue
		if radial and Vector2(offset.x / radius, offset.y / vertical).length_squared() > 1.0:
			continue
		var target_max: int = boss.max_health() if boss.has_method(&"max_health") else boss.MAX_HP
		var finisher_damage := 0
		if finisher and boss.hp <= floori(float(target_max)*0.25):
			finisher_damage = 27 + mini(18,int(float(target_max-boss.hp)*0.055))
		var impact := -1 if quiet or visible_contacts > 0 else (2 if finisher else 0)
		if _hurt(boss,_stat_damage(damage+finisher_damage,kind,in_burst,roll),hit_at,direction,
				impact,_is_critical(roll),visible_contacts<4,kind!=&"physical"):
			visible_contacts += 1
		if toss > 0.0 and might > 1.0 and boss.has_method(&"toss"):
			boss.toss(toss,direction)

func _update_skill_followups(delta: float) -> void:
	mark_left = maxf(0.0,mark_left-delta)
	if marked_enemy() == null:
		mark_left = 0.0
		mark_target = null
	dance_left = maxf(0.0,dance_left-delta)
	counter_left = maxf(0.0,counter_left-delta)
	if dance_left > 0.0:
		# The spinning coat swats lance blades and feathers out of the air.
		for foe in get_tree().get_nodes_in_group(&"training_boss"):
			if foe.has_method(&"deflect_power"):
				foe.deflect_power(motor.global_position+Vector2(0,-25),138.0)
	if scorch_left <= 0.0:
		return
	scorch_clock += minf(scorch_left,delta)
	scorch_left = maxf(0.0,scorch_left-delta)
	while scorch_clock >= 0.55:
		scorch_clock -= 0.55
		# Actual location is rechecked on every beat; walking out avoids it.
		_area_damage(scorch_at,SCORCH_RADIUS,67.0,12,motor.facing,false,true,&"fire",scorch_burst,1.0,true,true)

## Burst closes with a single beam down the lane she is facing.
func _judge() -> void:
	if motor.health <= 0:
		return
	burst_judgement.emit(motor.global_position,motor.facing,false)
	_area_damage(motor.global_position+Vector2(motor.facing*JUDGEMENT_REACH*0.5,-34.0),JUDGEMENT_REACH*0.5,112.0,
		JUDGEMENT_DAMAGE,motor.facing,false,false,&"fire",true,_stat_roll(),true,false,false,1.4)
	if is_instance_valid(motor.combat_fx):
		motor.combat_fx.shake_left = motor.combat_fx.SHAKE_TIME
		motor.combat_fx.shake_strength = 14.0
	motor.combat_sound.cue(9)

func _ignite_arena() -> void:
	burn_targets.clear()
	burn_elapsed = 0.0
	burn_beats = 0
	var arena: Node = motor.get_parent()
	for enemy in get_tree().get_nodes_in_group(&"training_boss"):
		if enemy.hp <= 0 or not arena.is_ancestor_of(enemy) or not enemy.has_method(&"accept_burn_damage"):
			continue
		var total: int = enemy.max_health() if enemy.has_method(&"max_health") else enemy.MAX_HP
		burn_targets[enemy.get_instance_id()] = {"enemy":weakref(enemy),"cap":total,"last":0,"dealt":0}

func _update_burn(delta: float) -> void:
	if burn_targets.is_empty():
		return
	if burst_left <= 0.0:
		burn_targets.clear()
		return
	burn_elapsed = minf(BURST_DURATION,burn_elapsed+minf(delta,burst_left))
	var due := mini(BURN_BEATS,floori(burn_elapsed+0.0001))
	for key in burn_targets.keys():
		var entry: Dictionary = burn_targets[key]
		var enemy = entry.enemy.get_ref()
		if not is_instance_valid(enemy) or not enemy.is_inside_tree() or enemy.hp <= 0:
			burn_targets.erase(key)
			continue
		if due > burn_beats:
			var total := roundi(float(entry.cap)*BURN_RATE*due)
			var before: int = enemy.hp
			enemy.accept_burn_damage(total-int(entry.dealt))
			entry.last = before-int(enemy.hp)
			entry.dealt = total
			if enemy.hp <= 0:
				burn_targets.erase(key)
	burn_beats = due

func _physics_process(delta: float) -> void:
	_cannon_clock = fposmod(_cannon_clock + delta, TAU / 5.3)
	var frozen := _is_hitstopped()
	_step_input_queue(delta,frozen)
	if frozen:
		return
	_cannon_recoil_age = minf(1.0, _cannon_recoil_age + delta)
	for id in _cooldowns.keys():
		_cooldowns[id] = maxf(0.0, cooldown_left(id) - delta)
	# Tick nine must land before the existing Burst timer is decremented to zero.
	dorsal_clock = fposmod(dorsal_clock+delta,100.0)
	dorsal_shot_age = minf(100.0,dorsal_shot_age+delta)
	dorsal_stream_age = minf(100.0,dorsal_stream_age+delta)
	if dorsal_channel_active():
		dorsal_contact = dorsal_aim_end(dorsal_direction,dorsal_pitch)
	_update_burn(delta)
	var burst_before := burst_left
	burst_left = maxf(0.0, burst_left - delta)
	if burst_before > JUDGEMENT_WARNING and burst_left <= JUDGEMENT_WARNING:
		burst_judgement.emit(motor.global_position,motor.facing,true)
	if burst_before > 0.0 and burst_left <= 0.0:
		_judge()
	execution_age += delta
	shield_age += delta
	if is_instance_valid(motor.combat_sound):
		motor.combat_sound.dorsal_channel(dorsal_channel_active(),delta)
	_volley_followup_left = maxf(0.0, _volley_followup_left - delta)
	shield_left = maxf(0.0, shield_left - delta)
	if shield_left <= 0.0:
		shield_charges = 0
	reload_left = maxf(0.0, reload_left - delta)
	_base_fire_lock = maxf(0.0, _base_fire_lock - delta)
	_step_reticle(delta)
	_update_skill_followups(delta)
	for i in range(_pending.size() - 1, -1, -1):
		var pulse := _pending[i]
		pulse.left -= delta
		if pulse.left > 0.0:
			continue
		_pending.remove_at(i)
		if pulse.id == &"ascuas":
			ascuas_impact.emit()
			_area_damage(pulse.at, ASCUAS_RADIUS, 115.0, 11, pulse.dir, false, false, &"magic", pulse.burst, pulse.roll,true,false,false,1.0 if pulse.last else 0.45)
			if pulse.last:
				scorch_at = ascuas_floor+Vector2(0,-52)
				scorch_burst = pulse.burst
				scorch_left = SCORCH_LIFE
				scorch_clock = 0.0
		elif pulse.id == &"ejecucion":
			execution_age = 0.0
			_area_damage(pulse.at, 82.0, 88.0, 55, pulse.dir, true, false, &"physical", pulse.burst, pulse.roll,true,false,false,1.25)
		elif pulse.id == &"danza_giro":
			var center: Vector2 = motor.global_position+Vector2(0,-36)
			var sweep: int = 27 if pulse.last else 19
			_area_damage(center,148.0,99.0,sweep,pulse.dir,false,true,&"physical",pulse.burst,pulse.roll,true,true,false,0.95 if pulse.last else 0.4)
			ability_fx.emit(&"danza_giro",center,center,pulse.dir)
		elif pulse.id == &"contra":
			_area_damage(pulse.at,149.0,99.0,39,pulse.dir,false,true,&"fire",pulse.burst,1.0,true,true,true,0.9)
			ability_fx.emit(&"contra",pulse.at,pulse.at+Vector2(126*pulse.dir,0),pulse.dir)
	if _dash_left > 0.0:
		_dash_left = maxf(0.0, _dash_left - delta)
		var here: Vector2 = motor.global_position+Vector2(0,-31)
		var lead := here+Vector2(motor.facing*RUSH_LEAD,0)
		var arena: Node = motor.get_parent()
		var strong_contact := not _dash_hit.is_empty()
		for boss in get_tree().get_nodes_in_group(&"training_boss"):
			var entity: int = boss.get_instance_id()
			if boss.hp<=0 or _dash_hit.has(entity) or not arena.is_ancestor_of(boss):
				continue
			var aim := _foe_aim(boss)
			var offset := clampf(aim.y-here.y,-RUSH_HALF_HEIGHT,RUSH_HALF_HEIGHT)
			# Sweep the actual dash path, not the full arena. The enemy's own
			# hitbox and directional guard still decide if this lane connects.
			var end := lead+Vector2(0,offset)
			var before: int = boss.hp
			if boss.hit_segment(_dash_at+Vector2(0,offset),end,_stat_damage(RUSH_DAMAGE,&"physical",true,_dash_roll)):
				_dash_hit[entity] = true
				register_damage(before-boss.hp)
				rush_contact.emit(Vector2(clampf(aim.x,minf(_dash_at.x,end.x),maxf(_dash_at.x,end.x)),end.y),motor.facing)
				if not strong_contact and is_instance_valid(motor.combat_fx):
					strong_contact = true
					motor.combat_fx.impact(end,motor.facing,2)
		_dash_at = here
		if motor.state != &"dash":
			_dash_left = 0.0
