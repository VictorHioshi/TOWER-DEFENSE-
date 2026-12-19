extends Node2D
var direction := 1.0
var kind := 0
var life := 0.65
var damage_override := 0
var crimson_enhanced := false
var skill_source: Node
var phantom_cannon := false
var cannon_converge_distance := 128.0
var cannon_start := Vector2.ZERO
var cannon_lane_y := 0.0
var cannon_travel := 0.0
var _cannon_tangent := Vector2.RIGHT
var _follows_nozzle := false

func configure_cannon_path(origin: Vector2, lane_y: float) -> void:
	_follows_nozzle = true
	cannon_start = origin
	cannon_lane_y = lane_y
	global_position = origin
	_cannon_tangent = Vector2(direction, 0.0)
	reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	var fx := get_tree().get_first_node_in_group(&"aod_combat_fx")
	if is_instance_valid(fx) and fx.is_hitstopped():
		return
	var previous := global_position
	if _follows_nozzle:
		cannon_travel += (1330.0 if phantom_cannon else 1150.0) * delta
		var bend := smoothstep(0.0, cannon_converge_distance, cannon_travel)
		global_position = Vector2(cannon_start.x + direction * cannon_travel, lerpf(cannon_start.y, cannon_lane_y, bend))
		_cannon_tangent = (global_position - previous).normalized()
		queue_redraw()
	else:
		position.x += direction * (1500.0 if kind == 1 else 1150.0) * delta
	for boss in get_tree().get_nodes_in_group("training_boss"):
		var before: int = boss.hp
		var damage: int = damage_override if damage_override > 0 else [12,6,28][kind]
		if boss.hit_segment(previous, global_position, damage):
			var impact_at := previous.lerp(global_position, 0.65)
			if phantom_cannon:
				# A support hit gets a small cosmetic accent, not its own freeze
				# or charge. The accepted regular shot already sets cadence.
				if is_instance_valid(skill_source):
					skill_source.confirm_cannon_hit(impact_at, direction)
			else:
				if is_instance_valid(skill_source):
					skill_source.register_damage(before - boss.hp)
				if is_instance_valid(fx):
					fx.impact(impact_at, direction, kind)
			queue_free()
			return
	life -= delta
	if life <= 0.0:
		queue_free()
func _draw() -> void:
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
	draw_line(Vector2.ZERO,Vector2(-direction*(28.0 if kind == 2 else 16.0),0),tint,5.0 if kind == 2 else 2.5,true)
	draw_circle(Vector2.ZERO,3.0,tint)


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
