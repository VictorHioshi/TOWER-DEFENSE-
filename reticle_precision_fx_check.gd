extends SceneTree

class SkillFixture extends Node:
	signal reticle_round(a: Vector2, b: Vector2, direction: float, index: int, hit: bool)
	signal ability_fx(id: StringName, origin: Vector2, target: Vector2, direction: float)

const PrecisionFX := preload("res://reticle_precision_fx.gd")
var failed := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL: ", detail)
		failed = true

func verify() -> void:
	var manager = root.get_node("VFXManager")
	manager.distortion_enabled = false
	var fixture := SkillFixture.new()
	fixture.name = "Fixture"
	root.add_child(fixture)
	var beam := PrecisionFX.new()
	beam.skills_path = ^"../Fixture"
	beam.position = Vector2(12, 4)
	root.add_child(beam)
	check(beam._beams.size() == 4 and beam.get_child_count() == 8 and not beam.is_processing(),
		"four layered beams prewarm hidden and idle")
	var at := Vector2(220, 46)
	fixture.ability_fx.emit(&"danza", Vector2.ZERO, at, 1.0)
	check(not beam.is_processing() and manager._wave_age < 0.0, "other abilities do not spawn Retícula VFX")
	var from := Vector2(24, 44)
	for i in range(4):
		fixture.reticle_round.emit(from, at, 1.0, i, i < 3)
	check(manager._wave_age < 0.0, "confirmed normal rounds and a missed finisher do not spawn shockwaves")
	var regular: Line2D = beam._beams[0].core
	var final: Line2D = beam._beams[3].core
	check(regular.visible and regular.get_point_position(0) == from - beam.position
		and regular.get_point_position(1) == at - beam.position, "beam reaches confirmed component coordinates")
	check(regular.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD and final.width > regular.width,
		"pooled beams are additive and final round is wider")
	fixture.reticle_round.emit(from, at, 1.0, 3, true)
	check(manager._screen_wave.position == at and manager._wave_age == 0.0,
		"only the confirmed final round spawns the pooled shockwave")
	check(manager._wave_copy.copy_mode == BackBufferCopy.COPY_MODE_DISABLED and not manager.is_hitstopped(),
		"lightweight shockwave needs no framebuffer copy or duplicated hitstop")
	for i in range(22):
		fixture.reticle_round.emit(at, from, -1.0, i % 4, false)
	check(beam.get_child_count() == 8, "bursts always reuse the eight beam layers")
	beam._process(0.3)
	check(not beam.is_processing() and not regular.visible and not final.visible, "finished trails fade, hide, and return idle")
	manager.reset_effects()
	if not failed:
		print("PASS: pooled additive Retícula trails, wider finisher, confirmed final shockwave only, no cross-skill hooks")
	quit(1 if failed else 0)
