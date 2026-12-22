extends Node2D
## One local companion, no collision, no competing input and no autonomous kills.
const ENEMY := preload("res://world_one_boss.gd")
const AQUA := Color("#8bf3e3")
const GOLD := Color("#ffd994")
const WINDUP := 0.34
const RESET := 7.5
const REACH := 112.0
const FINISH_DAMAGE := 54
const BOSS_FOLLOWUP := 28
enum { FOLLOW, APPROACH, WIND, LIFTED, MARKED, RECOVER, BOSS_READY, BOSS_MARKED }

var hero: CharacterBody2D
var director: Node
var floor_y := 610.0
var limits := Vector2(-250.0,1850.0)
var state := FOLLOW
var focus: WeakRef
var cooldown := 2.1
var phase_left := 0.0
var facing := 1.0
var stride := 0.0
var walking := 0.0
var shot_serial_floor := 0
var effect_at := Vector2.ZERO
var effect_left := 0.0
var effect_kind := 0
var linked_count := 0
var portrait: MeshInstance2D
var visual_cells := 24
var material_ref: ShaderMaterial
@onready var presenter := get_node_or_null("/root/VFXManager")

func _ready() -> void:
	name = "LanceroAliado"
	z_index = 5
	portrait = MeshInstance2D.new()
	visual_cells = presenter.enemy_mesh_cells() if is_instance_valid(presenter) else 24
	portrait.mesh = ENEMY._skin_mesh(visual_cells)
	portrait.texture = ENEMY.PORTRAITS[0]
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Reuse the original armored rig for this prototype, with allied colors.
	portrait.modulate = Color("#86dacc")
	material_ref = ShaderMaterial.new()
	material_ref.shader = ENEMY.KEY
	material_ref.set_shader_parameter("silhouette",ENEMY.MATTES[0])
	material_ref.set_shader_parameter("backdrop",ENEMY.BACKDROPS[0])
	portrait.material = material_ref
	add_child(portrait)

func _foe() -> Node2D:
	var target: Variant = focus.get_ref() if focus != null else null
	return target if is_instance_valid(target) and target.is_inside_tree() and target.hp>0 else null

func _available_target() -> Node2D:
	var nearest: Node2D
	var distance := 215.0
	if absf(hero.global_position.y-floor_y) > 165.0:
		return null
	for entry: Dictionary in director.live_foes:
		var foe: Node2D = entry.node
		if not is_instance_valid(foe) or not foe.can_receive_team_lift():
			continue
		var gap := foe.global_position.x-hero.global_position.x
		# Prioritize the foe Alise is actually approaching or aiming toward.
		if gap*hero.facing < 70.0 or absf(gap) >= distance:
			continue
		nearest = foe
		distance = absf(gap)
	return nearest

