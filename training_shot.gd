extends Node2D
var direction := 1.0
var kind := 0
var life := 0.65
func _physics_process(delta: float) -> void:
	var previous := global_position
	position.x += direction * (1500.0 if kind == 1 else 1150.0) * delta
	for boss in get_tree().get_nodes_in_group("training_boss"):
		if boss.hit_segment(previous, global_position, [12,6,28][kind]):
			queue_free()
			return
	life -= delta
	if life <= 0.0:
		queue_free()
func _draw() -> void:
	var tint := Color("#ffb45e") if kind == 2 else Color("#b7eaff")
	draw_line(Vector2.ZERO,Vector2(-direction*(28.0 if kind == 2 else 16.0),0),tint,5.0 if kind == 2 else 2.5,true)
	draw_circle(Vector2.ZERO,3.0,tint)
