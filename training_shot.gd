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
var weapon_specialized := false
var weapon_mastered := false
var pierced_foe_id := 0
var phantom_cannon := false
var burst_support := false
var dorsal_beam := false
var dorsal_origin := Vector2.ZERO
var dorsal_retiring := false
var dorsal_fade := 0.0
var _dorsal_head := Vector2.ZERO
const DORSAL_PULSE := 0.16
const DORSAL_AFTERIMAGE := 0.075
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
	_base_rifle_look = kind == 1 and not (is_instance_valid(skill_source) and skill_source.burst_left > 0.0)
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
	if dorsal_retiring:
		dorsal_fade = maxf(0.0,dorsal_fade-delta)
		if dorsal_fade <= 0.0:
			queue_free()
		else:
			queue_redraw()
		return
	if dorsal_beam:
		queue_redraw()
	if visual_age <= 0.095 and not visual_launch_offset.is_zero_approx():
		queue_redraw()
	var previous := global_position
	if _follows_nozzle:
		cannon_travel += (1330.0 if phantom_cannon else 1150.0) * delta
		var bend := smoothstep(0.0, cannon_converge_distance, cannon_travel)
		var x := cannon_start.x + direction * cannon_travel
		global_position = Vector2(x, lerpf(cannon_start.y, _cannon_height_at(x), bend))
		_cannon_tangent = (global_position - previous).normalized()
		queue_redraw()
	else:
		if shot_pitch > 0.0:
			global_position += _elevated_velocity * delta
			# A slight fantastical arc by class, never target seeking.
			_elevated_velocity.y += [190.0,0.0,300.0][kind] * delta
			queue_redraw()
		else:
			position.x += direction * (1500.0 if kind == 1 else 1150.0) * delta
		if infernal_round:
			infernal_distance += global_position.distance_to(previous)
			queue_redraw()
	if dorsal_beam:
		_dorsal_head = global_position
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
				fx.impact(impact_at,direction,kind)
			if is_instance_valid(presenter):
				presenter.flash_enemy(boss,0.45 if second else 1.0)
				presenter.damage_number(impact_at+Vector2(0,-31),dealt,(kind == 2 or _critical) and not second,_critical,damage_kind == &"fire")
				if finisher or rupture:
					presenter.play_vfx(&"energy",impact_at,direction<0.0)
		if piercing and not second and dealt > 0:
			pierced_foe_id = boss.get_instance_id()
			continue
		if dorsal_beam and visual_age < DORSAL_PULSE:
			_dorsal_head = impact_at
			dorsal_retiring = true
			dorsal_fade = DORSAL_AFTERIMAGE
			queue_redraw()
		else:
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
		var hit := INF
		var p := rect.position
		var q := rect.end
		var corners := PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y),p])
		for i in 4:
			var entry = Geometry2D.segment_intersects_segment(a,b,corners[i],corners[i+1])
			if entry != null:
				hit = minf(hit, a.distance_squared_to(entry))
		return hit
	var center: Vector2 = actor.aim_point() if actor.has_method("aim_point") else actor.global_position
	var distance_on_ray := maxf(0.0,(center-a).dot(ray.normalized()))
	return distance_on_ray * distance_on_ray

func _draw() -> void:
	if dorsal_beam:
		_draw_dorsal_beam()
		return
	if burst_support and visual_age < 0.032:
		return
	var visual_rotation := 0.0
	if shot_pitch > 0.0:
		visual_rotation = atan2(_elevated_velocity.y,absf(_elevated_velocity.x)) * direction
	draw_set_transform(visual_launch_offset * (1.0-smoothstep(0.0, 0.08, visual_age)),visual_rotation)
	var tint := Color("#ffb45e") if kind == 2 else Color("#b7eaff")
	if phantom_cannon:
		var tail := _cannon_tangent
		draw_line(-tail * 25.0, Vector2.ZERO, Color(1.0, 0.21, 0.14, 0.44), 6.5, true)
		draw_line(-tail * 17.0, tail * 2.0, Color("#ff893c"), 3.1, true)
		draw_line(-tail * 7.5, tail * 2.0, Color("#fff1b4"), 1.7, true)
		draw_circle(Vector2.ZERO, 2.3, Color("#fff6cd"), true, -1.0, true)
		return
	if crimson_enhanced:
		_draw_crimson_comet()
		return
	if infernal_round:
		_draw_infernal_trail()
		return
	if _base_rifle_look:
		RifleLook.draw_projectile(self,direction)
		return
	draw_line(Vector2.ZERO,Vector2(-direction*(28.0 if kind == 2 else 16.0),0),tint,5.0 if kind == 2 else 2.5,true)
	draw_circle(Vector2.ZERO,3.0,tint)


