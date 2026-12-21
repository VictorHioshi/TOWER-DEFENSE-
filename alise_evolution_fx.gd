extends Node2D
## Purely cosmetic layer: does not own hitboxes, cooldowns, movement or damage.
const FIRE := preload("res://assets/alise/evolution/fx_crimson_variants.png")
const IMPACT := preload("res://assets/alise/evolution/fx_explosion_variants.png")
const SHADER := preload("res://assets/alise/evolution/emission.gdshader")
const MAX_BURSTS := 8
var kit: Node
var actor: Node2D
var rig: Node2D
var clock := 0.0
var activation := -1.0
var fade := 0.0
var events: Array[Dictionary] = []
var profile := 1
var was_active := false
var effects_drawn := 0

func setup(p: Node2D, k: Node, r: Node2D) -> void:
	actor = p
	kit = k
	rig = r
	var fx := ShaderMaterial.new()
	fx.shader = SHADER
	material = fx
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	kit.ability_fx.connect(_cast)
	kit.cannon_volley.connect(_volley)
	kit.cannon_hit.connect(_contact)
	kit.rush_contact.connect(_contact)
	set_process(true)

func _cast(id: StringName, at: Vector2, target: Vector2, direction: float) -> void:
	if id == &"burst":
		activation = 0.0
	elif id in [&"reticula", &"ejecucion", &"ascuas", &"rafaga", &"embestida", &"danza"]:
		_add(at if id == &"danza" else target, direction, 3 if id == &"ascuas" else 0, 0.32, 0.0)

func _volley(a: Vector2, b: Vector2, d: float) -> void:
	_add(a,d,4,0.15,0.0)
	_add(b,d,4,0.15,0.0)

func _contact(at: Vector2,d: float) -> void:
	_add(at,d,2,0.30,0.0)

func _add(at: Vector2, d: float, cell: int, life: float, delay: float) -> void:
	if events.size() >= MAX_BURSTS:
		events.pop_front()
	events.append({"at":to_local(at),"dir":d,"cell":cell,"age":-delay,"life":life})

func _process(dt: float) -> void:
	if not is_instance_valid(actor):
		return
	profile = int(get_node("/root/VFXManager").evolution_quality)
	var active: bool = kit.burst_left > 0.0
	var had_visual := fade > 0.0 or activation >= 0.0 or not events.is_empty()
	var frozen: bool = is_instance_valid(actor.combat_fx) and actor.combat_fx.is_hitstopped()
	var step := 0.0 if frozen else dt
	clock = fposmod(clock+step,100.0)
	fade = move_toward(fade,1.0 if active else 0.0,step*(3.5 if active else 2.2))
	if was_active and not active:
		_add(actor.global_position,actor.facing,7,0.55,0.0)
	was_active = active
	if activation >= 0.0:
		activation += step
		if activation > 1.05:
			activation = -1.0
	for i in range(events.size()-1,-1,-1):
		events[i].age += step
		if events[i].age >= events[i].life:
			events.remove_at(i)
	if active or had_visual or not events.is_empty():
		queue_redraw()

func _stamp(tex: Texture2D, rows: int, cell: int, pos: Vector2, span: float, angle: float, opacity: float, mirror := false) -> void:
	var tile := Vector2(tex.get_width()/4.0,tex.get_height()/float(rows))
	var src := Rect2(Vector2(float(cell%4)*tile.x,floorf(float(cell)/4.0)*tile.y),tile)
	var dest := Vector2(span,span*tile.y/tile.x)
	draw_set_transform(pos,angle,Vector2(-1.0 if mirror else 1.0,1.0))
	draw_texture_rect_region(tex,Rect2(-dest*0.5,dest),src,Color(1,1,1,clampf(opacity,0.0,1.0)),false,true)
	draw_set_transform(Vector2.ZERO)
	effects_drawn += 1

func _draw() -> void:
	effects_drawn = 0
	if not is_instance_valid(actor):
		return
	var center := to_local(actor.global_position) + Vector2(0,-12.0-float(rig.burst_hover_offset))
	if fade > 0.0:
		var layers := [1,2,3][profile] as int
		for i in range(layers):
			var pulse := 0.5+0.5*sin(clock*3.2+float(i)*2.1)
			var radius := 112.0+float(i)*25.0+8.0*pulse
			_stamp(FIRE,2,0,center+Vector2(0,21.0),radius,clock*0.43*(1.0 if i%2==0 else -1.0),fade*(0.15+0.08*pulse))
		for i in range([8,14,22][profile]):
			var u := fposmod(clock*0.65+float(i)*0.173,1.0)
			var direction := float(i)*2.399+clock*0.48
			var point := center+Vector2(cos(direction)*lerpf(24.0,56.0,u),lerpf(38.0,-75.0,u))
			var gain := fade*sin(u*PI)
			draw_line(point+Vector2(-2,8),point,Color(1.0,0.15,0.035,gain*0.35),2.4,true)
			draw_circle(point,1.0+float(i%3)*0.35,Color(1.0,0.72,0.28,gain*0.75),true,-1,true)
	if activation >= 0.0:
		var t := activation
		if t < 0.22:
			_stamp(FIRE,2,7,center,lerpf(160.0,28.0,t/0.22),-clock*2.4,0.4+0.25*t/0.22)
		else:
			var k := clampf((t-0.22)/0.7,0.0,1.0)
			_stamp(IMPACT,3,0,center,lerpf(32.0,230.0,1.0-pow(1.0-k,2.0)),0.0,(1.0-k)*0.47)
			if profile > 0:
				_stamp(FIRE,2,3,center+Vector2(0,20.0),lerpf(80.0,180.0,k),0.0,(1.0-k)*0.34)
	for e in events:
		if e.age < 0.0:
			continue
		var k: float = clampf(e.age/e.life,0.0,1.0)
		_stamp(FIRE,2,e.cell,e.at,lerpf(42.0,99.0,k),0.0,(1.0-k)*0.64,e.dir<0.0)
