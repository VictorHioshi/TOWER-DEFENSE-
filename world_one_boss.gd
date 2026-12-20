extends "res://training_boss.gd"
## Regular foes for 1-1 only. Original practice arena retains its independent Golem.
## Source drawings are keyed at render time and articulated procedurally; they are not sprite sheets.

const KEY := preload("res://assets/world1/world_boss_key.gdshader")
const PORTRAITS := [
	preload("res://assets/world1/knight_11.jpg"),
	preload("res://assets/world1/gryphon_11.jpg"),
]
const BACKDROPS := [Vector3(108.0,131.0,146.0)/255.0, Vector3(238.0,238.0,238.0)/255.0]
const KNIGHT := 0
const GRYPHON := 1
const VITALITY := [72, 86]
const ROLE: StringName = &"esbirro"
const LANCE_WARNING := 0.62
const LANCE_RECOVERY := 0.74
const LANCE_RANGE := 101.0
const LANCE_DAMAGE := 8
const DIVE_WARNING := 0.73
const DIVE_DURATION := 0.44
const DIVE_RECOVERY := 0.92
const DIVE_DAMAGE := 9
const GRYPHON_PASS_RADIUS := 37.0
const DIVE_LINE_HEIGHT := 22.0
const AIR_INK := Color("#69dcff")
const GOLD_ART := Color("#ffd87e")
var world_variant := KNIGHT
var picture: Sprite2D
var key_material: ShaderMaterial
var flight_height := 0.0

func configure_world_variant(variant: int) -> void:
	world_variant = clampi(variant,KNIGHT,GRYPHON)
	hp = max_health()
	mode = PURSUE
	clock = 0.0
	visual_time = 0.0
	charge_cooldown = 1.08 if world_variant == GRYPHON else 0.0
	charge_origin = position.x
	charge_finish = position.x
	charge_contact = false
	moving = false
	flash = 0.0
	hit_sign = 0.0
	stride = 0.0
	flight_height = 15.0 if world_variant == GRYPHON else 0.0
	if is_instance_valid(picture):
		_install_portrait()
		_update_visual(0.0)
		health_bar.max_value = max_health()
		_update_hud()
		queue_redraw()

func max_health() -> int:
	return VITALITY[world_variant]

func encounter_role() -> StringName:
	return ROLE

func variant_name() -> String:
	return "GRIFO DE ZAFIRO" if world_variant == GRYPHON else "LANCERO DE MARFIL"

func _ready() -> void:
	super._ready()
	hp = max_health()
	health_bar.max_value = max_health()
	health_bar.hide() # Esbirros use an unobtrusive world-space health pip.
	_update_hud()
	picture = Sprite2D.new()
	picture.name = "BossIllustration"
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	key_material = ShaderMaterial.new()
	key_material.shader = KEY
	picture.material = key_material
	add_child(picture)
	_install_portrait()
	_update_visual(0.0)

func _install_portrait() -> void:
	picture.texture = PORTRAITS[world_variant]
	key_material.set_shader_parameter("backdrop", BACKDROPS[world_variant])

func _physics_process(dt: float) -> void:
	# Campaign controller advances after defeat; don't auto-respawn the practice boss.
	if hp <= 0:
		clock += dt
		flash = maxf(0.0,flash-dt)
		_update_hud()
		_update_visual(dt)
		queue_redraw()
		return
	if not is_instance_valid(combat_fx):
		combat_fx = get_tree().get_first_node_in_group(&"aod_combat_fx")
	if combat_fx != null and combat_fx.is_hitstopped():
		return
	clock += dt
	visual_time += dt
	flash = maxf(0.0,flash-dt)
	charge_cooldown = maxf(0.0,charge_cooldown-dt)
	moving = false
	var dx: float = player.global_position.x-global_position.x
	if world_variant == KNIGHT:
		_lancer_step(dt,dx)
	else:
		_gryphon_step(dt,dx)
	_update_hud()
	_update_visual(dt)
	queue_redraw()

