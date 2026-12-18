extends RefCounted
# Distance-driven gait. During stance, local foot motion cancels body travel.
const STRIDE_LENGTH := 80.0
const STANCE := 0.6
const HALF_STEP := STRIDE_LENGTH * STANCE * 0.5
var stride_px: float = STRIDE_LENGTH
var phase := 0.0
var stance_ratio := STANCE
var foot_lift := 15.0

func configure_for_speed(speed_ratio: float, base_stride: float) -> void:
	var pace := smoothstep(0.28, 0.94, clampf(speed_ratio, 0.0, 1.0))
	stride_px = lerpf(base_stride, base_stride * 2.15, pace)
	stance_ratio = lerpf(STANCE, STANCE / 2.15, pace)
	foot_lift = lerpf(6.0, 11.0, pace)
func advance(distance: float) -> void:
	phase = fposmod(phase + absf(distance) / maxf(stride_px, 1.0), 1.0)
func reset() -> void:
	phase = 0.0
func foot(offset: float, lift: float = -1.0) -> Vector2:
	var stride := maxf(stride_px, 1.0)
	var half_step := stride * stance_ratio * 0.5
	var t := fposmod(phase + offset, 1.0)
	if t < stance_ratio:
		return Vector2(half_step - stride * t, 36.0)
	var u := (t - stance_ratio) / (1.0 - stance_ratio)
	return Vector2(lerpf(-half_step, half_step, smoothstep(0.0,1.0,u)),36.0 - pow(sin(PI*u), 2.0)*(foot_lift if lift < 0.0 else lift))
