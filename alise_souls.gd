extends Node2D
## Demon souls: finish a foe with Ejecución or the combo finisher and Alise
## keeps its soul (any third kill also leaves one). The next offensive skill
## spends the oldest soul and its owner strikes once more, as a crimson ghost.
signal soul_taken(kind: StringName)
signal soul_released(kind: StringName)
const LIMIT := 3
const KEY := preload("res://assets/world1/world_boss_key.gdshader")
const SPENDERS: Array[StringName] = [&"reticula",&"ascuas",&"danza",&"ejecucion"]
const LOOK := {
	&"lancero":["LANCERO",Color("#ffd87e")], &"acorazado":["GUARDIA",Color("#ffa267")],
	&"grifo":["GRIFO",Color("#69dcff")], &"imp":["IMP",Color("#ff8a4c")],
	&"acechador":["ACECHADOR",Color("#c18bff")], &"ojo":["OJO",Color("#ff7ad9")],
	&"bruto":["BRUTO",Color("#c9d38a")], &"demonio":["REY DEMONIO",Color("#ff5a55")],
	&"golem":["GÓLEM",Color("#c79bff")],
}
# reach forward, half width, half height, damage, damage kind
const STRIKE := {
	&"lancero":[135.0,140.0,70.0,48,&"physical"], &"acorazado":[80.0,95.0,80.0,34,&"physical"],
	&"grifo":[185.0,130.0,165.0,44,&"magic"], &"imp":[95.0,125.0,90.0,42,&"fire"],
	&"acechador":[170.0,180.0,70.0,44,&"physical"], &"ojo":[250.0,260.0,62.0,42,&"magic"],
	&"bruto":[70.0,190.0,75.0,56,&"physical"], &"demonio":[190.0,230.0,130.0,95,&"fire"],
	&"golem":[90.0,170.0,90.0,60,&"physical"],
}
var souls: Array[Dictionary] = []
var spare_kills := 0
var clock := 0.0
var notice := ""
var notice_left := 0.0
var notice_tint := Color.WHITE
var _counted: Dictionary = {}
var _ghosts: Array[Dictionary] = []
@onready var motor = get_parent()

func _ready() -> void:
	z_index = 6
	if is_instance_valid(motor.crimson_skills):
		motor.crimson_skills.ability_fx.connect(_on_skill)

func _on_skill(id: StringName, _from: Vector2, _to: Vector2, direction: float) -> void:
	if id in SPENDERS and not souls.is_empty():
		_release(souls.pop_front(),direction)

func take(foe: Node) -> void:
	var kind: StringName = foe.soul_kind() if foe.has_method(&"soul_kind") else &"golem"
	if souls.size() >= LIMIT:
		souls.pop_front()
	souls.append({"kind":kind,"art":foe.soul_picture() if foe.has_method(&"soul_picture") else [],
		"from":foe.global_position+Vector2(0,-60),"age":0.0})
	_say("ALMA  ·  "+String(LOOK[kind][0]),LOOK[kind][1])
	soul_taken.emit(kind)

func _say(text: String, tint: Color) -> void:
	notice = text
	notice_tint = tint
	notice_left = 1.3

func _release(soul: Dictionary, direction: float) -> void:
	var kind: StringName = soul.kind
	var strike: Array = STRIKE[kind]
	_say("¡"+String(LOOK[kind][0])+"!",LOOK[kind][1])
	var kit = motor.crimson_skills
	if kind == &"acorazado":
		kit.shield_left = maxf(kit.shield_left,2.6)
		kit.shield_charges = maxi(kit.shield_charges,1)
	var ghost := {"kind":kind,"age":0.0,"dir":direction,"at":motor.global_position,"struck":false,"strike":strike,"node":null}
	if not soul.art.is_empty():
		var mesh := MeshInstance2D.new()
		mesh.mesh = load("res://world_one_boss.gd")._skin_mesh(12)
		mesh.texture = soul.art[0]
		mesh.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var paint := ShaderMaterial.new()
		paint.shader = KEY
		paint.set_shader_parameter("silhouette",soul.art[1])
		paint.set_shader_parameter("backdrop",soul.art[2])
		paint.set_shader_parameter("is_gryphon",soul.art[3])
		mesh.material = paint
		mesh.top_level = true
		mesh.z_index = 5
		add_child(mesh)
		ghost.node = mesh
	_ghosts.append(ghost)
	_pose(ghost)
	soul_released.emit(kind)

