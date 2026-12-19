extends Node2D
var direction := 1.0
var kind := 0
var life := 0.65
var damage_override := 0
var crimson_enhanced := false
var skill_source: Node
func _physics_process(delta: float) -> void:
	var fx := get_tree().get_first_node_in_group(&"aod_combat_fx")
	if is_instance_valid(fx) and fx.is_hitstopped():
		return
	var previous := global_position
	position.x += direction * (1500.0 if kind == 1 else 1150.0) * delta
	for boss in get_tree().get_nodes_in_group("training_boss"):
		var before: int = boss.hp
		var damage: int = damage_override if damage_override > 0 else [12,6,28][kind]
		if boss.hit_segment(previous, global_position, damage):
			if is_instance_valid(skill_source):
				skill_source.register_damage(before - boss.hp)
			if is_instance_valid(fx):
				fx.impact(previous.lerp(global_position, 0.65), direction, kind)
			queue_free()
			return
	life -= delta
	if life <= 0.0:
		queue_free()
func _draw() -> void:
	var tint := Color("#ffb45e") if kind == 2 else Color("#b7eaff")
	if crimson_enhanced:
		draw_line(Vector2.ZERO, Vector2(-direction * 35.0, 0), Color("#ff699d"), 8.0, true)
		draw_line(Vector2.ZERO, Vector2(-direction * 25.0, 0), Color("#ffe1d2"), 3.0, true)
		draw_circle(Vector2.ZERO, 4.0, Color("#ffeff1"), true)
		return
	draw_line(Vector2.ZERO,Vector2(-direction*(28.0 if kind == 2 else 16.0),0),tint,5.0 if kind == 2 else 2.5,true)
	draw_circle(Vector2.ZERO,3.0,tint)
