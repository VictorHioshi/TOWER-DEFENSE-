extends Node2D
## Presentation of Alise's powers: shader fire, sigils, meteors, blades and the
## Burst judgement. Follows confirmed casts; damage and timing live in the kit.
enum { ERUPTION, BLAST, BLADE, BEAM, SIGIL, STAR, DOME, GROUND, BULLET, TORNADO, FLAME, CIRCLE, CRACKS, SMOKE }
const SHADER := preload("res://assets/powers/power.gdshader")
const GRAIN := preload("res://assets/powers/grain.png")
## Form in the shader and picture it animates. Forms not listed are drawn by code.
const PAINT := {
	ERUPTION:[10,preload("res://assets/powers/fire_flame.png")],
	FLAME:[10,preload("res://assets/powers/fire_flame.png")],
	TORNADO:[9,preload("res://assets/powers/fire_tornado.png")],
	BLAST:[11,preload("res://assets/powers/fire_ball.png")],
	BEAM:[12,preload("res://assets/powers/fire_stream.png")],
	STAR:[13,preload("res://assets/powers/fire_comet.png")],
	BULLET:[14,preload("res://assets/powers/fire_comet.png")],
	GROUND:[15,preload("res://assets/powers/fire_ground.png")],
	CIRCLE:[16,preload("res://assets/powers/fire_circle.png")],
	CRACKS:[16,preload("res://assets/powers/ground_cracks.png")],
	BLADE:[17,preload("res://assets/powers/fire_stream.png")],
	SMOKE:[18,preload("res://assets/powers/grain.png")],
}
const LIMIT := 34
const NAMES := {
	&"reticula":"RETÍCULA CARMESÍ", &"ascuas":"LLUVIA DE ASCUAS", &"recarga":"RECARGA INFERNAL",
	&"danza":"DANZA ESCARLATA", &"ejecucion":"EJECUCIÓN DE CENIZA", &"escudo":"ÉGIDA CARMESÍ",
	&"rafaga":"RÁFAGA GEMELA", &"embestida":"EMBESTIDA CARMESÍ",
}
const HOT := Color("#fff3d8")
const GOLD := Color("#ffb14e")
var plates: Array[Dictionary] = []
var shells: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var motor: Node2D
var kit: Node
var veil: ColorRect
var veil_left := 0.0
var veil_total := 1.0
var veil_depth := 0.0
var dome: Dictionary = {}
var ground: Dictionary = {}
var charge_left := 0.0
var held: Dictionary = {}
var _rounds: Dictionary = {}
var banner: Node
var _seed := 0

func _ready() -> void:
	z_index = 5
	add_to_group(&"alise_power_fx")
	veil = ColorRect.new()
	veil.color = Color(0.05,0.01,0.07,0.0)
	veil.size = Vector2(3600,1800)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.z_as_relative = false
	veil.z_index = -2 # Over the painting and the deck, under every fighter.
	veil.hide()
	add_child(veil)

func bind(owner_motor: Node2D) -> void:
	motor = owner_motor
	kit = owner_motor.crimson_skills
	if not is_instance_valid(kit):
		return
	kit.ability_fx.connect(_cast)
	kit.reticle_round.connect(_round)
	kit.burst_judgement.connect(_judgement)
	kit.rush_contact.connect(func(at: Vector2, d: float) -> void:
		plate(BLAST,at,Vector2(250,250),0.42)
		_embers(at,d,14,330.0))
	kit.shield_guarded.connect(func(at: Vector2, _d: float) -> void:
		plate(BLAST,at,Vector2(190,190),0.40))

func _lite() -> bool:
	if not is_inside_tree():
		return true
	var profile := get_node_or_null("/root/VFXManager")
	return profile != null and profile.mobile_render_level >= 2

func _paint(form: int, extent: Vector2) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("grain",GRAIN)
	paint.set_shader_parameter("extent",extent)
	paint.set_shader_parameter("form",PAINT[form][0] if PAINT.has(form) else form)
	if PAINT.has(form):
		paint.set_shader_parameter("art",PAINT[form][1])
	return paint

