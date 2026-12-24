extends Control
## The living hall: a wide plaza the player can look around, Alise at full
## size, her companion, weather and touch reactions. It owns no game state.
signal spoke(line: String)
signal touched(zone: StringName)
signal gate_pressed

const PLAZA := preload("res://assets/ui/vestibule/plaza.webp")
const ALISE := preload("res://assets/ui/vestibule/alise.webp")
const LANCER := preload("res://assets/ui/vestibule/lancero.webp")
const GRAIN := preload("res://assets/powers/grain.png")
const FLAME := preload("res://assets/powers/fire_ball.png")
## grade, lift, light on the silhouette, night
const HOURS := {
	&"alba":[Vector3(1.0,0.90,0.90),Vector3(0.03,0.0,0.03),Vector3(1.0,0.72,0.62),0.10],
	&"dia":[Vector3(1.0,0.98,0.96),Vector3.ZERO,Vector3(1.0,0.90,0.68),0.0],
	&"ocaso":[Vector3(0.92,0.70,0.66),Vector3(0.06,0.01,0.02),Vector3(1.0,0.56,0.28),0.32],
	&"noche":[Vector3(0.34,0.42,0.72),Vector3(0.0,0.005,0.03),Vector3(0.55,0.70,1.0),1.0],
}
const HOUR_ORDER: Array[StringName] = [&"auto",&"alba",&"dia",&"ocaso",&"noche"]

class Weather extends Control:
	var night := 0.0
	var clock := 0.0
	var sparks: Array[Dictionary] = []
	func _draw() -> void:
		# Red petals by day; embers and fireflies after dark.
		var count := 26
		for i in count:
			var k := float(i)
			var pace := 26.0+fposmod(k*17.3,30.0)
			var x := fposmod(k*173.7+clock*pace*1.5+sin(clock*0.8+k)*30.0,size.x+80.0)-40.0
			if fposmod(k*0.381,1.0) > night:
				var y := fposmod(k*97.1+clock*pace,size.y+60.0)-30.0
				var turn := clock*(0.9+fposmod(k*0.37,1.0))+k
				var big := 3.2+fposmod(k*1.7,4.0)
				draw_set_transform(Vector2(x,y),turn,Vector2(1.0,0.35+0.65*absf(sin(turn*1.3))))
				draw_colored_polygon(PackedVector2Array([Vector2(-big,0),Vector2(-big*0.2,-big*0.6),Vector2(big*1.2,0),Vector2(-big*0.2,big*0.6)]),
					Color("#c83446") if i%3 else Color("#e8785a"))
			else:
				var y := size.y+20.0-fposmod(k*97.1+clock*pace*0.8,size.y+60.0)
				var glow := 0.35+0.65*absf(sin(clock*1.7+k*2.1))
				draw_set_transform(Vector2.ZERO)
				draw_circle(Vector2(x,y),5.0,Color(1.0,0.55,0.2,0.13*glow),true,-1.0,true)
				draw_circle(Vector2(x,y),1.7,Color(1.0,0.85,0.55,0.9*glow),true,-1.0,true)
		draw_set_transform(Vector2.ZERO)
		for s in sparks:
			var u: float = s.t/s.life
			var at: Vector2 = s.at+s.v*(1.0-exp(-3.0*s.t))/3.0+Vector2(0,70.0*s.t*s.t)
			draw_circle(at,float(s.r)*(1.0-u)*2.4,Color(1.0,0.45,0.15,0.22*(1.0-u)),true,-1.0,true)
			draw_circle(at,float(s.r)*(1.0-u),Color(1.0,0.90,0.62,1.0-u),true,-1.0,true)

var bond: RefCounted
var hero: TextureRect
var ally: TextureRect
var plaza: TextureRect
var weather: Weather
var flash: TextureRect
var companion := false: set = set_companion
var clock := 0.0
## Camera: look -1..1 across the plaza; the title frames the great gate.
var look := 0.0
var look_goal := 0.0
var closeness := 0.0      # 0 hall, 1 title framing
var hero_x := 0.41
var hero_x_goal := 0.41
var hero_big := 1.44
var hero_big_goal := 1.44
var hero_shown := 1.0
var gaze := Vector2.ZERO
var gaze_goal := Vector2.ZERO
var interactive := true
var tapped := false
var _blink := 2.5
var _closed := 0.0
var _smile := 0.0
var _lids_hold := 0.0
var _hop := 0.0
var _flash_left := 0.0
var _flare := 0.0
var _tone: Array = [Vector3.ONE,Vector3.ZERO,Vector3.ONE,0.0]
var _press := Vector2.INF
var _press_look := 0.0
var _dragging := false

