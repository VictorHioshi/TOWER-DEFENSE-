extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scene = load("res://training.tscn").instantiate()
	root.add_child(scene)
	var motor = scene.get_node("Alise")
	for i in range(3):
		if motor.weapon != i:
			quit(1)
			return
		motor.fire()
		if motor.shot_count != i+1 or not is_equal_approx(motor.attack_duration,motor.WEAPON_INTERVALS[i]):
			quit(1)
			return
		motor.switch_weapon()
	if motor.weapon != 0 or motor.attack_left != 0.0:
		quit(1)
		return
	print("PASS: three weapons, projectile creation, intervals, switching")
	quit(0)
