extends Node2D
## Autoload: VFXManager. Positions are global 2D positions.
const FLASH = preload("res://vfx/enemy_flash.gdshader")
const DISTORTION = preload("res://vfx/shockwave.gdshader")
const RING = preload("res://vfx/shockwave_lite.gdshader")
const NUMBER_COUNT := 16
const FLASH_COUNT := 6
const POOL_PER_EMITTER := 3
const MAX_EMITTERS := 3
const MAX_LIVE_PARTICLES := 168
const WAVE_RECT := Rect2(-96, -96, 192, 192)
const WAVE_LIFE := 0.38
const FLASH_LIFE := 0.11
const STOP_MAX := 0.12
const NUMBER_LIFE := 0.62

## Game-specific: existing CombatFX calls is_hitstopped() from physics code.
## In another project, set true once; put UI roots in PROCESS_MODE_ALWAYS.
var pause_whole_tree := false
var shake_scale := 1.0
var distortion_enabled := true
# Only presentation changes; physics, hit detection, timings and damage stay identical.
var mobile_render_level := 0
var _profile_wait := 0.0
var _web_window: JavaScriptObject

var _stop_left := 0.0
var _owns_pause := false
var _camera: Camera2D
var _camera_base := Vector2.ZERO
var _camera_last := Vector2.ZERO
var _camera_written := false
var _shake_time := 0.0
var _shake_total := 0.0
var _shake_power := 0.0
var _noise := FastNoiseLite.new()
var _noise_phase := 0.0
var _scene_id := 0
var _world: Node2D
var _screen_wave: Node2D
var _wave_rect: ColorRect
var _wave_copy: BackBufferCopy
var _distortion: ShaderMaterial
var _lite: ShaderMaterial
var _wave_age := -1.0
var _presets: Dictionary = {}
var _numbers: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []

func _ready() -> void:
	# The WebGL build defaults to the additive ring: no back-buffer copy
	# on mobile browsers. Native keeps the localized distortion preset.
	distortion_enabled = distortion_enabled and not OS.has_feature("web")
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -30
	_noise.seed = 73
	_noise.frequency = 0.11
	_world = Node2D.new()
	_world.name = "WorldVFXPool"
	_world.z_index = 8
	add_child(_world)
	_make_wave()
	_make_particles()
	if OS.has_feature("web"):
		_web_window = JavaScriptBridge.get_interface("window")
		_poll_render_profile(1.0)
	elif OS.has_feature("mobile"):
		set_visual_profile("auto")
	for i in range(NUMBER_COUNT):
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.z_index = 2
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_color_override("font_outline_color", Color("#270f1e"))
		_world.add_child(label)
		label.hide()
		_numbers.append({"label":label,"age":-1.0,"at":Vector2.ZERO,"big":false,"drift":0.0,"rise":37.0})
	for i in range(FLASH_COUNT):
		var material := ShaderMaterial.new()
		material.shader = FLASH
		_flashes.append({"node":null,"mat":material,"old":null,"left":0.0,"strength":1.0})

func set_visual_profile(profile: String) -> void:
	mobile_render_level = 3 if profile == "lite" else 2 if profile == "fast" else 1 if profile == "auto" else 0

func enemy_mesh_cells() -> int:
	return 12 if mobile_render_level >= 2 else 18 if mobile_render_level == 1 else 24

func decorative_scale() -> float:
	return 0.28 if mobile_render_level == 3 else 0.42 if mobile_render_level == 2 else 0.67 if mobile_render_level == 1 else 1.0

func _poll_render_profile(delta: float) -> void:
	if not is_instance_valid(_web_window):
		return
	_profile_wait -= delta
	if _profile_wait > 0.0:
		return
	_profile_wait = 0.35
	var value: Variant = _web_window.dreariaMobileProfile
	if value is String and value in ["auto","fast","lite","hd"]:
		set_visual_profile(value)
	_web_window.dreariaGameFps = Engine.get_frames_per_second()


func hitstop(duracion: float) -> void:
	if not is_finite(duracion) or duracion <= 0.0:
		return
	if pause_whole_tree and not get_tree().paused:
		_owns_pause = true
		get_tree().paused = true
	_stop_left = maxf(_stop_left, minf(duracion, STOP_MAX))

func is_hitstopped() -> bool:
	return _stop_left > 0.0

func _physics_process(delta: float) -> void:
	if _stop_left <= 0.0:
		return
	_stop_left = maxf(0.0, _stop_left - delta)
	if _stop_left <= 0.0:
		_resume_owned_pause()

func _resume_owned_pause() -> void:
	if _owns_pause:
		_owns_pause = false
		if is_inside_tree():
			get_tree().paused = false