func _ready() -> void:
	name = "VestibuleStage"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plaza = _picture(PLAZA)
	plaza.material = _shader("res://vestibule/plaza.gdshader")
	plaza.material.set_shader_parameter("grain",GRAIN)
	ally = _picture(LANCER)
	hero = _picture(ALISE)
	hero.name = "HallAlisePortrait"
	hero.material = _shader("res://vestibule/alise_living.gdshader")
	hero.material.set_shader_parameter("wind",preload("res://assets/ui/vestibule/alise_viento.png"))
	hero.material.set_shader_parameter("face",preload("res://assets/ui/vestibule/alise_cara.webp"))
	flash = _picture(FLAME)
	flash.hide()
	weather = Weather.new()
	weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(weather)
	weather.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ally.visible = companion
	_tone = HOURS[current_hour()].duplicate()
	_place()

func _picture(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect

func _shader(path: String) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load(path)
	return paint

func set_companion(value: bool) -> void:
	companion = value
	if is_instance_valid(ally):
		ally.visible = value

func current_hour() -> StringName:
	var mode: StringName = HOUR_ORDER[bond.hour_mode] if bond != null else &"auto"
	if mode != &"auto":
		return mode
	var h: int = Time.get_datetime_dict_from_system().hour
	return &"noche" if h < 5 or h >= 19 else &"alba" if h < 8 else &"dia" if h < 16 else &"ocaso"

func _place() -> void:
	if size.y < 8.0:
		return
	var zoom := lerpf(1.10,1.34,closeness)
	var tall := size.y*zoom
	var wide := tall*float(PLAZA.get_width())/PLAZA.get_height()
	var reach := maxf(0.0,(wide-size.x)*0.5)
	# At rest the great gate stands to the right of Alise.
	var focus := lerpf(0.655-0.09*0.5,0.68-0.10,closeness)+look*0.26
	var left := clampf(size.x*0.5-wide*focus,size.x-wide,0.0)
	plaza.size = Vector2(wide,tall)
	plaza.position = Vector2(left,-(tall-size.y)*lerpf(0.72,0.55,closeness))
	var slide := -look*minf(reach,size.x*0.34)
	var h := size.y*hero_big
	var w := h*float(ALISE.get_width())/ALISE.get_height()
	hero.size = Vector2(w,h)
	var hop := sin(clampf(_hop,0.0,1.0)*PI)*size.y*0.014
	hero.position = Vector2(size.x*hero_x-w*0.5+slide,size.y*0.055-hop)
	hero.modulate.a = hero_shown
	var ah := size.y*0.66
	var aw := ah*float(LANCER.get_width())/LANCER.get_height()
	ally.size = Vector2(aw,ah)
	ally.position = Vector2(size.x*hero_x+w*0.17+slide*0.72,size.y*0.89-ah+sin(clock*1.2)*2.0)
	ally.modulate = Color(0.80,0.86,0.90,hero_shown).lerp(Color(0.48,0.56,0.80,hero_shown),float(_tone[3]))

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	clock += delta
	look = lerpf(look,look_goal,1.0-exp(-7.0*delta))
	if not _dragging:
		look_goal = lerpf(look_goal,0.0,1.0-exp(-0.35*delta)) if absf(look_goal) > 0.001 else 0.0
	hero_x = lerpf(hero_x,hero_x_goal,1.0-exp(-6.0*delta))
	hero_big = lerpf(hero_big,hero_big_goal,1.0-exp(-6.0*delta))
	gaze = gaze.lerp(gaze_goal,1.0-exp(-4.0*delta))
	_hop = maxf(0.0,_hop-delta*3.2)
	_flare = maxf(0.0,_flare-delta*0.7)
	_flash_left = maxf(0.0,_flash_left-delta)
	# Blink: quick down, slower up, now and then twice.
	_blink -= delta
	if _blink <= 0.0:
		_blink = 0.28 if randf() < 0.16 else randf_range(2.2,5.6)
		_closed = 0.17
	_closed = maxf(0.0,_closed-delta)
	_lids_hold = maxf(0.0,_lids_hold-delta)
	var lids := 1.0 if _lids_hold > 0.0 else smoothstep(0.0,0.06,_closed)*(1.0-smoothstep(0.13,0.17,_closed))
	_smile = maxf(0.0,_smile-delta)
	var target: Array = HOURS[current_hour()]
	var ease := 1.0-exp(-2.2*delta)
	for i in 3:
		_tone[i] = (_tone[i] as Vector3).lerp(target[i],ease)
	_tone[3] = lerpf(_tone[3],target[3],ease)
	var p: ShaderMaterial = plaza.material
	p.set_shader_parameter("clock",clock)
	p.set_shader_parameter("grade",_tone[0])
	p.set_shader_parameter("lift",_tone[1])
	p.set_shader_parameter("night",_tone[3])
	p.set_shader_parameter("flare",_flare)
	var a: ShaderMaterial = hero.material
	a.set_shader_parameter("clock",clock)
	a.set_shader_parameter("lids",lids)
	a.set_shader_parameter("smile",smoothstep(0.0,0.25,_smile))
	a.set_shader_parameter("gaze",gaze)
	a.set_shader_parameter("gust",1.0+0.5*sin(clock*0.23)+minf(1.4,absf(look_goal-look)*5.0))
	# She keeps more of her own colour than the plaza does.
	a.set_shader_parameter("grade",Vector3.ONE.lerp(_tone[0],0.42))
	a.set_shader_parameter("rim",_tone[2])
	a.set_shader_parameter("flash",smoothstep(0.0,0.2,_flash_left))
	flash.visible = _flash_left > 0.0
	if flash.visible:
		var k := 1.0-_flash_left/0.24
		var big := size.y*(0.10+0.13*sqrt(k))
		flash.size = Vector2(big,big)
		flash.position = muzzle_point()-flash.size*0.5
		flash.modulate.a = 1.0-k*k
	for i in range(weather.sparks.size()-1,-1,-1):
		weather.sparks[i].t += delta
		if weather.sparks[i].t >= weather.sparks[i].life:
			weather.sparks.remove_at(i)
	weather.clock = clock
	weather.night = _tone[3]
	weather.queue_redraw()
	_place()

func muzzle_point() -> Vector2:
	return hero.position+hero.size*(Vector2(0.024,0.566) if _shot_left else Vector2(0.972,0.592))

var _shot_left := false

func burst_of_sparks(at: Vector2, count: int, warm := 260.0) -> void:
	for i in count:
		weather.sparks.append({"at":at,"v":Vector2.from_angle(randf()*TAU)*randf_range(0.2,1.0)*warm,"t":0.0,"life":randf_range(0.35,0.9),"r":randf_range(1.2,3.2)})

func flare_up() -> void:
	_flare = 1.0

func react(zone: StringName, at := Vector2.INF) -> void:
	match zone:
		&"cabeza":
			_lids_hold = 1.5
			_smile = 2.6
		&"pistola":
			_flash_left = 0.24
			burst_of_sparks(muzzle_point(),16)
		&"antorcha":
			_flare = 1.0
			if at.is_finite():
				burst_of_sparks(at,18,190.0)
		_:
			_smile = 1.8 if randf() < 0.5 else 0.0
	if zone != &"antorcha" and zone != &"lancero":
		_hop = 1.0
	touched.emit(zone)

func zone_at(at: Vector2) -> StringName:
	if hero_shown > 0.5:
		var u := (at-hero.position)/hero.size
		if u.x > 0.37 and u.x < 0.66 and u.y > 0.0 and u.y < 0.165:
			return &"cabeza"
		if u.y > 0.40 and u.y < 0.62 and (absf(u.x-0.13) < 0.15 or absf(u.x-0.87) < 0.15):
			_shot_left = u.x < 0.5
			return &"pistola"
		if u.x > 0.24 and u.x < 0.78 and u.y > 0.14 and u.y < 1.0:
			return &"alise"
	if companion and ally.get_rect().grow(-20.0).has_point(at):
		return &"lancero"
	var v := (at-plaza.position)/plaza.size
	for torch in [0.2368,0.3872,0.5767,0.7813]:
		if absf(v.x-torch) < 0.016 and absf(v.y-0.72) < 0.09:
			return &"antorcha"
	if absf(v.x-0.68) < 0.052 and v.y > 0.34 and v.y < 0.80:
		return &"puerta"
	return &""

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseMotion:
		gaze_goal = ((event.position-(hero.position+hero.size*Vector2(0.5,0.1)))/size).clampf(-0.6,0.6)*1.6
		if _press.is_finite():
			var moved: float = event.position.x-_press.x
			if absf(moved) > 14.0:
				_dragging = true
			if _dragging:
				look_goal = clampf(_press_look-moved/size.x*1.5,-1.0,1.0)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
			_press_look = look_goal
			_dragging = false
		else:
			var tap := _press.is_finite() and not _dragging
			_press = Vector2.INF
			_dragging = false
			if tap:
				tapped = true
				burst_of_sparks(event.position,6,120.0)
				var zone := zone_at(event.position)
				if zone == &"puerta":
					gate_pressed.emit()
				elif zone != &"":
					react(zone,event.position)