## Adds one shader plate. Options: turn, delay, follow, palette, back, gain.
func plate(form: int, at: Vector2, extent: Vector2, life: float, options := {}) -> Dictionary:
	if plates.size() >= (18 if _lite() else LIMIT):
		_drop(0)
	_seed += 1
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = extent
	rect.pivot_offset = extent*0.5
	rect.rotation = options.get("turn",0.0)
	var paint := _paint(form,extent)
	paint.set_shader_parameter("seed",fposmod(float(_seed)*0.371,1.0) if not options.has("seed") else options.seed)
	paint.set_shader_parameter("gain",options.get("gain",1.0))
	if options.has("palette"):
		for i in 4:
			paint.set_shader_parameter(["cold","mid","warm","hot"][i],options.palette[i])
	rect.material = paint
	if options.get("back",false):
		rect.z_index = -6
	rect.hide()
	add_child(rect)
	var item := {"rect":rect,"paint":paint,"form":form,"at":at,"size":extent,"life":life,"age":-float(options.get("delay",0.0)),
		"follow":options.get("follow",false),"offset":at-motor.global_position,"fall":options.get("fall",Vector2.ZERO),"squash":options.get("squash",1.0),"mirror":options.get("mirror",1.0)}
	plates.append(item)
	_place(item)
	set_process(true)
	return item

## A plate that stays while somebody keeps asking for it (aura, rays).
func hold(key: StringName, form: int, at: Vector2, extent: Vector2, turn := 0.0, gain := 1.0, back := false) -> void:
	if not held.has(key):
		var rect := ColorRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var paint := _paint(form,extent)
		paint.set_shader_parameter("age",0.30)
		paint.set_shader_parameter("seed",float(held.size())*0.37)
		rect.material = paint
		if back:
			rect.z_index = -6
		add_child(rect)
		held[key] = {"rect":rect,"paint":paint,"clock":0.0,"seen":0}
	var item: Dictionary = held[key]
	item.seen = 3
	item.rect.size = extent
	item.rect.pivot_offset = extent*0.5
	item.rect.rotation = turn
	item.rect.position = to_local(at)-extent*0.5
	item.paint.set_shader_parameter("gain",gain)
	item.paint.set_shader_parameter("extent",extent)
	item.rect.show()
	set_process(true)

## Body of a projectile. Materials are shared, so rapid fire stays cheap.
func round_plate(look: StringName, extent: Vector2, direction: float) -> ColorRect:
	if not _rounds.has(look):
		var paint := _paint(BULLET,extent)
		if look == &"dorada":
			paint.set_shader_parameter("tint",Vector3(1.0,1.32,1.10))
		_rounds[look] = paint
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _rounds[look]
	extent.y *= 1.35
	rect.size = extent
	# The nose sits on the projectile; the wake trails behind it.
	rect.pivot_offset = Vector2(extent.x*0.94,extent.y*0.5)
	rect.position = -rect.pivot_offset
	rect.scale.x = direction
	return rect

func muzzle(at: Vector2, d: float, weapon: int, pitch := 0.0) -> void:
	var girth: float = [62.0,46.0,96.0][weapon]
	plate(BLAST,at+Vector2(d*8.0,0),Vector2(girth,girth),0.17)
	var turn := -pitch if d > 0.0 else PI+pitch
	plate(STAR,at+Vector2(d*cos(pitch),-sin(pitch))*girth*0.42,Vector2(girth*0.46,girth*1.25),0.13,{"turn":turn+PI*0.5})
	_embers(at,d*2.0,[3,2,7][weapon],210.0)

func strike(at: Vector2, d: float, weapon: int, heavy := false) -> void:
	var girth: float = [118.0,84.0,190.0][weapon]*(1.55 if heavy else 1.0)
	plate(BLAST,at,Vector2(girth,girth),0.44 if heavy else 0.30)
	_embers(at,-d*0.6,[6,4,12][weapon]*(2 if heavy else 1),260.0)

func _drop(index: int) -> void:
	plates[index].rect.queue_free()
	plates.remove_at(index)

func _place(item: Dictionary) -> void:
	var rect: ColorRect = item.rect
	rect.visible = item.age >= 0.0
	if item.age < 0.0:
		return
	var k := clampf(item.age/item.life,0.0,1.0)
	var at: Vector2 = motor.global_position+item.offset if item.follow else item.at
	at += item.fall*(1.0-k)
	rect.scale = Vector2(item.mirror,item.squash)
	rect.position = to_local(at)-item.size*0.5
	item.paint.set_shader_parameter("age",k)
	item.paint.set_shader_parameter("clock",item.age)

func _dim(depth: float, time: float) -> void:
	if time > veil_left or depth > veil_depth:
		veil_depth = depth
		veil_total = time
		veil_left = time

