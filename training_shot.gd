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

func configure_cannon_path(origin: Vector2, lane_y: float) -> void:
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
	if phantom_cannon:
		cannon_travel += 1330.0 * delta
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
		draw_line(Vector2.ZERO, Vector2(-direction * 35.0, 0), Color("#ff699d"), 8.0, true)
		draw_line(Vector2.ZERO, Vector2(-direction * 25.0, 0), Color("#ffe1d2"), 3.0, true)
		draw_circle(Vector2.ZERO, 4.0, Color("#ffeff1"), true)
		return
	draw_line(Vector2.ZERO,Vector2(-direction*(28.0 if kind == 2 else 16.0),0),tint,5.0 if kind == 2 else 2.5,true)
	draw_circle(Vector2.ZERO,3.0,tint)