func _lancer_step(dt: float, dx: float) -> void:
	match mode:
		PURSUE:
			facing = signf(dx) if absf(dx)>1.0 else facing
			if absf(dx)>76.0:
				moving = true
				stride = fposmod(stride+dt*1.75,1.0)
				position.x = clampf(position.x+facing*108.0*dt,-420.0,1700.0)
			else:
				mode = SLAM_READY
				clock = 0.0
		SLAM_READY:
			if clock >= LANCE_WARNING:
				mode = SLAM_RECOVER
				clock = 0.0
				var along := dx*facing
				var dy: float = global_position.y-player.global_position.y
				if along >= -14.0 and along <= LANCE_RANGE and dy >= -10.0 and dy < 54.0:
					player.receive_hit(LANCE_DAMAGE,global_position+Vector2(facing*17.0,-42.0))
		SLAM_RECOVER:
			if clock >= LANCE_RECOVERY:
				mode = PURSUE
				clock = 0.0

func _gryphon_step(dt: float, dx: float) -> void:
	match mode:
		PURSUE:
			if absf(dx)>12.0:
				facing = signf(dx)
			if charge_cooldown <= 0.0:
				_start_dive(dx)
			elif absf(dx)>180.0:
				moving = true
				position.x = clampf(position.x+facing*103.0*dt,-420.0,1700.0)
		CHARGE_READY:
			if clock >= DIVE_WARNING:
				mode = CHARGE
				clock = 0.0
		CHARGE:
			_gryphon_dive()
		CHARGE_RECOVER:
			if clock >= DIVE_RECOVERY:
				mode = PURSUE
				clock = 0.0
func _start_dive(dx: float) -> void:
	charge_origin = position.x
	charge_finish = clampf(position.x + facing*clampf(absf(dx)+59.0,168.0,360.0), -420.0,1700.0)
	charge_contact = false
	charge_cooldown = 3.22
	mode = CHARGE_READY
	clock = 0.0

func _gryphon_dive() -> void:
	var progress := clampf(clock/DIVE_DURATION,0.0,1.0)
	var past_x := global_position.x
	position.x = lerpf(charge_origin,charge_finish,smoothstep(0.0,1.0,progress))
	moving = true
	var hero := player.global_position as Vector2
	var lift := global_position.y-hero.y
	# Initial flight is high. At mid-swoop, a low lane hits only grounded actors;
	# use the swept interval so faster frames cannot skip a valid contact.
	if progress >= 0.23 and not charge_contact and lift >= -10.0 and lift < 53.0 		and hero.x >= minf(past_x,global_position.x)-GRYPHON_PASS_RADIUS 		and hero.x <= maxf(past_x,global_position.x)+GRYPHON_PASS_RADIUS:
		charge_contact = true
		player.receive_hit(DIVE_DAMAGE,global_position+Vector2(-facing*11.0,-47.0))
	if progress >= 1.0:
		mode = CHARGE_RECOVER
		clock = 0.0

func hit_segment(a: Vector2,b: Vector2,damage: int) -> bool:
	if hp <= 0:
		return false
	var air := world_variant == GRYPHON
	var height := 88.0 if air else 111.0
	var width := 88.0 if air else 62.0
	var lift := flight_height*0.74 if air else 0.0
	var top := global_position+Vector2(-width*0.5,-height-5.0-lift)
	var body := Rect2(top,Vector2(width,height))
	if body.has_point(a) or body.has_point(b):
		return accept_damage(damage)
	var r := body.end
	var edges := PackedVector2Array([top,Vector2(r.x,top.y),r,Vector2(top.x,r.y),top])
	for i in range(4):
		if Geometry2D.segment_intersects_segment(a,b,edges[i],edges[i+1]) != null:
			return accept_damage(damage)
	return false