func _punch(zoom: float, shake: float) -> void:
	var fx = motor.combat_fx
	if is_instance_valid(fx):
		fx.shake_left = fx.SHAKE_TIME
		fx.shake_strength = maxf(fx.shake_strength,shake)
		if is_instance_valid(fx.camera):
			fx.camera.zoom *= zoom

func _embers(at: Vector2, d: float, count: int, speed: float) -> void:
	for i in (count/2 if _lite() else count):
		_seed += 1
		if sparks.size() > 130:
			sparks.pop_front()
		var q := fposmod(sin(float(_seed)*12.9898)*43758.5,1.0)
		var w := fposmod(sin(float(_seed)*78.233)*12543.1,1.0)
		sparks.append({"at":at,"v":Vector2.from_angle(-PI*(0.08+0.84*q))*speed*(0.35+0.85*w)+Vector2(d*70.0,0),"t":0.0,"life":0.35+0.55*q,"r":1.6+2.8*w})
	set_process(true)

func add(id: StringName, from: Vector2, to: Vector2, d: float) -> void:
	if id == &"casquillo":
		if shells.size() >= 10:
			shells.pop_front()
		_seed += 1
		shells.append({"from":from,"to":to,"d":d,"t":0.0,"seed":float(_seed)*1.7})
		set_process(true)

func _cast(id: StringName, from: Vector2, to: Vector2, d: float) -> void:
	var body: Vector2 = motor.global_position+Vector2(0,-24)
	if NAMES.has(id) and is_instance_valid(banner):
		banner.call_out(NAMES[id])
	match id:
		&"reticula":
			_dim(0.50,1.05)
			plate(SIGIL,from+Vector2(d*26.0,0),Vector2(190,190),0.95,{"squash":1.0,"turn":0.0,"follow":true})
			plate(SIGIL,to,Vector2(250,250),1.0,{"delay":0.05})
			plate(SIGIL,to,Vector2(130,130),0.9,{"delay":0.12})
			_embers(from,d,10,150.0)
		&"ascuas":
			_dim(0.55,1.35)
			var floor_at: Vector2 = kit.ascuas_floor
			var sky := floor_at+Vector2(-d*70.0,-300.0)
			plate(SIGIL,sky,Vector2(330,330),1.15,{"squash":0.42})
			plate(CIRCLE,floor_at+Vector2(0,-4),Vector2(338,119),1.05,{})
			for i in 4:
				var land := Vector2(to.x+[-58.0,46.0,-14.0,8.0][i],floor_at.y-8.0 if absf(to.y-floor_at.y)<89.0 else to.y)
				var last := i == 3
				var body_size := Vector2(150,330) if last else Vector2(96,230)
				var hit := 0.34+float(i)*0.17
				var path := Vector2(-d*150.0,-420.0)
				# The nose of the plate, at 83% of its height, is what lands.
				var turn := path.angle_to(Vector2(0,-1))*-1.0
				var center := land-Vector2(0,body_size.y*0.33).rotated(turn)
				plate(STAR,center,body_size,0.24,{"delay":hit-0.24,"fall":path,"turn":turn})
				plate(CRACKS,land+Vector2(0,12),Vector2(330,74) if last else Vector2(200,46),1.0,{"delay":hit})
				plate(BLAST,land+Vector2(0,-28),Vector2(330,330) if last else Vector2(210,210),0.60 if last else 0.46,{"delay":hit})
				plate(ERUPTION,land+Vector2(0,-88 if last else -52),Vector2(190,210) if last else Vector2(110,130),0.62,{"delay":hit})
		&"recarga":
			_dim(0.32,0.6)
			plate(ERUPTION,body+Vector2(0,-46),Vector2(170,250),0.85,{"follow":true,"back":true})
			plate(CIRCLE,body+Vector2(0,70),Vector2(262,92),0.9,{"follow":true})
			plate(BLAST,from+Vector2(d*22.0,-20),Vector2(150,150),0.42,{"follow":true})
			_embers(body,0.0,16,240.0)
		&"danza":
			_dim(0.40,0.8)
			plate(CIRCLE,body+Vector2(0,72),Vector2(412,145),0.85,{"follow":true})
			_blade(body,250.0,0.42,d,0.0)
			_punch(1.02,4.0)
		&"danza_giro":
			_blade(body,330.0,0.46,-d,2.1)
			_blade(body,250.0,0.40,d,4.0)
			plate(BLAST,body,Vector2(300,220),0.44)
			_embers(body,0.0,14,300.0)
			_punch(1.02,5.0)
		&"ejecucion":
			_dim(0.62,1.1)
			var floor_y: float = motor.global_position.y+50.0
			var foot := Vector2(to.x,maxf(to.y+48.0,floor_y-60.0) if to.y>floor_y-140.0 else to.y+48.0)
			plate(CIRCLE,foot,Vector2(338,119),0.95,{})
			plate(BEAM,from.lerp(to,0.5)+Vector2(0,-8),Vector2(maxf(120.0,from.distance_to(to)+30.0),64),0.34,{"delay":0.19,"turn":0.0 if d>0.0 else PI})
			plate(CRACKS,foot+Vector2(0,10),Vector2(430,92),1.25,{"delay":0.25})
			plate(SMOKE,foot+Vector2(0,-120),Vector2(420,330),1.25,{"delay":0.30})
			plate(BLAST,foot+Vector2(0,-50),Vector2(330,330),0.50,{"delay":0.25})
			plate(TORNADO,foot+Vector2(0,-186),Vector2(262,392),1.05,{"delay":0.25})
			get_tree().create_timer(0.25,false).timeout.connect(func() -> void:
				if is_instance_valid(motor):
					_embers(foot,0.0,26,430.0)
					_punch(1.06,12.0))
		&"escudo":
			_dim(0.30,0.5)
			plate(BLAST,body+Vector2(0,8),Vector2(260,260),0.45,{"follow":true})
			plate(CIRCLE,body+Vector2(0,72),Vector2(288,101),0.9,{"follow":true})
		&"contra":
			_blade(from,340.0,0.40,d,0.0)
			plate(ERUPTION,from+Vector2(d*92.0,-20),Vector2(150,190),0.6)
			_embers(from,d,16,360.0)
			_punch(1.03,8.0)
		&"rafaga":
			plate(BLAST,from,Vector2(210,210),0.4)
			_punch(1.03,8.0)
		&"embestida":
			_dim(0.42,0.6)
			plate(BLAST,body,Vector2(260,260),0.5)
			plate(BEAM,body+Vector2(d*110.0,6),Vector2(330,120),0.46,{"turn":0.0 if d>0.0 else PI})
			_punch(1.04,8.0)
		&"burst":
			_dim(0.62,1.5)
			plate(CIRCLE,body+Vector2(0,72),Vector2(538,189),1.5,{"follow":true})
			plate(TORNADO,body+Vector2(0,-118),Vector2(290,430),1.2,{"follow":true,"back":true,"delay":0.55})
			plate(SMOKE,body,Vector2(560,420),1.2,{"delay":0.66,"back":true})
			plate(BLAST,body,Vector2(430,430),0.60,{"delay":0.62})
			_punch(1.05,12.0)

