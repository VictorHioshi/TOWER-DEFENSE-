extends Node2D
## Presentation only: damage and cooldowns live in CrimsonSkills.
const CANNON := preload("res://assets/crimson/canon_fantasma.png")
const EMBER := Color("#e72942")
const ORANGE := Color("#ff862c")
const GOLD := Color("#ffd274")
const CORE := Color("#fff0ca")
const DURATIONS := {
	&"reticula": 0.75, &"ascuas": 1.10, &"ascuas_impact": 0.34,
	&"recarga": 0.82, &"danza": 0.68, &"ejecucion": 0.89, &"ejecucion_impact": 0.50,
	&"escudo": 0.60, &"escudo_impact": 0.36, &"burst": 1.10,
	&"rafaga": 0.51, &"embestida": 0.52
}
var ticks := 0.0
var last_position := Vector2.ZERO
var motifs: Array[Dictionary] = []
var had_shield := false
var entry := 0.0
@onready var player: Node2D = $"../Alise"
@onready var skills: Node = $"../Alise/CrimsonSkills"

func _ready() -> void:
	z_index = 2
	last_position = player.global_position
	skills.ability_fx.connect(_effect)

func _effect(id: StringName, origin: Vector2, target: Vector2, direction: float) -> void:
	if not DURATIONS.has(id):
		return
	if motifs.size() >= 15:
		motifs.pop_front()
	motifs.append({"id":id,"time":0.0,"life":DURATIONS[id],"from":to_local(origin),"to":to_local(target),"dir":direction})
	queue_redraw()

func _process(dt: float) -> void:
	ticks += dt
	var paused: bool = is_instance_valid(player.combat_fx) and player.combat_fx.is_hitstopped()
	var step: float = 0.0 if paused else dt
	for i in range(motifs.size() - 1, -1, -1):
		motifs[i].time += step
		if motifs[i].time >= motifs[i].life:
			motifs.remove_at(i)
	var shielding: bool = skills.shield_left > 0.0
	if had_shield and not shielding:
		_effect(&"escudo_impact", player.global_position, player.global_position, 1.0)
	had_shield = shielding
	var active: bool = skills.burst_left > 0.0
	entry = move_toward(entry, 1.0 if active else 0.0, dt * (4.5 if active else 7.0))
	if is_instance_valid(player):
		last_position = player.global_position
	queue_redraw()

func aura_line(points: PackedVector2Array, tint: Color, opacity: float, width: float) -> void:
	draw_polyline(points, Color(tint, opacity * 0.20), width * 3.0, true)
	draw_polyline(points, Color(tint, opacity), width, true)

func arc(at: Vector2, radius: float, a: float, b: float, tint: Color, opacity: float, width: float) -> void:
	draw_arc(at,maxf(radius,1.0),a,b,32,Color(tint,opacity),width,true)

func ray(a: Vector2,b: Vector2,gain: float,width: float,tint: Color=ORANGE) -> void:
	draw_line(a,b,Color(EMBER,gain * 0.27),width * 3.4,true)
	draw_line(a,b,Color(tint,gain * 0.80),width * 1.6,true)
	draw_line(a,b,Color(CORE,gain),width * 0.45,true)

func star(at: Vector2,r: float,opacity: float) -> void:
	draw_circle(at,r * 0.75,Color(ORANGE,opacity * 0.17),true,-1,true)
	draw_circle(at,maxf(1.0,r * 0.22),Color(CORE,opacity),true,-1,true)
	for i in range(4):
		var d := Vector2.from_angle(float(i)*PI*0.5)
		draw_line(at + d * 2,at + d * r,Color(GOLD,opacity*0.83),1.8,true)

