extends Node2D
## Heavy layer for Alise's powers: filled crescents, layered fire and the Burst
## judgement. Listens to confirmed casts; never touches damage or timing.
const INK := Color("#6d0d2b")
const RED := Color("#ff3049")
const GOLD := Color("#ffb14e")
const HOT := Color("#fff3d8")
const LIFE := {&"danza":0.72,&"ejecucion":0.95,&"escudo":0.55,&"juicio":0.80,&"carga":0.45,&"casquillo":0.62}
var casts: Array[Dictionary] = []
var motor: Node2D
var kit: Node

func _ready() -> void:
	z_index = 5
	set_process(false)

func bind(owner_motor: Node2D) -> void:
	motor = owner_motor
	kit = owner_motor.crimson_skills
	if not is_instance_valid(kit):
		return
	kit.ability_fx.connect(func(id: StringName, from: Vector2, to: Vector2, d: float) -> void:
		if id in [&"danza",&"ejecucion",&"escudo"]:
			add(id,from,to,d))
	kit.burst_judgement.connect(func(from: Vector2, d: float, charging: bool) -> void:
		add(&"carga" if charging else &"juicio",from,from,d))

func add(id: StringName, from: Vector2, to: Vector2, d: float) -> void:
	if casts.size() >= 14:
		casts.pop_front()
	casts.append({"id":id,"from":from,"to":to,"d":d,"t":0.0,"seed":fposmod(from.x*0.137+casts.size()*1.7,TAU)})
	set_process(true)

func _process(delta: float) -> void:
	var fx = motor.combat_fx if is_instance_valid(motor) else null
	if is_instance_valid(fx) and fx.is_hitstopped():
		delta *= 0.15
	for i in range(casts.size()-1,-1,-1):
		casts[i].t += delta
		if casts[i].t >= LIFE[casts[i].id]:
			casts.remove_at(i)
	queue_redraw()
	if casts.is_empty():
		set_process(false)

## Tapered crescent with a bright leading edge, as one coloured strip.
func _crescent(center: Vector2, radius: float, squash: float, from: float, to: float, width: float, tail: Color, tip: Color) -> void:
	const STEPS := 22
	var points := PackedVector2Array()
	var paint := PackedColorArray()
	var order := PackedInt32Array()
	for i in STEPS+1:
		var u := float(i)/STEPS
		var ray := Vector2.from_angle(lerpf(from,to,u))
		var thick := width*smoothstep(0.0,0.72,u)*(1.0-smoothstep(0.80,1.0,u))+0.3
		var ink := tail.lerp(tip,u*u)
		points.append(center+ray*(radius+thick*0.35)*Vector2(1.0,squash))
		points.append(center+ray*(radius-thick)*Vector2(1.0,squash))
		paint.append(ink)
		paint.append(Color(ink,ink.a*0.12))
		if i < STEPS:
			var k := i*2
			order.append_array(PackedInt32Array([k,k+1,k+3,k,k+3,k+2]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),order,points,paint)

func _tongue(foot: Vector2, tall: float, girth: float, sway: float, ink: Color) -> void:
	if tall < 3.0 or girth < 0.6 or ink.a < 0.01:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 7:
		var u := float(i)/6.0
		var wide := girth*(1.0-u)*(0.72+0.55*sin(PI*minf(1.0,u*1.6)))
		var spine := foot+Vector2(sin(u*3.4+sway)*girth*0.55*u,-tall*u)
		left.append(spine-Vector2(wide+0.05,0))
		right.append(spine+Vector2(wide+0.05,0))
	var points := PackedVector2Array()
	var paint := PackedColorArray()
	var order := PackedInt32Array()
	for i in 7:
		points.append(left[i])
		points.append(right[i])
		# Dense at the root, dissolving toward the tip.
		var body := Color(ink,ink.a*(1.0-pow(float(i)/6.0,1.6)))
		paint.append(body)
		paint.append(body)
		if i < 6:
			var k := i*2
			order.append_array(PackedInt32Array([k,k+1,k+3,k,k+3,k+2]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),order,points,paint)

func _draw() -> void:
	for cast in casts:
		var k: float = cast.t/LIFE[cast.id]
		match cast.id:
			&"danza": _dance(cast,k)
			&"ejecucion": _execution(cast)
			&"escudo": _ward(k)
			&"carga": _gather(k)
			&"juicio": _judgement(cast,k)
			&"casquillo": _shell(cast,k)

func _shell(cast: Dictionary, k: float) -> void:
	var t: float = cast.t
	var at := to_local(cast.from)+Vector2(-cast.d*(70.0+20.0*sin(cast.seed))*t,-150.0*t+620.0*t*t)
	at.y = minf(at.y,to_local(cast.to).y)
	draw_set_transform(at,cast.seed+t*22.0)
	draw_rect(Rect2(-3.2,-1.4,6.4,2.8),Color("#6a3b1c",1.0-k*k))
	draw_rect(Rect2(-2.8,-1.1,5.6,1.5),Color("#ffd98a",1.0-k*k))
	draw_set_transform(Vector2.ZERO)

func _dance(cast: Dictionary, k: float) -> void:
	var hub := to_local(motor.global_position)+Vector2(0,-26)
	var fade := 1.0-smoothstep(0.62,1.0,k)
	var turn: float = cast.d*(k*TAU*1.55)
	for blade in 3:
		var start := turn+TAU*float(blade)/3.0
		var sweep: float = cast.d*2.05
		var radius := lerpf(58.0,146.0,sqrt(k))-float(blade)*11.0
		_crescent(hub,radius,0.50,start-sweep,start,40.0,Color(INK,0.0),Color(INK,fade*0.72))
		_crescent(hub,radius,0.50,start-sweep*0.82,start,27.0,Color(RED,0.0),Color(RED,fade*0.92))
		_crescent(hub,radius+3.0,0.50,start-sweep*0.45,start,9.0,Color(GOLD,0.0),Color(HOT,fade))