func _physics_process(dt: float) -> void:
	if not is_instance_valid(hero) or hero.health<=0:
		return
	var fx: Node = hero.combat_fx
	if is_instance_valid(fx) and fx.is_hitstopped():
		return
	cooldown = maxf(0.0,cooldown-dt)
	phase_left = maxf(0.0,phase_left-dt)
	effect_left = maxf(0.0,effect_left-dt)
	var before := global_position.x
	var enemy := _foe()
	if state in [APPROACH,WIND,LIFTED,MARKED,BOSS_READY,BOSS_MARKED] and not is_instance_valid(enemy):
		_recover(0.26)
	match state:
		FOLLOW:
			var flank: float = hero.global_position.x-hero.facing*104.0
			var golem: Node2D = director.final_golem
			var boss_near: bool = is_instance_valid(golem) and golem.hp>0 and absf(hero.global_position.x-golem.global_position.x)<260.0
			if (cooldown>0.0 or not boss_near) and absf(flank-global_position.x)>25.0:
				_move_x(flank,dt,415.0)
			if cooldown <= 0.0:
				enemy = _available_target()
				if is_instance_valid(enemy):
					focus = weakref(enemy)
					state = APPROACH
					phase_left = 1.6
				elif boss_near:
					# Keep distance from the core until a genuine recovery window.
					facing = signf(golem.global_position.x-hero.global_position.x)
					if facing == 0.0:
						facing = 1.0
					_move_x(golem.global_position.x-facing*129.0,dt,425.0)
					if golem.opening_active() and absf(global_position.x-golem.global_position.x)<=165.0:
						focus = weakref(golem)
						shot_serial_floor = hero.shot_count
						state = BOSS_READY
		APPROACH:
			var dx := enemy.global_position.x-global_position.x
			face_target(enemy.global_position.x)
			if absf(enemy.global_position.x-hero.global_position.x)>300.0 or phase_left <= 0.0:
				_recover(0.22,1.2)
			elif absf(dx)>88.0:
				_move_x(enemy.global_position.x-facing*76.0,dt,370.0)
			elif enemy.can_receive_team_lift():
				state = WIND
				phase_left = WINDUP
		WIND:
			face_target(enemy.global_position.x)
			if absf(enemy.global_position.x-global_position.x)>REACH or absf(hero.global_position.x-enemy.global_position.x)>310.0:
				_recover(0.32,2.0)
			elif phase_left <= 0.0:
				if enemy.begin_team_lift():
					shot_serial_floor = hero.shot_count
					state = LIFTED
					_bloom(enemy.global_position,0)
				else:
					_recover(0.31,2.0)
		LIFTED,MARKED:
			face_target(enemy.global_position.x)
			if enemy.team_lift_left <= 0.0:
				if state==MARKED and absf(global_position.x-enemy.global_position.x)<=REACH and absf(hero.global_position.x-enemy.global_position.x)<=360.0:
					_finish(enemy)
				_recover(0.50)
		BOSS_READY:
			face_target(enemy.global_position.x)
			if not enemy.opening_active() or absf(hero.global_position.x-enemy.global_position.x)>320.0:
				_recover(0.24,0.4)
		BOSS_MARKED:
			if phase_left <= 0.0:
				if enemy.opening_active() and absf(global_position.x-enemy.global_position.x)<=169.0:
					_finish(enemy,BOSS_FOLLOWUP)
				_recover(0.32)
		RECOVER:
			if phase_left <= 0.0:
				state = FOLLOW
	walking = move_toward(walking,clampf(absf(global_position.x-before)/maxf(dt*180.0,0.001),0.0,1.0),dt*8.0)
	stride = fposmod(stride+dt*(6.0 if walking>0.1 else 2.8),TAU)
	_pose()
	queue_redraw()

func _move_x(x: float, delta: float, speed: float) -> void:
	var next := clampf(x,limits.x,limits.y)
	face_target(next)
	global_position.x = move_toward(global_position.x,next,delta*speed)

func face_target(x: float) -> void:
	if absf(x-global_position.x)>2.0:
		facing = signf(x-global_position.x)

func confirm_alise_hit(enemy: Node2D, serial: int) -> bool:
	if enemy != _foe() or serial <= shot_serial_floor:
		return false
	if state == BOSS_READY and enemy.opening_active():
		state = BOSS_MARKED
		phase_left = 0.10
		_bloom(enemy.aim_point(),1)
		return true
	if state != LIFTED or enemy.team_height() < 18.0:
		return false
	state = MARKED
	enemy.team_lift_marked = true
	_bloom(enemy.aim_point(),1)
	return true

func _finish(enemy: Node2D, damage := FINISH_DAMAGE) -> void:
	var before: int = enemy.hp
	if not enemy.accept_damage(damage) or enemy.hp>=before:
		return
	linked_count += 1
	_bloom(enemy.global_position,2)
	if is_instance_valid(presenter):
		presenter.flash_enemy(enemy,0.65)
		presenter.damage_number(enemy.aim_point()+Vector2(0,-32),before-enemy.hp,true)
		presenter.play_vfx(&"energy",enemy.aim_point(),facing<0.0)
	if is_instance_valid(hero.combat_fx):
		hero.combat_fx.impact(enemy.aim_point(),facing,1)

func _recover(seconds: float, wait := RESET) -> void:
	focus = null
	state = RECOVER
	phase_left = seconds
	cooldown = wait