func burst_at(at: Vector2,d: float) -> void:
	if entry <= 0.0:
		return
	var feet := at + Vector2(0,44)
	var moving: float = absf(player.velocity.x) / 390.0
	var speed := clampf(moving,0.0,1.75)
	var hair := at+Vector2(-18*d,-27)
	# Subtle afterglow behind the hair, two deliberately asymmetric flame paths.
	for i in range(6):
		var offset := float(i)
		var flap := sin(ticks * 11.0 + offset * 0.96)
		var points := PackedVector2Array([hair+Vector2(offset*(-3.3)*d,offset*1.8),
			hair+Vector2((-21.0-offset*5.2-speed*7.0)*d,17.0+offset*2.7+flap*3),
			hair+Vector2((-35.0-offset*7.0-speed*21.0)*d,8.0+offset*6.7+flap*7)])
		aura_line(points, GOLD if i%3 == 0 else ORANGE,entry * (0.16+0.03*offset),2.2)
	draw_set_transform(feet,0.0,Vector2(1.0,0.29))
	arc(Vector2.ZERO,49,0,TAU,EMBER,entry*0.44,5)
	arc(Vector2.ZERO,50,ticks*5,ticks*5+1.9,GOLD,entry*0.76,2.8)
	arc(Vector2.ZERO,56,ticks*5+PI,ticks*5+PI+1.2,ORANGE,entry*0.57,2.2)
	draw_set_transform(Vector2.ZERO)
	for i in range(11):
		var u := fposmod(ticks * (0.75+float(i%4)*0.1) + float(i)*0.147,1.0)
		var px := feet + Vector2(sin(float(i)*3.1+ticks*2.0)*46.0 - speed*u*26.0*d,-u*118.0)
		draw_circle(px,1.3+float(i%3)*0.42,Color(GOLD,entry*sin(u*PI)*0.82),true,-1,true)
	for i in range(2):
		var f := float(i)
		var bob := sin(ticks*5.3+f*2.2)*5.0
		var at_cannon := at+Vector2(lerpf(-57.0,45.0,f)*d,-72.0-f*25.0+bob)
		var w := 90.0 if i==1 else 76.0
		var h: float = w * float(CANNON.get_height())/float(CANNON.get_width())
		draw_set_transform(at_cannon,(-0.11+0.09*f)*d,Vector2(d,1.0))
		draw_texture_rect(CANNON,Rect2(-w*0.5,-h*0.5,w,h),false,Color(1,1,1,entry*(0.80+0.20*f)))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not is_instance_valid(player) or not is_instance_valid(skills):
		return
	var at := to_local(last_position)
	var facing: float = player.facing
	burst_at(at, facing)
	var center := at + Vector2(0,-15)
	if skills.shield_left > 0.0:
		draw_circle(center,56,Color(ORANGE,0.10),true,-1,true)
		arc(center,61,0,TAU,GOLD,0.56,2.4)
		arc(center,65,ticks*2.5,ticks*2.5+1.9,ORANGE,0.85,2.2)
		arc(center,67,-ticks*2.4,-ticks*2.4+1.38,EMBER,0.65,3.1)
	for fx in motifs:
		draw_effect(fx,at)