func forecast_progress() -> float:
	if hp <= 0:
		return -1.0
	if world_variant == KNIGHT:
		return clampf(clock/LANCE_WARNING,0.0,1.0) if mode==SLAM_READY else -1.0
	if hp > 0 and mode == CHARGE_READY:
		return clampf(clock/DIVE_WARNING,0.0,1.0)
	return -1.0

func draw_forecast_on(on: CanvasItem,basis: Transform2D,foreground := false) -> void:
	var t := forecast_progress()
	if t < 0.0:
		return
	if world_variant == KNIGHT:
		_lance_forecast(on,basis,t,foreground)
		return
	var tail := charge_finish-charge_origin+facing*GRYPHON_PASS_RADIUS
	var lead := -facing*GRYPHON_PASS_RADIUS
	on.draw_set_transform_matrix(basis)
	var lane := PackedVector2Array([Vector2(lead,-DIVE_LINE_HEIGHT),Vector2(tail,-DIVE_LINE_HEIGHT),Vector2(tail,4),Vector2(lead,4)])
	on.draw_colored_polygon(lane,Color(AIR_INK,0.15+0.13*t))
	for y in [-DIVE_LINE_HEIGHT,4.0]:
		if foreground:
			on.draw_line(Vector2(lead,y),Vector2(tail,y),Color("#131426"),7.0,true)
		on.draw_line(Vector2(lead,y),Vector2(tail,y),Color(AIR_INK,0.88),2.2,true)
	for i in range(5):
		var x := lerpf(lead+facing*20.0,tail-facing*22.0,float(i)/4.0)
		var point := PackedVector2Array([Vector2(x-facing*11.0,-26),Vector2(x,-9),Vector2(x-facing*11.0,8)])
		var bright := smoothstep(float(i)/6.0,float(i)/6.0+0.21,t)
		if foreground:
			on.draw_polyline(point,Color("#131426"),6.0,true)
		on.draw_polyline(point,Color(AIR_INK.lerp(Color.WHITE,bright*0.82),0.91),2.4,true)
	on.draw_line(Vector2(lead,-8),Vector2(lerpf(lead,tail,t),-8),Color("#d1f6ff"),2.0,true)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _lance_forecast(on: CanvasItem,basis: Transform2D,t: float,foreground: bool) -> void:
	on.draw_set_transform_matrix(basis)
	var near := -14.0*facing
	var far := LANCE_RANGE*facing
	var ink := Color(GOLD_ART,0.17+0.15*t)
	on.draw_colored_polygon(PackedVector2Array([Vector2(near,-13),Vector2(far,-13),Vector2(far,3),Vector2(near,3)]),ink)
	if foreground:
		on.draw_line(Vector2(near,-8),Vector2(far,-8),Color("#131426"),6.0,true)
	on.draw_line(Vector2(near,-8),Vector2(lerpf(near,far,t),-8),Color("#fff0bc"),3.0,true)
	for i in range(3):
		var x := lerpf(near+24.0*facing,far-8.0*facing,float(i)/2.0)
		var arrow := PackedVector2Array([Vector2(x-10.0*facing,-20),Vector2(x,-7),Vector2(x-10.0*facing,7)])
		if foreground:
			on.draw_polyline(arrow,Color("#131426"),6.0,true)
		on.draw_polyline(arrow,GOLD_ART,2.4,true)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _place_hud() -> void:
	super._place_hud()
	boss_label.position.y = 71.0

func _update_hud() -> void:
	if not is_instance_valid(hud):
		return
	hud.text = "ESBIRRO · %s\nALISE %d/100" % [variant_name(),player.health]
	health_bar.value = hp
	var cue := ""
	var color := Color("#ffd8a9")
	if hp <= 0:
		cue = "DERRIBADO"
		color = OPEN_COLOR
	elif mode == CHARGE_READY:
		cue = "PICADO DEL GRIFO  ·  SALTA O ESQUIVA" if world_variant == GRYPHON else "CARGA DE LA LANZA  ·  SALTA O ESQUIVA"
		color = AIR_INK if world_variant == GRYPHON else GOLD_ART
	elif mode == SLAM_READY:
		cue = "LANZA A RAS DE SUELO  ·  SALTA O RETROCEDE"
	elif (mode == SLAM_RECOVER and clock>0.18) or mode == CHARGE_RECOVER:
		cue = "ABERTURA  ·  ATACA"
		color = OPEN_COLOR
	boss_label.text = cue
	boss_label.add_theme_color_override("font_color",color)