func _blade(at: Vector2, extent: float, life: float, d: float, start: float) -> void:
	plate(BLADE,at,Vector2(extent,extent),life,{"follow":true,"squash":0.62,"mirror":d,"seed":start,"gain":1.15})

func _round(from: Vector2, to: Vector2, d: float, index: int, hit: bool) -> void:
	var last := index == 3
	var way := to-from
	var span := maxf(60.0,way.length())
	plate(BEAM,from+way*0.5,Vector2(span+24.0,118.0 if last else 46.0),0.42 if last else 0.20,{"turn":way.angle(),"gain":1.1})
	plate(BLAST,from+Vector2(d*10.0,0),Vector2(120,120) if last else Vector2(74,74),0.28)
	if hit:
		plate(BLAST,to,Vector2(320,320) if last else Vector2(130,130),0.56 if last else 0.34)
		_embers(to,d,24 if last else 7,380.0 if last else 220.0)
	if last:
		_punch(1.05,11.0)

func _judgement(from: Vector2, d: float, charging: bool) -> void:
	if charging:
		charge_left = 0.45
		_dim(0.66,1.3)
		plate(SIGIL,from+Vector2(d*60.0,-34),Vector2(230,230),0.75,{"follow":true})
		set_process(true)
		return
	var muzzle := from+Vector2(d*40.0,-34.0)
	for i in 3:
		plate(CRACKS,from+Vector2(d*(190.0+250.0*i),50),Vector2(400,84),1.3,{"delay":0.04+0.06*i})
	plate(SMOKE,from+Vector2(d*360.0,-40),Vector2(860,260),1.2,{"delay":0.18})
	for i in 4:
		plate(GROUND,from+Vector2(d*(150.0+160.0*i),8),Vector2(230,96),0.95,{"delay":0.05+0.05*i,"mirror":1.0 if i%2==0 else -1.0})
	plate(BEAM,muzzle+Vector2(d*650.0,0),Vector2(1300,215),0.90,{"turn":0.0 if d>0.0 else PI,"gain":1.1})
	plate(BLAST,muzzle,Vector2(210,210),0.45)
	_embers(muzzle,d*5.0,34,520.0)
	_punch(1.05,15.0)