func _pose(ghost: Dictionary) -> void:
	var mesh: MeshInstance2D = ghost.node
	if not is_instance_valid(mesh):
		return
	var t := clampf(ghost.age/0.52,0.0,1.0)
	var d: float = ghost.dir
	var dash := smoothstep(0.10,0.52,t)
	var travel: float = ghost.strike[0]
	var lift := 0.0
	if ghost.kind == &"grifo":
		lift = -170.0*(1.0-dash)
	elif ghost.kind == &"bruto" or ghost.kind == &"golem":
		lift = -80.0*sin(clampf(t/0.45,0.0,1.0)*PI)
	var grow := lerpf(0.17,0.225,smoothstep(0.0,0.25,t))*(1.35 if ghost.kind==&"demonio" else 1.0)
	mesh.global_position = ghost.at+Vector2(d*lerpf(-34.0,travel*1.15,dash),50.0-473.0*grow+lift)
	mesh.scale = Vector2(-d*grow,grow)
	mesh.rotation = d*0.20*sin(dash*PI)
	var tint: Color = LOOK[ghost.kind][1]
	mesh.modulate = Color(tint.r*1.45,tint.g*0.95,tint.b*0.95,0.82*smoothstep(0.0,0.12,t)*(1.0-smoothstep(0.62,1.0,t)))
	mesh.reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if is_instance_valid(motor.combat_fx) and motor.combat_fx.is_hitstopped():
		return
	clock += delta
	notice_left = maxf(0.0,notice_left-delta)
	for soul in souls:
		soul.age += delta
	for i in range(_ghosts.size()-1,-1,-1):
		var ghost := _ghosts[i]
		ghost.age += delta
		_pose(ghost)
		if ghost.age >= 0.20 and not ghost.struck:
			ghost.struck = true
			var hit: Array = ghost.strike
			var kit = motor.crimson_skills
			kit._area_damage(ghost.at+Vector2(float(hit[0])*ghost.dir,-20),hit[1],hit[2],hit[3],ghost.dir,false,false,hit[4],kit.burst_left>0.0,kit._stat_roll(),true)
			motor.combat_fx.shot_shake(ghost.dir,2.4)
		if ghost.age >= 0.52:
			if is_instance_valid(ghost.node):
				ghost.node.queue_free()
			_ghosts.remove_at(i)
	_watch_kills()
	if not souls.is_empty() or notice_left > 0.0 or not _ghosts.is_empty() or _dirty:
		_dirty = not souls.is_empty() or notice_left > 0.0 or not _ghosts.is_empty()
		queue_redraw()

var _dirty := false

func _watch_kills() -> void:
	var arena: Node = motor.get_parent()
	for foe in get_tree().get_nodes_in_group(&"training_boss"):
		var key: int = foe.get_instance_id()
		if foe.hp > 0:
			_counted.erase(key)
			continue
		if _counted.has(key) or not arena.is_ancestor_of(foe) or not foe.is_visible_in_tree():
			continue
		_counted[key] = true
		var kit = motor.crimson_skills
		var finished: bool = kit.execution_age < 0.12 or (motor.combo_ui.phase == 3 and motor.combo_ui.left > 0.80)
		spare_kills += 0 if finished else 1
		if finished or spare_kills >= 3:
			spare_kills = 0
			take(foe)

func _draw() -> void:
	for i in souls.size():
		var soul: Dictionary = souls[i]
		var tint: Color = LOOK[soul.kind][1]
		var angle := clock*2.3+TAU*float(i)/float(LIMIT)
		var home := Vector2(cos(angle)*40.0,-28.0+sin(angle)*13.0)
		var at: Vector2 = to_local(soul.from).lerp(home,smoothstep(0.0,0.55,soul.age))
		for k in range(5,0,-1):
			var behind := angle-float(k)*0.17
			var tail := Vector2(cos(behind)*40.0,-28.0+sin(behind)*13.0-float(k)*1.3)
			draw_circle(at+(tail-home),5.4-float(k)*0.8,Color(tint,0.34-float(k)*0.05),true,-1.0,true)
		draw_circle(at,7.6,Color(tint,0.42),true,-1.0,true)
		draw_circle(at,4.1,Color(1,0.97,0.92),true,-1.0,true)
	for ghost in _ghosts:
		_draw_strike(ghost)
	if notice_left > 0.0:
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		var at := Vector2(-w*0.5,-96.0-10.0*(1.3-notice_left))
		var fade := smoothstep(0.0,0.3,notice_left)
		draw_string_outline(font,at,notice,HORIZONTAL_ALIGNMENT_LEFT,-1,17,4,Color(0.09,0.04,0.10,fade))
		draw_string(font,at,notice,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(notice_tint.lerp(Color.WHITE,0.35),fade))

func _draw_strike(ghost: Dictionary) -> void:
	var t: float = ghost.age-0.16
	if t < 0.0:
		return
	var k := clampf(t/0.34,0.0,1.0)
	var fade := (1.0-k)*(1.0-k)
	if fade < 0.01:
		return
	var tint: Color = LOOK[ghost.kind][1]
	var d: float = ghost.dir
	var hub := to_local(ghost.at)
	var reach: float = float(ghost.strike[0])+float(ghost.strike[1])
	match ghost.kind:
		&"lancero", &"acechador", &"ojo":
			for layer: Vector3 in [Vector3(17,1.0,0.35),Vector3(8,0.94,0.85),Vector3(3,0.86,1.0)]:
				var ink := tint if layer.x > 4.0 else Color(1,0.98,0.94)
				draw_colored_polygon(PackedVector2Array([hub+Vector2(d*18,-20),hub+Vector2(d*reach*0.55,-20-layer.x*(0.4+fade)),
					hub+Vector2(d*reach*layer.y,-20),hub+Vector2(d*reach*0.55,-20+layer.x*(0.4+fade))]),Color(ink,fade*layer.z))
		_:
			var center := hub+Vector2(d*float(ghost.strike[0]),46)
			draw_set_transform(center,0.0,Vector2(1.0,0.30))
			draw_arc(Vector2.ZERO,lerpf(30.0,float(ghost.strike[1]),sqrt(k)),0.0,TAU,40,Color(tint,fade),13.0*fade+2.0,true)
			draw_set_transform(Vector2.ZERO)
			for i in 7:
				var side := (float(i)-3.0)/3.0
				var foot := center+Vector2(side*float(ghost.strike[1])*0.72,0)
				var tall := (92.0-42.0*absf(side))*sin(PI*sqrt(k))+4.0
				draw_colored_polygon(PackedVector2Array([foot-Vector2(11,0),foot+Vector2(side*16.0,-tall),foot+Vector2(11,0)]),Color(tint,fade*0.75))
				draw_colored_polygon(PackedVector2Array([foot-Vector2(4,0),foot+Vector2(side*11.0,-tall*0.68),foot+Vector2(4,0)]),Color(1,0.96,0.88,fade))
