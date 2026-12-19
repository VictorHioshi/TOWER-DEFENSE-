extends Node2D
## Local training-kit rules for Alise. Drawn effects are separate from confirmed damage.
signal ability_fx(id: StringName, origin: Vector2, target: Vector2, direction: float)

const BURST_DURATION := 9.0
const SHIELD_DURATION := 4.1
const RELOAD_DURATION := 3.2
const COOLDOWNS := {
	&"reticula": 4.8, &"ascuas": 7.5, &"recarga": 9.5, &"danza": 5.8,
	&"ejecucion": 9.2, &"escudo": 11.0, &"burst": 13.0,
	&"rafaga": 2.2, &"embestida": 3.1
}

var meter := 60.0
var burst_left := 0.0
var shield_left := 0.0
var reload_left := 0.0
var _base_fire_lock := 0.0
var _cooldowns: Dictionary = {}
var _pending: Array[Dictionary] = []
var _dash_left := 0.0
var _dash_at := Vector2.ZERO
var _dash_hit: Dictionary = {}
@onready var motor = get_parent()

func cooldown_left(id: StringName) -> float:
	return _cooldowns.get(id, 0.0)

func register_damage(amount: int) -> void:
	if amount > 0 and burst_left <= 0.0:
		meter = clampf(meter + float(amount) * 0.54, 0.0, 100.0)

func attack_interval(base_interval: float) -> float:
	return base_interval * 0.74 if reload_left > 0.0 else base_interval

func allows_base_fire() -> bool:
	return _base_fire_lock <= 0.0

func base_shot_started(interval: float) -> void:
	# The shared lock prevents weapon switching from bypassing Recarga's cadence.
	if reload_left > 0.0:
		_base_fire_lock = maxf(_base_fire_lock, interval)

func absorb_hit() -> bool:
	if shield_left <= 0.0:
		return false
	shield_left = 0.0
	return true

func try_cast(id: StringName) -> bool:
	if not COOLDOWNS.has(id) or cooldown_left(id) > 0.0 or _is_hitstopped():
		return false
	if (id == &"rafaga" or id == &"embestida") and burst_left <= 0.0:
		return false
	if id == &"burst" and (meter < 100.0 or burst_left > 0.0):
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
			origin = muzzle
			var boss = _aimed_target(muzzle, direction, 500.0, 105.0)
			at = boss.global_position + Vector2(0, -72) if boss != null else muzzle + Vector2(direction * 500, 0)
			if boss != null:
				_hurt(boss, 36, at, direction, 2)
		&"ascuas":
			var boss = _aimed_target(center, direction, 535.0, 285.0)
			at = boss.global_position if boss != null else Vector2(center.x + direction * 225.0, _floor_y(center.y + 50.0))
			for i in range(4):
				_pending.append({"left": 0.34 + i * 0.17, "id": id, "at": at, "dir": direction})
		&"recarga":
			reload_left = RELOAD_DURATION
			for offence in [&"reticula", &"ascuas", &"danza", &"ejecucion"]:
				var remaining := cooldown_left(offence)
				if remaining > 0.0:
					_cooldowns[offence] = maxf(0.0, remaining - 1.5)
		&"danza":
			_area_damage(center, 148.0, 120.0, 32, direction, false, true)
		&"ejecucion":
			var boss = _aimed_target(center, direction, 255.0, 110.0)
			at = boss.global_position + Vector2(0, -48.0) if boss != null else center + Vector2(direction * 174.0, 0)
			_pending.append({"left": 0.25, "id": id, "at": at, "dir": direction})
		&"escudo":
			shield_left = SHIELD_DURATION
		&"burst":
			meter = 0.0
			burst_left = BURST_DURATION
		&"rafaga":
			origin = muzzle
			at = muzzle + Vector2(direction * 460.0, 0)
			_base_fire_lock = maxf(_base_fire_lock, 0.19)
			_spawn_charged_shot(muzzle - Vector2(0, 9), direction)
			_spawn_charged_shot(muzzle + Vector2(0, 7), direction)
		&"embestida":
			at = center + Vector2(direction * 205.0, 0)
			_dash_at = center + Vector2(0, -22.0)
			_dash_left = 0.24
			_dash_hit.clear()
	ability_fx.emit(id, origin, at, direction)
	return true

