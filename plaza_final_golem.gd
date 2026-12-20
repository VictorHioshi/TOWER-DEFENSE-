extends "res://training_boss.gd"
## Campaign-only cathedral variant. The training scene retains the original.
const FINAL_HP := 760
const PHASE_THRESHOLD := 390
const PHASE_CHANGE := 20
const PHASE_CHANGE_TIME := 0.72
const BRONZE := Color("#e9aa66")
const RAGE := Color("#ff7468")
var phase := 1
var phase_turn := 0
var second_slam := false
var left_limit := 0.0
var right_limit := 0.0

func configure_finale(left: float, right: float) -> void:
	left_limit = left
	right_limit = maxf(left+1.0,right)
	hp = FINAL_HP
	charge_cooldown = 0.85

func _ready() -> void:
	super._ready()
	health_bar.max_value = FINAL_HP
	_update_hud()

func max_health() -> int:
	return FINAL_HP

func projectile_hitbox() -> Rect2:
	return Rect2(global_position+Vector2(-52,-148),Vector2(104,148))

func aim_point() -> Vector2:
	return projectile_hitbox().get_center()

func forecast_span() -> Vector2:
	if mode == CHARGE_READY:
		return Vector2.ZERO if absf(charge_finish-charge_origin)<1.0 else Vector2(0.0, charge_finish-charge_origin+facing*CHARGE_RADIUS)
	return Vector2(-SLAM_RANGE,SLAM_RANGE)

func opening_active() -> bool:
	return hp > 0 and ((mode == SLAM_RECOVER and clock > 0.18) or mode == CHARGE_RECOVER)

func accept_damage(damage: int) -> bool:
	if damage <= 0:
		return false
	return super.accept_damage(damage if opening_active() else maxi(1,roundi(float(damage)*0.46)))

func _deduct_health(damage: int) -> bool:
	if hp <= 0 or damage <= 0 or mode == PHASE_CHANGE:
		return false
	if phase == 1 and hp-damage <= PHASE_THRESHOLD:
		hp = PHASE_THRESHOLD
		phase = 2
		phase_turn = 0
		mode = PHASE_CHANGE
		clock = 0.0
		second_slam = false
		return true
	return super._deduct_health(damage)

func _slam_windup() -> float:
	return WINDUP_SECONDS if phase == 1 else (0.56 if second_slam else 0.72)

func _charge_windup() -> float:
	return CHARGE_WINDUP_SECONDS if phase == 1 else 0.60

func forecast_progress() -> float:
	if hp <= 0:
		return -1.0
	if mode == SLAM_READY:
		return clampf(clock/_slam_windup(),0.0,1.0)
	if mode == CHARGE_READY:
		return clampf(clock/_charge_windup(),0.0,1.0)
	return -1.0

func _can_prepare_charge(dx: float) -> bool:
	var available := right_limit-position.x if dx>0 else position.x-left_limit
	var range_low := 220.0 if phase==1 else 135.0
	var available_lock := 205.0 if phase==1 else 144.0
	return (phase==1 or phase_turn%2==0) and charge_cooldown<=0.0 and absf(dx)>=range_low and absf(dx)<520.0 and available>available_lock

func _begin_charge(dx: float) -> void:
	charge_origin = position.x
	var travel := clampf(absf(dx)+78.0,272.0,465.0)
	charge_finish = clampf(position.x+facing*travel,left_limit,right_limit)
	charge_contact = false
	charge_cooldown = 4.0 if phase==1 else 1.85
	mode = CHARGE_READY
	clock = 0.0

