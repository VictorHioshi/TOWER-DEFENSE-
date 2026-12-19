extends SceneTree
func _initialize() -> void:
	play.call_deferred()
func play() -> void:
	var scene=load("res://training.tscn").instantiate()
	root.add_child(scene)
	var p=scene.get_node("Alise")
	var b=scene.get_node("Golem")
	# Smoke test of a real round using the same touch inputs as the game.
	# No direct boss damage, HP changes, teleports or frozen opponent.
	var saw_charge := false
	var saw_opening := false
	var jumped := false
	var charge_jump := false
	for frame in range(3600):
		await physics_frame
		var dx: float = b.global_position.x-p.global_position.x
		p.touch_axis=0.0
		if absf(dx) > 8.0 and signf(dx) != p.facing:
			p.touch_axis=signf(dx)*0.30
		p.touch_attack=true
		if b.mode == b.CHARGE_READY:
			saw_charge=true
			if not jumped and b.clock>=0.63 and p.is_on_floor():
				p.touch_jump=true
				jumped=true
				charge_jump=true
		elif b.mode == b.SLAM_READY:
			if not jumped and b.clock>=0.57 and p.is_on_floor():
				p.touch_jump=true
				p.touch_axis=-signf(dx)*0.35
				jumped=true
		else:
			jumped=false
		if b.mode == b.CHARGE_RECOVER and "ABERTURA" in b.boss_label.text:
			saw_opening=true
		if b.hp <= 0:
			print("ROUND: defeated in ",float(frame)/60.0,"s. Alise HP ",p.health,
				"; charge ",saw_charge,"; jumped ",charge_jump,"; opening ",saw_opening)
			quit(0 if saw_charge and charge_jump and saw_opening and p.health > 0 else 1)
			return
	print("ROUND: lost or timeout. HP=",p.health," boss=",b.hp," charge=",saw_charge," jumped=",charge_jump)
	quit(2)