func _draw_dorsal_beam() -> void:
	if visual_age <= 0.0:
		return
	# The visible leading edge is the live swept projectile, not a decorative
	# full-screen hit ray. On a real hit it ends there while the light fades.
	var tip := to_local(_dorsal_head)
	var origin := to_local(dorsal_origin)
	var separation := tip-origin
	var axis := separation.normalized() if separation.length_squared() > 1.0 else Vector2(direction,0)
	var launch := smoothstep(0.012,0.042,visual_age)
	var glow := (1.0-smoothstep(0.091,DORSAL_PULSE,visual_age))*launch
	if dorsal_retiring:
		glow = maxf(glow*0.70, dorsal_fade/DORSAL_AFTERIMAGE*0.90)
	if glow < 0.015:
		var ember := Color("#ff9a52")
		draw_line(tip-axis*28.0,tip,Color(ember,0.65),3.4,true)
		draw_line(tip-axis*12.0,tip,Color("#fff3c5"),1.35,true)
		return
	var n := axis.orthogonal()
	var energy := 1.0-smoothstep(0.04,0.14,visual_age)
	var width: float = [14.0,12.0,16.0][kind] + energy*5.0 + (2.4 if infernal_round else 0.0)
	var span := separation.length()
	var body := smoothstep(0.0,24.0,span)
	var middle := origin.lerp(tip,0.36)
	# White-gold core, layered molten mantle, and contracting side filaments.
	draw_colored_polygon(PackedVector2Array([origin+n*width*0.84,middle+n*width*0.96,tip+axis*2.0,
		middle-n*width*0.96,origin-n*width*0.84]),Color(1.0,0.13,0.16,glow*0.54*body))
	draw_line(origin,tip,Color(1.0,0.28,0.11,glow*0.44),width*1.10,true)
	draw_line(origin,tip,Color(1.0,0.62,0.23,glow*0.92),width*0.60,true)
	draw_line(origin,tip,Color(1.0,0.98,0.78,glow),width*0.27,true)
	if span > 38.0:
		for side in [-1.0,1.0]:
			var filament := PackedVector2Array([origin])
			for i in range(1,8):
				var u := float(i)/8.0
				var strike := (0.84 if i%2 == 0 else 1.26) + sin(visual_age*105.0+float(i)*2.2)*0.25
				filament.append(origin.lerp(tip,u)+n*side*sin(u*PI)*strike*width)
			filament.append(tip)
			draw_polyline(filament,Color(1.0,0.33,0.11,glow*0.41),3.6,true)
			draw_polyline(filament,Color(1.0,0.89,0.55,glow*0.82),1.35,true)
	draw_circle(origin,width*0.74,Color(1.0,0.38,0.15,glow*0.38),true,-1,true)
	draw_circle(origin,width*0.35,Color(1.0,0.94,0.70,glow*0.91),true,-1,true)
	draw_circle(tip,width*0.19,Color(1.0,0.94,0.70,glow),true,-1,true)
	# Decorative ripple only on contact. It never follows a guessed target.
	if dorsal_retiring and dorsal_fade > 0.0:
		var ripple := 1.0 - dorsal_fade/DORSAL_AFTERIMAGE
		var strength := (1.0-ripple) * glow
		draw_set_transform(tip,axis.angle(),Vector2(0.56,1.0))
		draw_arc(Vector2.ZERO,12.0+ripple*26.0,0.0,TAU,23,Color(1.0,0.51,0.19,strength*0.55),4.0,true)
		draw_arc(Vector2.ZERO,12.0+ripple*26.0,0.0,TAU,23,Color(1.0,0.91,0.64,strength*0.88),1.6,true)
		draw_set_transform(Vector2.ZERO)


func _draw_crimson_comet() -> void:
	# The head, tapered wake and filaments align with the projectile's swept curve.
	var f := _cannon_tangent
	var n := f.orthogonal()
	var curl := sin(cannon_travel * 0.096)
	draw_colored_polygon(PackedVector2Array([f*8.0, -f*10.0+n*9.0,
		-f*30.0+n*(5.5+curl*2.2),-f*62.0,-f*28.0-n*(6.5-curl*2.0),-f*11.0-n*8.4]),
		Color(0.96,0.13,0.19,0.63))
	draw_colored_polygon(PackedVector2Array([f*5.0,-f*10.0+n*5.3,
		-f*27.0+n*3.2,-f*44.0,-f*20.0-n*5.1,-f*7.0-n*5.7]),Color("#ff893c"))
	draw_line(-f*28.0, f*5.0, Color("#fff0c5"), 2.4, true)
	for face in [-1.0,1.0]:
		var edge: float = face*(7.1+curl*2.2)
		draw_polyline(PackedVector2Array([f*4.0+n*edge*0.35, -f*11.0+n*edge,
			-f*40.0+n*edge*0.67]), Color(1.0,0.64,0.29,0.78), 1.55, true)
	draw_circle(f*1.8, 3.7, Color("#fff6dc"), true, -1.0, true)


func _draw_infernal_trail() -> void:
	# Trail length is cosmetic and never reaches behind the actual muzzle.
	var width: float = [4.1, 3.3, 6.1][kind]
	var span: float = [73.0, 104.0, 88.0][kind]
	var tail := minf(span, infernal_distance)
	var f := Vector2(direction, 0.0)
	var n := f.orthogonal()
	var pulse := sin(infernal_distance * 0.10)
	if tail > 3.0:
		draw_line(-f*tail, f*5.0, Color(0.98,0.10,0.18,0.30), width*3.65, true)
		draw_colored_polygon(PackedVector2Array([-f*tail, -f*(tail*0.52)+n*(width*(0.31+pulse*0.16)),
			-f*9.0+n*width, f*7.0, -f*8.0-n*width*0.92, -f*(tail*0.55)-n*width*(0.45-pulse*0.11)]),
			Color(1.0,0.25,0.13,0.88))
		draw_line(-f*tail*0.78, f*5.0, Color("#ff9f35"), width*0.64, true)
		draw_line(-f*tail*0.37, f*5.0, Color("#fff0b2"), width*0.31, true)
	draw_circle(f*3.2,width*0.57,Color("#fff3d4"),true,-1,true)