func _physics_process(dt: float) -> void:
	if not is_instance_valid(combat_fx):
		combat_fx = get_tree().get_first_node_in_group(&"aod_combat_fx")
	if combat_fx != null and combat_fx.is_hitstopped():
		return
	clock += dt
	visual_time += dt
	flash = maxf(0.0,flash-dt)
	moving = false
	charge_cooldown = maxf(0.0,charge_cooldown-dt)
	var dx: float = player.global_position.x-global_position.x
	if hp <= 0:
		_update_hud()
		queue_redraw()
		return
	match mode:
		PHASE_CHANGE:
			if clock>=PHASE_CHANGE_TIME:
				mode = PURSUE
				charge_cooldown = 0.0
				clock = 0.0
		PURSUE:
			facing = signf(dx) if absf(dx)>1.0 else facing
			if _can_prepare_charge(dx):
				_begin_charge(dx)
			elif absf(dx)>115.0 and (position.x>left_limit+1.0 if dx<0.0 else position.x<right_limit-1.0):
				moving = true
				stride = fposmod(stride+dt*1.45,1.0)
				position.x = clampf(position.x+facing*(110.0 if phase==1 else 143.0)*dt,left_limit,right_limit)
			elif absf(dx)<SLAM_RANGE:
				mode = SLAM_READY
				clock = 0.0
		SLAM_READY:
			if clock>=_slam_windup():
				var lift: float = global_position.y-player.global_position.y
				if absf(dx)<SLAM_RANGE and lift>=-10.0 and lift<82.0:
					player.receive_hit(20 if phase==1 else 24,global_position+Vector2(0,-62))
				clock = 0.0
				if phase==2 and not second_slam:
					second_slam = true
				else:
					second_slam = false
					mode = SLAM_RECOVER
		SLAM_RECOVER, CHARGE_RECOVER:
			if clock >= (1.18 if phase==1 else 1.10):
				phase_turn += 1
				mode = PURSUE
				clock = 0.0
		CHARGE_READY:
			if clock>=_charge_windup():
				mode = CHARGE
				clock = 0.0
		CHARGE:
			_charge_step()
	_update_hud()
	queue_redraw()

func _update_hud() -> void:
	hud.text = "GÓLEM DEL SOL  %d/%d  ·  FASE %d/2  |  ALISE %d/%d" % [hp,FINAL_HP,phase,player.health, player.max_hp]
	health_bar.value = hp
	var cue := "CORAZA SOLAR  ·  ESQUIVA Y BUSCA LA ABERTURA"
	var tone := BRONZE if phase==1 else RAGE
	if hp<=0:
		cue = "GÓLEM DEL SOL DERRIBADO"
		tone = OPEN_COLOR
	elif mode==PHASE_CHANGE:
		cue = "FASE 2  ·  CORAZÓN SOLAR ENCENDIDO"
	elif mode==SLAM_READY:
		cue = "SEGUNDO GOLPE  ·  SAL DEL CÍRCULO" if second_slam else ("DOBLE GOLPE  ·  SAL DEL CÍRCULO" if phase==2 else "GOLPE SOLAR  ·  SAL DEL CÍRCULO")
	elif mode==CHARGE_READY:
		cue = "EMBESTIDA SOLAR  ·  SALTA O ESQUIVA"
	elif opening_active():
		cue = "ABERTURA  ·  DAÑO COMPLETO"
		tone = OPEN_COLOR
	boss_label.text = cue
	boss_label.add_theme_color_override("font_color",tone)

func _draw() -> void:
	super._draw()
	if hp<=0:
		return
	var heart := Vector2(0,-86)
	var color := BRONZE if phase==1 else RAGE
	if opening_active():
		color = OPEN_COLOR
	var pulse := 0.65+0.35*sin(visual_time*6.0)
	draw_circle(heart,11.0+3.0*pulse,Color(color,0.20),true,-1.0,true)
	draw_circle(heart,4.0+2.0*pulse,Color(color,0.95),true,-1.0,true)
	if mode==PHASE_CHANGE:
		var t := clampf(clock/PHASE_CHANGE_TIME,0.0,1.0)
		draw_arc(heart,13.0+74.0*t,0.0,TAU,44,Color(color,(1.0-t)*0.85),3.0,true)
