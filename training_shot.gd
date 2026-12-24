extends Node2D
const RifleLook := preload("res://rifle_shot_presentation.gd")
var direction := 1.0
var shot_pitch := 0.0
var _elevated_velocity := Vector2.ZERO
var kind := 0
var life := 0.65
var visual_launch_offset := Vector2.ZERO
var visual_age := 0.0
var damage_override := 0
var damage_kind := &"physical"
var _resolved_damage := 0
var _critical := false
var crimson_enhanced := false
var infernal_round := false
var infernal_distance := 0.0
var skill_source: Node
var combo_source: Node
var combo_serial := 0
var combo_airborne := false
var magazine_power := 1.0
var _body: ColorRect
var weapon_specialized := false
var weapon_mastered := false
var pierced_foe_id := 0
var phantom_cannon := false
var burst_support := false
var dorsal_beam := false
var dorsal_origin := Vector2.ZERO
var cannon_converge_distance := 128.0
var cannon_start := Vector2.ZERO
var cannon_lane_y := 0.0
var cannon_travel := 0.0
var _cannon_tangent := Vector2.RIGHT
var _follows_nozzle := false
var _cannon_aim_pitch := 0.0
var _manual_lane_x := 0.0
var _manual_lane_slope := 0.0
var _cannon_aim_origin_x := 0.0
var _base_rifle_look := false

func _ready() -> void:
	# Resolve once on launch. Crossing the Burst boundary or passing near a
	# second target never rerolls a round or changes its attack type.
	_resolved_damage = damage_override if damage_override > 0 else [12,6,28][kind]
	if magazine_power > 1.0:
		_resolved_damage = roundi(_resolved_damage*magazine_power)
	if infernal_round:
		_resolved_damage = maxi(_resolved_damage+2,roundi(float(_resolved_damage)*1.35))
		damage_kind = &"fire"
	var progression := get_node_or_null("/root/Progression")
	if progression != null:
		var in_burst: bool = is_instance_valid(skill_source) and skill_source.burst_left > 0.0
		var roll: float = progression.roll()
		_critical = progression.is_critical(roll)
		_resolved_damage = progression.outgoing_damage(_resolved_damage, damage_kind, in_burst, true, roll)
	# Keep the chosen visual even if Burst starts before this round lands.
	if dorsal_beam or burst_support:
		hide() # Collision-only pulses; the single sustained beam owns all drawing.
	_base_rifle_look = kind == 1 and not (is_instance_valid(skill_source) and skill_source.burst_left > 0.0)
	var painter := get_tree().get_first_node_in_group(&"alise_power_fx")
	if not (dorsal_beam or burst_support) and is_instance_valid(painter):
		var golden := magazine_power > 1.0
		var girth: Vector2 = Vector2(104,30) if phantom_cannon else Vector2(170,54) if crimson_enhanced else [Vector2(118,34),Vector2(104,24),Vector2(168,56)][kind]
		_body = painter.round_plate(&"dorada" if golden or kind == 2 else &"carmesi",girth*(1.25 if infernal_round else 1.0),direction)
		_body.scale = Vector2(direction*0.3,1.0)
		add_child(_body)
	if shot_pitch > 0.0:
		_elevated_velocity = Vector2(direction*cos(shot_pitch),-sin(shot_pitch)) * (1500.0 if kind == 1 else 1150.0)

func configure_cannon_path(origin: Vector2, lane_y: float) -> void:
	_follows_nozzle = true
	cannon_start = origin
	cannon_lane_y = lane_y
	global_position = origin
	_cannon_tangent = Vector2(direction, 0.0)
	reset_physics_interpolation()

# Copy the launch intention, never a target: the curves can still miss.
func aim_cannon_lane(muzzle: Vector2, pitch: float) -> void:
	_cannon_aim_origin_x = muzzle.x
	_cannon_aim_pitch = pitch
	cannon_converge_distance = minf(cannon_converge_distance, 80.0)

