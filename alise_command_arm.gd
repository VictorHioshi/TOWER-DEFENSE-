extends RefCounted
## Two-length solve in the authored 176x168 sprite coordinates. The
## resulting skin is sampled by the existing body lattice, not painted over it.
const HOVER_RATE := 2.3
static func breathing(clock: float) -> float:
	return sin(clock*HOVER_RATE-0.63)

const SHOULDER := Vector2(94.0,60.0)
const ELBOW := Vector2(109.8,62.65)
const WRIST := Vector2(124.6,59.9)
const A := ELBOW-SHOULDER
const B := WRIST-ELBOW

static func solve(clock: float, shot_age: float) -> PackedVector2Array:
	# A shoulder-led weight transfer as the cannon charges. Hand position
	# and palm angle are independent goals, not a child of the elbow rotation.
	var breath := 0.5+0.5*breathing(clock)
	var cue := smoothstep(0.012,0.072,shot_age)*(1.0-smoothstep(0.095,0.255,shot_age))
	var shoulder := SHOULDER+Vector2(0.46*breath+1.06*cue,-0.31*breath+0.55*cue)
	var wrist := WRIST+Vector2(-0.17*breath-0.11*cue,0.21*breath)
	var axis := shoulder.direction_to(wrist)
	var upper := A.length()
	var lower := B.length()
	var distance := clampf(shoulder.distance_to(wrist), absf(upper-lower)+0.01,upper+lower-0.01)
	var along := (upper*upper-lower*lower+distance*distance)/(2.0*distance)
	var down := sqrt(maxf(0.0,upper*upper-along*along))
	var elbow := shoulder+axis*along- axis.orthogonal()*down
	return PackedVector2Array([shoulder,elbow,wrist,
		Vector2(A.angle_to(elbow-shoulder), B.angle_to(wrist-elbow))])

static func bind(point: Vector2, joints: PackedVector2Array) -> Vector2:
	# Do not pull the face, chest or the far cape into the pointing pose.
	var mask := smoothstep(91.0,98.0,point.x)*smoothstep(50.0,56.0,point.y)
	mask *= 1.0-smoothstep(72.0,78.0,point.y)
	if mask <= 0.0:
		return Vector2.ZERO
	var arm_a := joints[0]+(point-SHOULDER).rotated(joints[3].x)
	var arm_b := joints[1]+(point-ELBOW).rotated(joints[3].y)
	var glove := joints[2]+point-WRIST
	var sleeve := arm_a.lerp(arm_b,smoothstep(104.5,114.4,point.x))
	sleeve = sleeve.lerp(glove,smoothstep(119.25,125.5,point.x))
	return (sleeve-point)*mask