func bind_camera(camera: Camera2D) -> void:
	if is_instance_valid(_camera) and _camera == camera:
		return
	_restore_camera()
	_camera = camera
	_camera_base = camera.offset if is_instance_valid(camera) else Vector2.ZERO
	_shake_time = 0.0
	_shake_total = 0.0
	_shake_power = 0.0

func shake(intensidad: float, duracion: float) -> void:
	if not is_finite(intensidad) or not is_finite(duracion) or intensidad <= 0.0 or duracion <= 0.0:
		return
	if not is_instance_valid(_camera):
		bind_camera(get_viewport().get_camera_2d())
	if not is_instance_valid(_camera):
		return
	var residual := _shake_power * pow(_shake_time / _shake_total, 2.0) if _shake_total > 0.0 else 0.0
	_shake_power = maxf(residual, minf(intensidad, 24.0))
	_shake_time = maxf(_shake_time, minf(duracion, 0.65))
	_shake_total = _shake_time

func _restore_camera() -> void:
	if is_instance_valid(_camera) and _camera_written and _camera.offset.is_equal_approx(_camera_last):
		_camera.offset = _camera_base
	_camera_written = false

func _tick_camera(delta: float) -> void:
	if _shake_time <= 0.0:
		return
	_shake_time = maxf(0.0, _shake_time - delta)
	if not is_instance_valid(_camera):
		_camera_written = false
		_shake_time = 0.0
		return
	if _shake_time <= 0.0:
		_restore_camera()
		return
	if not _camera_written or not _camera.offset.is_equal_approx(_camera_last):
		_camera_base = _camera.offset
	_noise_phase = fposmod(_noise_phase + 140.0 * delta, 10000.0)
	var trauma := pow(_shake_time / _shake_total, 2.0)
	var wobble := Vector2(_noise.get_noise_1d(_noise_phase), 0.68 * _noise.get_noise_1d(_noise_phase + 127.0))
	_camera_last = _camera_base + wobble * trauma * _shake_power * clampf(shake_scale, 0.0, 1.0)
	_camera.offset = _camera_last
	_camera_written = true

func flash_enemy(nodo: CanvasItem, strength: float = 1.0) -> bool:
	if not is_instance_valid(nodo) or not nodo.is_inside_tree() or nodo.use_parent_material:
		return false
	var free_slot: Dictionary = {}
	for slot in _flashes:
		if is_instance_valid(slot.node) and slot.node == nodo:
			if nodo.material != slot.mat:
				return false
			slot.left = FLASH_LIFE
			slot.strength = clampf(strength,0.0,1.0)
			slot.mat.set_shader_parameter("flash_amount", slot.strength)
			return true
		if not is_instance_valid(slot.node) and free_slot.is_empty():
			free_slot = slot
	# No se pisa un material personalizado (puede contener tintes o shaders propios).
	if free_slot.is_empty() or nodo.material != null:
		return false
	free_slot.node = nodo
	free_slot.old = nodo.material
	free_slot.left = FLASH_LIFE
	free_slot.strength = clampf(strength,0.0,1.0)
	nodo.material = free_slot.mat
	free_slot.mat.set_shader_parameter("flash_amount", free_slot.strength)
	return true

func _end_flash(slot: Dictionary) -> void:
	var obj = slot.node
	if is_instance_valid(obj) and obj.material == slot.mat:
		obj.material = slot.old
	slot.node = null
	slot.old = null
	slot.left = 0.0

func reticle_damage_number(at: Vector2, amount: int, index: int, direction: float, final: bool, critical: bool = false) -> bool:
	# Three fixed lanes stop adjacent 7s turning into an apparent “77”. Small
	# outward-only separation across the rise; the gold finisher owns the top.
	if final:
		return _spawn_number(at+Vector2(0,-192),amount,true,0.0,42.0,critical)
	var lane := float(clampi(index,0,2)-1)
	if direction < 0.0:
		lane = -lane
	var y := -84.0 if is_zero_approx(lane) else -72.0
	return _spawn_number(at+Vector2(lane*39.0,y),amount,false,lane*0.45,24.0,critical)

func damage_number(pos: Vector2, valor: int, grande: bool = false, critical: bool = false, fire: bool = false) -> bool:
	return _spawn_number(pos,valor,grande,INF,48.0 if grande else 37.0,critical,fire)