func _bloom(point: Vector2, kind: int) -> void:
	effect_at = point
	effect_kind = kind
	effect_left = 0.44

func _pose() -> void:
	var cells: int = presenter.enemy_mesh_cells() if is_instance_valid(presenter) else 24
	if cells != visual_cells:
		visual_cells = cells
		portrait.mesh = ENEMY._skin_mesh(cells)
	var step := sin(stride)*walking
	var raise := 0.0
	if state==WIND:
		raise = -0.47*(1.0-phase_left/WINDUP)
	elif state in [LIFTED,MARKED,BOSS_READY,BOSS_MARKED]:
		raise = 0.51
	elif state==RECOVER:
		raise = 0.42*minf(1.0,phase_left/0.45)
	portrait.position = Vector2(11.0*facing,-63.0-absf(step)*2.8)
	portrait.scale = Vector2(-facing,1.0)*0.128
	portrait.rotation = facing*(0.09*walking-0.19*raise)
	material_ref.set_shader_parameter("grounded_pose",Vector4(step*0.20,-step*0.24,raise,-raise*0.25))

func nameplate_lift() -> float:
	if not is_instance_valid(hero):
		return 0.0
	# Reserve breathing room above the two silhouettes while they cross.
	# Using only distance avoids jumping from side to side at the crossing.
	return -32.0*(1.0-smoothstep(17.0,109.0,absf(hero.global_position.x-global_position.x)))

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink := GOLD if state == MARKED else AQUA
	draw_set_transform(Vector2.ZERO,0.0,Vector2(1,0.25))
	draw_circle(Vector2.ZERO,27.0,Color("#142430bd"),true)
	draw_arc(Vector2.ZERO,27.0,0.0,TAU,20,Color(ink,0.8),2.0,true)
	draw_set_transform(Vector2.ZERO)
	var tag_y := nameplate_lift()
	var nameplate := Rect2(-51,-143+tag_y,102,18)
	draw_rect(nameplate,Color("#132533e8"))
	draw_rect(nameplate,Color(AQUA,0.7),false,1.0)
	draw_string(font,Vector2(-44,-130+tag_y),"LANCERO · ALIADO",HORIZONTAL_ALIGNMENT_LEFT,-1,11,AQUA)
	if state in [BOSS_READY,BOSS_MARKED]:
		var msg := "DÚO · DISPARA EN LA ABERTURA" if state == BOSS_READY else "DÚO · REMATE"
		var width := font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+12.0
		draw_rect(Rect2(-width*0.5,-170+tag_y,width,20),Color("#132533ed"))
		draw_rect(Rect2(-width*0.5,-170+tag_y,width,20),AQUA,false,1.0)
		draw_string(font,Vector2(-width*0.5+6,-156+tag_y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,12,AQUA)
	if state == WIND:
		var beat := 1.0-phase_left/WINDUP
		var tip := Vector2(facing*(28+18*beat),-47.0-21.0*beat)
		draw_line(Vector2(17*facing,-16),tip,Color(AQUA,0.4+0.5*beat),3,true)
		draw_circle(tip,6.0+6.0*beat,Color(AQUA,0.55),true)
	if effect_left > 0.0:
		var t := 1.0-effect_left/0.44
		var at := to_local(effect_at)
		var radius := lerpf(8,68 if effect_kind==2 else 42,t)
		var color := GOLD if effect_kind == 2 else AQUA
		if effect_kind==1:
			draw_arc(at,8+12*t,0,TAU,18,Color(color,1.0-t),2,true)
		else:
			var pivot := at-Vector2(0,10)
			draw_set_transform(pivot,0.0,Vector2(1,0.45))
			draw_arc(Vector2.ZERO,radius,0,TAU,24,Color(color,1.0-t),3,true)
			draw_set_transform(Vector2.ZERO)
			for i in 5:
				var angle := -PI*float(i+1)/6.0
				var dir := Vector2.from_angle(angle)
				var p := at+dir*radius
				draw_line(p,p-dir*(6.0+14.0*t),Color(color,1.0-t),2,true)
