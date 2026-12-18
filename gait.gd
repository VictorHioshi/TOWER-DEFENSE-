extends RefCounted
# Distance-driven gait. During stance, local foot motion cancels body travel.
const STRIDE_LENGTH := 80.0
const STANCE := 0.6
const HALF_STEP := STRIDE_LENGTH * STANCE * 0.5
var stride_px: float = STRIDE_LENGTH
var phase := 0.0
func advance(distance: float) -> void:
	phase = fposmod(phase + absf(distance) / maxf(stride_px, 1.0), 1.0)
func reset() -> void:
	phase = 0.0
func foot(offset: float, lift: float = 15.0) -> Vector2:
	var stride := maxf(stride_px, 1.0)
	var half_step := stride * STANCE * 0.5
	var t := fposmod(phase + offset, 1.0)
	if t < STANCE:
		return Vector2(half_step - stride * t, 36.0)
	var u := (t - STANCE) / (1.0 - STANCE)
	return Vector2(lerpf(-half_step, half_step, smoothstep(0.0,1.0,u)),36.0 - sin(PI*u)*lift)