func cannon_fire_number(enemy: Node, at: Vector2, amount: int, direction: float, critical: bool = false) -> bool:
	if not is_instance_valid(enemy) or amount <= 0:
		return false
	var key := enemy.get_instance_id()
	# Combine nearby support hits per enemy, without inflating a number
	# indefinitely or sharing its value with the regular shot/AOE tick.
	for slot in _numbers:
		if slot.age >= 0.0 and slot.age < 0.23 and slot.get("fire_target", 0) == key:
			slot.amount += amount
			slot.critical = slot.critical or critical
			var label: Label = slot.label
			label.text = str(slot.amount) + ("!" if slot.critical else "")
			label.reset_size()
			label.pivot_offset = label.size * 0.5
			return true
	return _spawn_number(at + Vector2(direction * 27.0, -60.0), amount, false, direction, 25.0, critical, true, key)

func _spawn_number(pos: Vector2, valor: int, grande: bool, drift: float, rise: float, critical: bool = false, fire: bool = false, fire_target: int = 0) -> bool:
	if not pos.is_finite() or valor <= 0:
		return false
	for i in range(_numbers.size()):
		var s := _numbers[i]
		if s.age >= 0.0:
			continue
		var label: Label = s.label
		label.text = str(valor) + ("!" if critical else "")
		label.add_theme_font_size_override("font_size", 32 if grande else 23)
		var tint := Color("#ff9c58") if fire else (Color("#ff987a") if critical else (Color("#ffca79") if grande else Color("#fff1df")))
		label.add_theme_color_override("font_color", tint)
		s.fire_target = fire_target
		s.amount = valor
		s.critical = critical
		label.reset_size()
		s.age = 0.0
		s.at = pos
		s.big = grande
		s.drift = (-1.0 if i % 2 == 0 else 1.0) if is_inf(drift) else drift
		s.rise = rise
		label.scale = Vector2.ONE * 0.55
		label.pivot_offset = label.size * 0.5
		label.position = pos - label.size * 0.5
		label.modulate = Color.WHITE
		label.show()
		return true
	return false

func _tick_numbers(delta: float) -> void:
	for s in _numbers:
		if s.age < 0.0:
			continue
		s.age += delta
		var label: Label = s.label
		if s.age >= NUMBER_LIFE:
			label.hide()
			s.age = -1.0
			continue
		var u: float = s.age / NUMBER_LIFE
		var pop: float
		if u < 0.18:
			pop = lerpf(0.55, 1.22, smoothstep(0.0, 0.18, u))
		elif u < 0.34:
			pop = lerpf(1.22, 0.93, smoothstep(0.18, 0.34, u))
		else:
			pop = lerpf(0.93, 1.0, smoothstep(0.34, 0.47, u))
		label.scale = Vector2.ONE * pop
		var up := lerpf(0.0, float(s.rise), 1.0 - pow(1.0 - u, 2.0))
		var bounce := 5.0 * sin(clampf((u - 0.16) / 0.37, 0.0, 1.0) * PI)
		label.position = s.at - label.size * 0.5 + Vector2(s.drift * 20.0 * u, -up + bounce)
		label.modulate.a = 1.0 - smoothstep(0.50, 1.0, u)

func _make_particles() -> void:
	var texture := GradientTexture2D.new()
	var glow := Gradient.new()
	glow.offsets = PackedFloat32Array([0.0, 0.22, 0.64, 1.0])
	glow.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.92), Color(1,1,1,0.25), Color(1,1,1,0)])
	texture.gradient = glow
	texture.width = 16
	texture.height = 16
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for id in [&"fire", &"energy"]:
		var hot: bool = id == &"fire"
		var process := ParticleProcessMaterial.new()
		process.particle_flag_disable_z = true
		process.direction = Vector3(1, -0.24, 0)
		process.spread = 66.0 if hot else 92.0
		process.gravity = Vector3(0, -42 if hot else 88, 0)
		process.initial_velocity_min = 45.0
		process.initial_velocity_max = 161.0 if hot else 191.0
		process.scale_min = 0.16
		process.scale_max = 0.48
		var ramp := GradientTexture1D.new()
		ramp.gradient = Gradient.new()
		ramp.gradient.offsets = PackedFloat32Array([0.0, 0.27, 0.68, 1.0])
		ramp.gradient.colors = PackedColorArray([Color("#fff5cc"), Color("#ff944a"), Color("#e92736"),Color(0.71,0.14,0.13,0)]) if hot else PackedColorArray([Color("#e5ffff"),Color("#70d7ff"),Color("#7a42ed"),Color(0.5,0.1,1,0)])
		process.color_ramp = ramp
		var pool: Array[Dictionary] = []
		for i in range(POOL_PER_EMITTER):
			var p := GPUParticles2D.new()
			p.emitting = false
			p.one_shot = true
			p.local_coords = true
			p.amount = 48 if hot else 64
			p.lifetime = 0.35 if hot else 0.29
			p.explosiveness = 0.98
			p.randomness = 0.20
			p.visibility_rect = Rect2(-144, -144, 288, 288)
			p.texture = texture
			p.material = add
			p.process_material = process
			p.hide()
			_world.add_child(p)
			pool.append({"node":p,"left":0.0})
		_presets[id] = pool

