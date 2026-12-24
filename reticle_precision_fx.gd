extends Node2D
## Cosmetic view of Retícula rounds only; the ability owns collisions and damage.
const BEAM_COUNT := 4
const FINISHER_INDEX := 3
const LIFE := 0.135
const FINISHER_LIFE := 0.22
const GLOW_TONE := Color(1.0, 0.10, 0.21, 0.48)
const CORE_TONE := Color(1.0, 0.65, 0.55, 0.98)
const FINAL_GLOW := Color(1.0, 0.16, 0.22, 0.65)
const FINAL_CORE := Color(1.0, 0.88, 0.69, 1.0)
const NORMAL_HALO_WIDTH := 4.25
const FINISHER_HALO_WIDTH := 10.0
const NORMAL_CORE_WIDTH := 1.25
const FINISHER_CORE_WIDTH := 3.35

@export var skills_path: NodePath = ^"../Alise/CrimsonSkills"
var _beams: Array[Dictionary] = []
var _additive: CanvasItemMaterial
var _next_beam := 0

func _ready() -> void:
	z_index = 7
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for i in BEAM_COUNT:
		_beams.append({"glow": _new_line(), "core": _new_line(), "left": 0.0, "duration": LIFE})
	# Keep the component standalone so no other ability can trigger it.
	var skills := get_node_or_null(skills_path)
	if is_instance_valid(skills) and skills.has_signal(&"reticle_round"):
		skills.connect(&"reticle_round", _on_reticle_round)
	set_process(false)

func _new_line() -> Line2D:
	var line := Line2D.new()
	line.material = _additive
	line.antialiased = true
	line.round_precision = 5
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.add_point(Vector2.ZERO)
	line.add_point(Vector2.ZERO)
	line.hide()
	add_child(line)
	return line

func _on_reticle_round(a: Vector2, b: Vector2, direction: float, index: int, hit: bool) -> void:
	if not a.is_finite() or not b.is_finite() or index < 0 or index > FINISHER_INDEX or _beams.is_empty():
		return
	var finisher := index == FINISHER_INDEX
	var local_a := to_local(a)
	var local_b := to_local(b)
	if local_a.distance_squared_to(local_b) < 4.0:
		local_b = local_a + Vector2(-6.0 if direction < 0.0 else 6.0, 0.0)
	var slot := _beams[_next_beam]
	_next_beam = (_next_beam + 1) % BEAM_COUNT
	slot.duration = FINISHER_LIFE if finisher else LIFE
	slot.left = slot.duration
	slot.final = finisher
	var glow: Line2D = slot.glow
	var core: Line2D = slot.core
	_reset_line(glow, local_a, local_b, FINISHER_HALO_WIDTH if finisher else NORMAL_HALO_WIDTH, FINAL_GLOW if finisher else GLOW_TONE)
	_reset_line(core, local_a, local_b, FINISHER_CORE_WIDTH if finisher else NORMAL_CORE_WIDTH, FINAL_CORE if finisher else CORE_TONE)
	set_process(true)

	if finisher and hit:
		var manager := get_node_or_null("/root/VFXManager")
		if is_instance_valid(manager):
			if not get_tree().has_group(&"alise_power_fx"): # The painted blast owns the hit.
				manager.play_vfx(&"shockwave", b)

func _reset_line(line: Line2D, a: Vector2, b: Vector2, beam_width: float, tone: Color) -> void:
	line.set_point_position(0, a)
	line.set_point_position(1, b)
	line.width = beam_width
	line.default_color = tone
	line.self_modulate.a = 1.0
	line.show()

func _process(delta: float) -> void:
	var live := false
	for slot in _beams:
		if slot.left <= 0.0:
			continue
		slot.left = maxf(0.0, slot.left - delta)
		var glow: Line2D = slot.glow
		var core: Line2D = slot.core
		if slot.left <= 0.0:
			glow.hide()
			core.hide()
			continue
		live = true
		var u: float = slot.left / slot.duration
		glow.self_modulate.a = u * u
		core.self_modulate.a = u
		if slot.final:
			# Compact impact burst: snap bright once, then narrow into the trail
			# instead of holding a thick beam throughout the .22 s linger.
			var pulse := smoothstep(0.61,0.96,u)
			glow.width = lerpf(4.2,FINISHER_HALO_WIDTH,pulse)
			core.width = lerpf(1.1,FINISHER_CORE_WIDTH,pulse)
	if not live:
		set_process(false)