# Manual Ráfaga locks a straight line only; no target reference/homing.
func aim_manual_crimson_lane(muzzle_x: float, aim: Vector2) -> void:
	_manual_lane_x = muzzle_x
	var forward := maxf(1.0,(aim.x-muzzle_x)*direction)
	_manual_lane_slope = clampf((aim.y-cannon_lane_y)/forward,-1.0,1.0)*direction

func _cannon_height_at(x: float) -> float:
	if crimson_enhanced:
		return cannon_lane_y+_manual_lane_slope*(x-_manual_lane_x)
	if is_zero_approx(_cannon_aim_pitch):
		return cannon_lane_y
	var advance := (x - _cannon_aim_origin_x) * direction
	var speed := 1500.0 if kind == 1 else 1150.0
	var seconds := advance / (speed * cos(_cannon_aim_pitch))
	var gravity: float = [190.0, 0.0, 300.0][kind]
	return cannon_lane_y - speed * sin(_cannon_aim_pitch) * seconds + 0.5 * gravity * seconds * seconds

func _physics_process(delta: float) -> void:
	var fx := get_tree().get_first_node_in_group(&"aod_combat_fx")
	if is_instance_valid(fx) and fx.is_hitstopped():
		return
	visual_age += delta
	_carry_body()
	var drawing := not (dorsal_beam or burst_support)
	if drawing and visual_age <= 0.095:
		queue_redraw()
	var previous := global_position
	if _follows_nozzle:
		cannon_travel += (1330.0 if phantom_cannon else 1150.0) * delta
		var bend := smoothstep(0.0, cannon_converge_distance, cannon_travel)
		var x := cannon_start.x + direction * cannon_travel
		global_position = Vector2(x, lerpf(cannon_start.y, _cannon_height_at(x), bend))
		_cannon_tangent = (global_position - previous).normalized()
		if drawing:
			queue_redraw()
	else:
		if shot_pitch > 0.0:
			global_position += _elevated_velocity * delta
			# A slight fantastical arc by class, never target seeking.
			_elevated_velocity.y += [190.0,0.0,300.0][kind] * delta
			if drawing:
				queue_redraw()
		else:
			position.x += direction * (1500.0 if kind == 1 else 1150.0) * delta
		if infernal_round:
			infernal_distance += global_position.distance_to(previous)
			if drawing:
				queue_redraw()
	var opponents := get_tree().get_nodes_in_group(&"training_boss")
	# Traversal order within a group isn't how a swept shot meets actors.
	# Rank only when needed; the hit method remains the authority on damage.
	if opponents.size() > 1:
		# Compute each range once instead of rerunning four segment tests
		# inside every comparator for every cannon round in a crowded wave.
		var order: Dictionary = {}
		var entries: Array[Node] = []
		for enemy in opponents:
			var range_to := _segment_entry(enemy,previous,global_position)
			if not is_inf(range_to):
				order[enemy] = range_to
				entries.append(enemy)
		entries.sort_custom(func(a: Node, b: Node) -> bool: return order[a] < order[b])
		opponents = entries
	var piercing := kind == 1 and weapon_specialized and combo_serial > 0
	for boss in opponents:
		if pierced_foe_id != 0 and boss.get_instance_id() == pierced_foe_id:
			continue
		var second := pierced_foe_id != 0
		var before: int = boss.hp
		var can_use_link := not second and is_instance_valid(combo_source)
		var finisher: bool = can_use_link and combo_source.is_finisher(boss, kind, combo_serial)
		var damage: int = combo_source.finisher_damage(_resolved_damage) if finisher else _resolved_damage
		if second:
			damage = maxi(1,roundi(float(_resolved_damage)*0.55))
		var bonus: int = skill_source.mark_bonus(boss,combo_serial) if not second and combo_serial > 0 and is_instance_valid(skill_source) else 0
		damage += bonus
		var is_magnum := kind == 2 and weapon_specialized and combo_serial > 0
		if is_magnum and boss.has_method(&"armor_protecting") and boss.armor_protecting():
			damage += 9
		var rupture: bool = is_magnum and weapon_mastered and boss.has_method(&"check_mastery_magnum_opening") and boss.check_mastery_magnum_opening()
		if not boss.hit_segment(previous, global_position, damage):
			continue
		var impact_at := previous.lerp(global_position, 0.65)
		var dealt: int = before-boss.hp
		var presenter := get_node_or_null("/root/VFXManager")
		if phantom_cannon:
			if is_instance_valid(skill_source):
				skill_source.confirm_cannon_hit(impact_at, direction)
			if is_instance_valid(presenter):
				presenter.cannon_fire_number(boss,impact_at,dealt,direction,_critical)
		elif dealt > 0:
			if crimson_enhanced and is_instance_valid(skill_source):
				skill_source.confirm_volley_damage()
			if can_use_link:
				var ally := combo_source.get_parent().get("team_companion") as Node2D
				if is_instance_valid(ally):
					ally.confirm_alise_hit(boss,combo_serial)
				combo_source.accept(boss,kind,combo_airborne,combo_serial,finisher)
				if finisher:
					combo_source.get_parent().combat_sound.cue(3)
			if is_instance_valid(skill_source):
				if bonus > 0:
					skill_source.spend_mark(boss,combo_serial,impact_at,direction)
				elif piercing and not second and combo_airborne and weapon_mastered:
					skill_source.apply_rifle_mastery_mark(boss,combo_serial)
				if not second:
					skill_source.register_damage(dealt)
					if finisher and kind == 0 and weapon_mastered:
						skill_source.mastery_pistol_charge()
			if rupture and boss.hp > 0:
				boss.break_armor_from_opening()
			if is_instance_valid(fx) and not second:
				fx.impact(impact_at,direction,kind,false,dorsal_beam)
				if finisher:
					fx.finisher(impact_at,direction) # After impact(): it enlarges that spark.
			if is_instance_valid(presenter):
				presenter.flash_enemy(boss,0.45 if second else 1.0)
				presenter.damage_number(impact_at+Vector2(0,-31),dealt,(kind == 2 or _critical) and not second,_critical,damage_kind == &"fire")
				if finisher or rupture:
					presenter.play_vfx(&"energy",impact_at,direction<0.0)
		if piercing and not second and dealt > 0:
			pierced_foe_id = boss.get_instance_id()
			continue
		queue_free()
		return
	life -= delta
	if life <= 0.0:
		queue_free()