func _is_hitstopped() -> bool:
	return is_instance_valid(motor.combat_fx) and motor.combat_fx.is_hitstopped()

func _aimed_target(at: Vector2, direction: float, reach: float, height: float):
	var target = null
	var closest := INF
	for boss in get_tree().get_nodes_in_group(&"training_boss"):
		if boss.hp <= 0:
			continue
		var delta: Vector2 = boss.global_position + Vector2(0, -72) - at
		var forward := delta.x * direction
		if forward < -20.0 or forward > reach or absf(delta.y) > height:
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

func _spawn_charged_shot(at: Vector2, direction: float) -> void:
	var shot := preload("res://training_shot.gd").new()
	shot.kind = 2
	shot.damage_override = 26
	shot.crimson_enhanced = true
	shot.direction = direction
	shot.skill_source = self
	motor.get_parent().add_child(shot)
	shot.global_position = at

func _hurt(boss: Node2D, damage: int, at: Vector2, direction: float, kind: int) -> void:
	var before: int = boss.hp
	if boss.accept_damage(damage):
		register_damage(before - boss.hp)
		if is_instance_valid(motor.combat_fx):
			motor.combat_fx.impact(at, direction, kind)

func _area_damage(at: Vector2, radius: float, vertical: float, damage: int, direction: float, finisher: bool, radial: bool = false) -> void:
	for boss in get_tree().get_nodes_in_group(&"training_boss"):
		var hit_at: Vector2 = boss.global_position + Vector2(0, -55)
		var offset := hit_at - at
		if absf(offset.x) > radius or absf(offset.y) > vertical or boss.hp <= 0:
			continue
		if radial and Vector2(offset.x / radius, offset.y / vertical).length_squared() > 1.0:
			continue
		var finisher_damage := 27 if finisher and boss.hp <= floori(float(boss.MAX_HP) * 0.25) else 0
		_hurt(boss, damage + finisher_damage, hit_at, direction, 2 if finisher else 0)

func _physics_process(delta: float) -> void:
	if _is_hitstopped():
		return
	for id in _cooldowns.keys():
		_cooldowns[id] = maxf(0.0, cooldown_left(id) - delta)
	burst_left = maxf(0.0, burst_left - delta)
	shield_left = maxf(0.0, shield_left - delta)
	reload_left = maxf(0.0, reload_left - delta)
	_base_fire_lock = maxf(0.0, _base_fire_lock - delta)
	for i in range(_pending.size() - 1, -1, -1):
		var pulse := _pending[i]
		pulse.left -= delta
		if pulse.left > 0.0:
			continue
		_pending.remove_at(i)
		if pulse.id == &"ascuas":
			_area_damage(pulse.at, 108.0, 115.0, 11, pulse.dir, false)
		elif pulse.id == &"ejecucion":
			_area_damage(pulse.at, 82.0, 88.0, 42, pulse.dir, true)
	if _dash_left > 0.0:
		_dash_left = maxf(0.0, _dash_left - delta)
		var here: Vector2 = motor.global_position + Vector2(0, -22)
		for boss in get_tree().get_nodes_in_group(&"training_boss"):
			var entity: int = boss.get_instance_id()
			if _dash_hit.has(entity):
				continue
			var before: int = boss.hp
			if boss.hit_segment(_dash_at, here + Vector2(motor.facing * 22.0, 0), 58):
				_dash_hit[entity] = true
				register_damage(before - boss.hp)
				if is_instance_valid(motor.combat_fx):
					motor.combat_fx.impact(here, motor.facing, 2)
		_dash_at = here
		if motor.state != &"dash":
			_dash_left = 0.0