func _process(delta: float) -> void:
	if not is_instance_valid(motor):
		return
	var real := delta
	if is_instance_valid(motor.combat_fx) and motor.combat_fx.is_hitstopped():
		delta *= 0.12
	for i in range(plates.size()-1,-1,-1):
		var item := plates[i]
		item.age += delta
		if item.age >= item.life:
			_drop(i)
		else:
			_place(item)
	for i in range(shells.size()-1,-1,-1):
		shells[i].t += delta
		if shells[i].t >= 0.62:
			shells.remove_at(i)
	for i in range(sparks.size()-1,-1,-1):
		sparks[i].t += delta
		if sparks[i].t >= sparks[i].life:
			sparks.remove_at(i)
	for item: Dictionary in held.values():
		item.clock += delta
		item.seen -= 1
		item.paint.set_shader_parameter("clock",item.clock)
		item.rect.visible = item.seen > 0
	charge_left = maxf(0.0,charge_left-delta)
	veil_left = maxf(0.0,veil_left-real)
	veil.visible = veil_left > 0.0
	if veil.visible:
		var k := 1.0-veil_left/veil_total
		veil.color.a = veil_depth*smoothstep(0.0,0.10,k)*(1.0-smoothstep(0.62,1.0,k))
		veil.position = to_local(motor.global_position)-veil.size*0.5
	else:
		veil_depth = 0.0
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(kit):
		return
	# Long-lived plates follow the real state instead of a fixed clock.
	if kit.shield_left > 0.0 and dome.is_empty():
		dome = plate(DOME,motor.global_position+Vector2(0,-16),Vector2(178,178),1.0,{"follow":true})
	if not dome.is_empty():
		if kit.shield_left <= 0.0 or not is_instance_valid(dome.rect):
			dome.life = 0.0
			dome = {}
		else:
			dome.life = dome.age+maxf(0.12,kit.shield_left) if kit.shield_left < 0.35 else maxf(dome.age*1.6,dome.age+4.0)
	if kit.scorch_left > 0.0 and ground.is_empty():
		ground = plate(GROUND,kit.scorch_at+Vector2(0,0),Vector2(250,112),kit.scorch_left)
	elif kit.scorch_left <= 0.0:
		ground = {}

func _draw() -> void:
	for shell in shells:
		var t: float = shell.t
		var k := t/0.62
		var at := to_local(shell.from)+Vector2(-shell.d*(70.0+20.0*sin(shell.seed))*t,-150.0*t+620.0*t*t)
		at.y = minf(at.y,to_local(shell.to).y)
		draw_set_transform(at,shell.seed+t*22.0)
		draw_rect(Rect2(-3.2,-1.4,6.4,2.8),Color("#6a3b1c",1.0-k*k))
		draw_rect(Rect2(-2.8,-1.1,5.6,1.5),Color("#ffd98a",1.0-k*k))
		draw_set_transform(Vector2.ZERO)
	for spark in sparks:
		var t: float = spark.t
		var fade := 1.0-t/float(spark.life)
		var drag := (1.0-exp(-3.2*t))/3.2
		var at := to_local(spark.at)+Vector2(spark.v)*drag+Vector2(0,150.0*t*t)
		var tail := Vector2(spark.v).normalized()*(4.0+13.0*fade)*exp(-3.0*t)
		draw_line(at-tail,at,Color(1.0,0.36,0.16,fade*0.85),spark.r*1.7,true)
		draw_circle(at,spark.r*0.62,Color(HOT,fade),true,-1.0,true)
	if charge_left > 0.0:
		var k := 1.0-charge_left/0.45
		var hub := to_local(motor.global_position)+Vector2(motor.facing*60.0,-34.0)
		for i in 14:
			var ray := Vector2.from_angle(TAU*float(i)/14.0+0.4)
			var far := lerpf(170.0,14.0,k)*(0.8+0.2*sin(float(i)*2.3))
			draw_line(hub+ray*far,hub+ray*(far+40.0*(1.0-k)+4.0),Color(GOLD,k),2.8,true)