func play_vfx(nombre: StringName, pos: Vector2, flip: bool = false) -> bool:
	if not pos.is_finite():
		return false
	if nombre == &"shockwave":
		if _wave_age >= 0.0:
			return false # Una única lectura de pantalla por fotograma.
		_screen_wave.position = pos
		_screen_wave.reset_physics_interpolation()
		_wave_age = 0.0
		_wave_rect.material = _distortion if distortion_enabled else _lite
		_wave_copy.copy_mode = BackBufferCopy.COPY_MODE_RECT if distortion_enabled else BackBufferCopy.COPY_MODE_DISABLED
		_wave_rect.material.set_shader_parameter("progress", 0.0)
		_screen_wave.show()
		return true
	if not _presets.has(nombre):
		return false
	var emitters := 0
	var amount := 0
	for pool in _presets.values():
		for active in pool:
			if active.left > 0.0:
				emitters += 1
				amount += active.node.amount
	var max_emitters := 2 if mobile_render_level >= 2 else MAX_EMITTERS
	if emitters >= max_emitters:
		return false
	for s in _presets[nombre]:
		if s.left > 0.0:
			continue
		var p: GPUParticles2D = s.node
		var desired_amount := maxi(8,roundi(float(48 if nombre == &"fire" else 64)*decorative_scale()))
		var budget := roundi(float(MAX_LIVE_PARTICLES)*decorative_scale())
		if amount + desired_amount > budget:
			return false
		if p.amount != desired_amount:
			p.amount = desired_amount
		s.left = p.lifetime * 1.12
		p.position = pos
		p.scale = Vector2(-1.0 if flip else 1.0, 1.0)
		p.reset_physics_interpolation()
		p.show()
		p.restart()
		return true
	return false

func _make_wave() -> void:
	_screen_wave = Node2D.new()
	_screen_wave.z_index = -1
	_world.add_child(_screen_wave)
	_wave_copy = BackBufferCopy.new()
	_wave_copy.rect = WAVE_RECT.grow(28.0)
	_wave_copy.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
	_screen_wave.add_child(_wave_copy)
	_wave_rect = ColorRect.new()
	_wave_rect.position = WAVE_RECT.position
	_wave_rect.size = WAVE_RECT.size
	_wave_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_wave.add_child(_wave_rect)
	_distortion = ShaderMaterial.new()
	_distortion.shader = DISTORTION
	_distortion.set_shader_parameter("strength", 4.0)
	_lite = ShaderMaterial.new()
	_lite.shader = RING
	_screen_wave.hide()

func _process(delta: float) -> void:
	_poll_render_profile(delta)
	# Godot 4.4 no tiene la señal scene_changed de las versiones nuevas.
	var scene := get_tree().current_scene
	var id := scene.get_instance_id() if is_instance_valid(scene) else 0
	if _scene_id != id:
		if _scene_id != 0:
			reset_effects()
		_scene_id = id
	_tick_camera(delta)
	_tick_numbers(delta)
	for slot in _flashes:
		if slot.left <= 0.0:
			continue
		slot.left = maxf(0.0, slot.left - delta)
		if slot.left <= 0.0 or not is_instance_valid(slot.node):
			_end_flash(slot)
		else:
			slot.mat.set_shader_parameter("flash_amount", slot.strength * pow(slot.left / FLASH_LIFE, 1.6))
	for pool in _presets.values():
		for slot in pool:
			if slot.left > 0.0:
				slot.left = maxf(0.0, slot.left-delta)
				if slot.left <= 0.0:
					slot.node.emitting = false
					slot.node.hide()
	if _wave_age >= 0.0:
		_wave_age += delta
		if _wave_age >= WAVE_LIFE:
			_wave_age = -1.0
			_wave_copy.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
			_screen_wave.hide()
		else:
			_wave_rect.material.set_shader_parameter("progress", _wave_age / WAVE_LIFE)

func reset_effects() -> void:
	_restore_camera()
	_camera = null
	_shake_time = 0.0
	_shake_total = 0.0
	_stop_left = 0.0
	_resume_owned_pause()
	for slot in _flashes:
		_end_flash(slot)
	for slot in _numbers:
		slot.label.hide()
		slot.age = -1.0
	for pool in _presets.values():
		for slot in pool:
			slot.left = 0.0
			slot.node.emitting = false
			slot.node.hide()
	_wave_age = -1.0
	_wave_copy.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
	_screen_wave.hide()

func _exit_tree() -> void:
	for slot in _flashes:
		_end_flash(slot)
	_restore_camera()
	_resume_owned_pause()