func draw_effect(fx: Dictionary,player_at: Vector2) -> void:
	var t: float = fx.time
	var k: float = clampf(t/fx.life,0,1)
	var fade: float = 1.0-k
	var a: Vector2 = fx.from
	var b: Vector2 = fx.to
	var d: float = fx.dir
	match fx.id:
		&"reticula":
			var r := lerpf(88.0,29.0,smoothstep(0.0,0.34,t))
			arc(b,r,0,TAU,GOLD,0.88*fade,2.1)
			arc(b,r+10.0,t*5,t*5+TAU*0.80,EMBER,fade,3.6)
			for i in range(4):
				var v := Vector2.from_angle(float(i)*PI*0.5)
				draw_line(b+v*(r-11.0),b+v*(r+12.0),Color(CORE,fade),1.65,true)
			if t < 0.21:
				ray(a,b,1.0-smoothstep(0.045,0.21,t),5.5)
				star(b,26,1.0-smoothstep(0.05,0.23,t))
		&"ascuas":
			for i in range(8):
				var ii := float(i)
				var hit_time := 0.34 + floorf(ii*0.5)*0.17
				var q := clampf((t - hit_time + 0.30)/0.30,0.0,1.0)
				var x := (ii-3.5)*24.0
				var ground := b + Vector2(x,0)
				var p := ground + Vector2((1-q)*-60.0,-(1-q)*230.0)
				if q>0.0 and q<1.0:
					ray(p,p+Vector2(-15,-48),0.77,2.8,GOLD)
					star(p,9.0,0.85)
				elif q>=1.0 and t < hit_time + 0.26:
					splinters(ground,clampf((t-hit_time)/0.26,0.0,1.0),0.45)
			draw_set_transform(b,0,Vector2(1.0,0.27))
			arc(Vector2.ZERO,108,0,TAU,EMBER,maxf(0.0,0.8-k),2)
			draw_set_transform(Vector2.ZERO)
		&"ascuas_impact", &"ejecucion_impact":
			splinters(b,k,0.6 if fx.id == &"ascuas_impact" else 1.15)
		&"recarga":
			for i in range(3):
				var p := player_at+Vector2(0,-12-float(i)*12)
				draw_set_transform(p,0,Vector2(1.0,0.42))
				arc(Vector2.ZERO,34+10*k,t*10+i*2,t*10+i*2+3.7,GOLD,fade,3)
			draw_set_transform(Vector2.ZERO)
			star(player_at+Vector2(23*d,-26),20.0+22.0*k,fade)
		&"danza":
			arc(a,lerpf(26.0,110.0,k),t*8,t*8+TAU*0.94,GOLD,fade,3.6)
			for i in range(12):
				var v := Vector2.from_angle(float(i)*TAU/12.0+t*4.0)
				ray(a+v*(22.0+k*58.0),a+v*(36.0+k*117.0),fade,3.0)
			star(a,34,fade)
		&"ejecucion":
			var floor_at := Vector2(b.x, to_local($"../Golem".global_position).y)
			draw_set_transform(floor_at,0,Vector2(1.0,0.25))
			arc(Vector2.ZERO,84,0,TAU,EMBER,fade,3.6)
			arc(Vector2.ZERO,84,t*3.0,t*3.0+PI,GOLD,fade,3.0)
			draw_set_transform(Vector2.ZERO)
			if t < 0.25:
				ray(a,b,fade,2.0,EMBER)
			else:
				splinters(floor_at,clampf((t-0.25)/0.64,0,1),1.10)
		&"escudo", &"escudo_impact":
			arc(player_at+Vector2(0,-12),lerpf(43,85,k),0,TAU,GOLD,fade,3.5)
			splinters(player_at+Vector2(0,-12),k,0.49)
		&"burst":
			star(player_at+Vector2(0,-29),lerpf(42,104,k),fade*0.62)
			splinters(player_at+Vector2(0,48),k,1.25)
		&"rafaga":
			for i in range(2):
				var f := float(i)
				var from := a+Vector2(0,-9.0+16.0*f)
				var cannon := player_at + Vector2(lerpf(-21.0,88.0,f)*d,-72.0-25.0*f)
				var finish := from + Vector2(460*d*minf(1.0,0.24+k*2.5),0)
				if t < 0.16 and entry > 0.0:
					star(cannon,27,fade)
					ray(cannon,from+Vector2(53*d,0),fade*(1.0-smoothstep(0.07,0.16,t)),5.5,GOLD)
				ray(from,finish,fade,lerpf(9.0,2.0,k),GOLD)
				star(from,19,fade)
		&"embestida":
			var tip := player_at+Vector2(24*d,-8)
			for i in range(5):
				var ice := float(i)*8.0
				var p := tip+Vector2(-14.0*ice/8.0*d,ice-15.0)
				var trail := PackedVector2Array([p,p+Vector2(-57*d,-11+ice*0.4),p+Vector2(-121*d,ice*0.6-11)])
				aura_line(trail, GOLD if i%2 == 0 else EMBER,fade*0.80,3.8)
			star(tip,25,fade)

func splinters(at: Vector2,k: float,r: float) -> void:
	var fall := (1.0-k)*r
	draw_circle(at,20.0*fall,Color(ORANGE,0.27*fall),true,-1,true)
	for i in range(9):
		var ii := float(i)
		var x := (ii-4.0)*13.0*r*(0.6+k)
		var h := sin(k*PI*0.9)*r*(47.0+float(i%4)*17.0)
		var p := at+Vector2(x,-h)
		ray(at+Vector2(x*0.44,-k*6),p,fall*0.82,4.0*(1.0-k)+0.9)
		if k>0.20:
			star(p,maxf(3.0,8.0*fall),fall)