static func _segment_entry(actor: Node, a: Vector2, b: Vector2) -> float:
	if actor.hp <= 0:
		return INF
	var ray := b-a
	if actor.has_method("projectile_hitbox"):
		var rect: Rect2 = actor.projectile_hitbox()
		if rect.has_point(a):
			return 0.0
		# One slab intersection instead of four edge allocations/tests.
		var low := 0.0
		var high := 1.0
		for axis in 2:
			if absf(ray[axis]) < 0.00001:
				if a[axis] < rect.position[axis] or a[axis] > rect.end[axis]:
					return INF
				continue
			var t0 := (rect.position[axis]-a[axis])/ray[axis]
			var t1 := (rect.end[axis]-a[axis])/ray[axis]
			low = maxf(low,minf(t0,t1))
			high = minf(high,maxf(t0,t1))
			if low > high:
				return INF
		return ray.length_squared()*low*low

	var center: Vector2 = actor.aim_point() if actor.has_method("aim_point") else actor.global_position
	var distance_on_ray := maxf(0.0,(center-a).dot(ray.normalized()))
	return distance_on_ray * distance_on_ray

## The burning round follows the lane; its wake opens over the first instants.
func _carry_body() -> void:
	if not is_instance_valid(_body):
		return
	var way := _cannon_tangent if _follows_nozzle else _elevated_velocity.normalized() if shot_pitch > 0.0 else Vector2(direction,0.0)
	var settle := visual_launch_offset*(1.0-smoothstep(0.0,0.08,visual_age))
	_body.position = settle-_body.pivot_offset
	_body.scale = Vector2(lerpf(0.3,1.0,smoothstep(0.0,0.07,visual_age)),1.0)
	_body.rotation = way.angle()