func _update_visual(dt: float) -> void:
	if not is_instance_valid(picture):
		return
	var air := world_variant == GRYPHON
	var target := 0.0
	var lean := 0.0
	var magnify := Vector2.ONE
	if hp <= 0:
		lean = facing*minf(clock*1.25,0.7)
		picture.modulate = Color(1.0,1.0,1.0,maxf(0.27,1.0-clock*0.58))
	elif air:
		picture.modulate = Color.WHITE
		match mode:
			PURSUE: target = 22.0+6.0*sin(visual_time*4.0)
			CHARGE_READY:
				target = 26.0+14.0*smoothstep(0.0,DIVE_WARNING,clock)
				lean = -facing*0.10
			CHARGE:
				target = lerpf(39.0,2.0,smoothstep(0.0,DIVE_DURATION*0.58,clock))
				lean = facing*0.13
			CHARGE_RECOVER: target = 2.0
		var breath := 0.022*sin(visual_time*9.0)
		magnify = Vector2(1.0+breath,1.0-breath*0.63)
	else:
		picture.modulate = Color.WHITE
		var weight := sin(stride*TAU*2.0) if moving else sin(visual_time*3.4)*0.24
		magnify = Vector2(1.0+weight*0.015,1.0-weight*0.025)
		if mode == SLAM_READY or mode == CHARGE_READY:
			lean = -facing*0.12*maxf(0.0,forecast_progress())
		elif mode == CHARGE or mode == SLAM_RECOVER:
			lean = facing*0.14*(1.0-smoothstep(0.0,0.64,clock))
	flight_height = move_toward(flight_height,target,dt*(290.0 if mode==CHARGE else 125.0))
	var art_scale := (180.0 if air else 148.0)/1024.0
	# Both original drawings face left. Body X centers differ from the canvas.
	var x_bias := (7.0 if air else 15.0)*facing
	picture.position = Vector2(x_bias,-(75.0 if air else 69.0)-flight_height)
	picture.rotation = lean
	picture.scale = Vector2(-facing*art_scale*magnify.x,art_scale*magnify.y)
	key_material.set_shader_parameter("flash_amount",clampf(flash*4.2,0.0,0.60))

func _draw() -> void:
	if hp > 0:
		draw_forecast_on(self,Transform2D.IDENTITY)
		var y := (-168.0 if world_variant==GRYPHON else -144.0)-flight_height
		var tint := AIR_INK if world_variant==GRYPHON else GOLD_ART
		draw_rect(Rect2(-24,y,48,5),Color("#131426"))
		draw_rect(Rect2(-23,y+1,46.0*float(hp)/float(max_health()),3),tint)
	draw_set_transform(Vector2(0,1),0.0,Vector2(1.0,0.19))
	draw_circle(Vector2.ZERO,33.0+flight_height*0.12,Color(0.06,0.10,0.13,0.56-flight_height*0.004),true)
	draw_set_transform(Vector2.ZERO)
	if world_variant == GRYPHON and hp > 0 and (mode == CHARGE or mode == CHARGE_RECOVER):
		var brightness := 1.0-smoothstep(0.0,0.44,clock)
		for i in range(4):
			var start := Vector2(-facing*12.0,-18.0-9.0*float(i)-flight_height)
			var end := start+Vector2(-facing*(19.0+float(i)*11.0),-6.0)
			draw_line(start,end,Color(AIR_INK,brightness*(0.62-0.09*float(i))),2.0,true)
