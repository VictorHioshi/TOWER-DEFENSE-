extends RefCounted
# Distance-driven gait. During stance, local foot motion cancels body travel.
const STRIDE_LENGTH := 80.0
const STANCE := 0.6
const HALF_STEP := STRIDE_LENGTH * STANCE * 0.5
var phase := 0.0
func advance(distance: float) -> void:
	phase = fposmod(phase + absf(distance) / STRIDE_LENGTH, 1.0)
func foot(offset: float, lift: float = 15.0) -> Vector2:
	var t := fposmod(phase + offset, 1.0)
	if t < STANCE:
		return Vector2(HALF_STEP - STRIDE_LENGTH * t, 36.0)
	var u := (t - STANCE) / (1.0 - STANCE)
	return Vector2(lerpf(-HALF_STEP, HALF_STEP, smoothstep(0.0,1.0,u)),36.0 - sin(PI*u)*lift)