func _execution(cast: Dictionary) -> void:
	var t: float = cast.t-0.25
	if t < 0.0:
		return
	var ground := to_local(Vector2(cast.to.x,cast.to.y+48.0))
	var k := clampf(t/0.70,0.0,1.0)
	var rise := sin(PI*pow(k,0.42))
	var fade := 1.0-smoothstep(0.55,1.0,k)
	draw_set_transform(ground,0.0,Vector2(1.0,0.24))
	draw_circle(Vector2.ZERO,96.0*sqrt(k)+12.0,Color(INK,0.62*fade),true,-1.0,true)
	draw_arc(Vector2.ZERO,118.0*sqrt(k)+8.0,0.0,TAU,40,Color(GOLD,fade),7.0*(1.0-k)+1.5,true)
	draw_set_transform(Vector2.ZERO)
	for layer: Array in [[1.0,1.0,Color(INK,0.80*fade)],[0.82,0.74,Color(RED,0.92*fade)],[0.58,0.48,Color(GOLD,fade)],[0.36,0.24,Color(HOT,fade)]]:
		for i in 7:
			var side := (float(i)-3.0)*0.72+0.35*sin(cast.seed+float(i)*2.4)
			var flick := 0.80+0.20*sin(cast.t*27.0+float(i)*2.1+cast.seed)
			var tall: float = (236.0-54.0*absf(side))*rise*layer[0]*flick
			_tongue(ground+Vector2(side*21.0,2),tall,31.0*layer[1]*(1.0-0.12*absf(side)),cast.t*11.0+float(i)*1.9+cast.seed,layer[2])

func _ward(k: float) -> void:
	var hub := to_local(motor.global_position)+Vector2(0,-14)
	var fade := 1.0-k
	_crescent(hub,62.0+26.0*sqrt(k),1.0,-PI*0.5-2.6*sqrt(k),-PI*0.5,18.0,Color(RED,0.0),Color(GOLD,fade))
	_crescent(hub,62.0+26.0*sqrt(k),1.0,-PI*0.5+2.6*sqrt(k),-PI*0.5,18.0,Color(RED,0.0),Color(GOLD,fade))
	draw_circle(hub,62.0,Color(RED,0.24*fade),true,-1.0,true)
	for i in 6:
		var angle := TAU*float(i)/6.0+0.26
		var cell := PackedVector2Array()
		for j in 7:
			cell.append(hub+Vector2.from_angle(angle)*36.0+Vector2.from_angle(TAU*float(j)/6.0)*17.0*minf(1.0,k*5.0))
		draw_polyline(cell,Color(HOT,fade*0.85),1.8,true)

func _gather(k: float) -> void:
	var d: float = motor.facing
	var hub := to_local(motor.global_position)+Vector2(d*52.0,-34.0)
	for i in 12:
		var ray := Vector2.from_angle(TAU*float(i)/12.0+0.4)
		var far := lerpf(150.0,18.0,k)*(0.8+0.2*sin(float(i)*2.3))
		draw_line(hub+ray*far,hub+ray*(far+34.0*(1.0-k)+4.0),Color(GOLD,k),2.6,true)
	draw_circle(hub,8.0+27.0*k,Color(RED,0.40*k),true,-1.0,true)
	draw_circle(hub,3.0+13.0*k,Color(HOT,k),true,-1.0,true)

func _judgement(cast: Dictionary, k: float) -> void:
	var d: float = cast.d
	var from := to_local(cast.from)+Vector2(d*46.0,-34.0)
	var open := smoothstep(0.0,0.08,k)*(1.0-smoothstep(0.52,1.0,k))
	if open < 0.02:
		return
	# Soft vertical falloff in one coloured strip; rough edges crawl forward.
	const COLUMNS := 30
	const REACH := 1300.0
	var bands := [[-1.0,Color(INK,0.0)],[-0.80,Color(INK,0.55)],[-0.55,Color(RED,0.88)],[-0.30,Color(GOLD,0.97)],[-0.13,HOT],
		[0.13,HOT],[0.30,Color(GOLD,0.97)],[0.55,Color(RED,0.88)],[0.80,Color(INK,0.55)],[1.0,Color(INK,0.0)]]
	var points := PackedVector2Array()
	var paint := PackedColorArray()
	var order := PackedInt32Array()
	for c in COLUMNS+1:
		var u := float(c)/COLUMNS
		var x := REACH*u*u*0.45+REACH*u*0.55
		var half := 78.0*open*smoothstep(-0.05,0.09,u)*(1.0+0.10*sin(x*0.045-cast.t*62.0)+0.06*sin(x*0.11-cast.t*95.0))
		for band: Array in bands:
			points.append(from+Vector2(d*x,float(band[0])*half))
			paint.append(Color(band[1],band[1].a*open))
		if c < COLUMNS:
			for j in bands.size()-1:
				var q: int = c*bands.size()+j
				var w: int = q+bands.size()
				order.append_array(PackedInt32Array([q,q+1,w+1,q,w+1,w]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),order,points,paint)
	draw_circle(from,25.0*open,Color(GOLD,0.35*open),true,-1.0,true)
	draw_circle(from,17.0*open,Color(HOT,open),true,-1.0,true)
	for i in 10:
		var x := fposmod(cast.t*1500.0+float(i)*137.0,1100.0)+40.0
		var y := (72.0+16.0*sin(float(i)*4.1))*open*(1.0 if i%2==0 else -1.0)
		draw_line(from+Vector2(d*x,y),from+Vector2(d*(x+58.0),y*0.93),Color(GOLD,0.85*open),2.4,true)
