extends Node
## Small original fantasy effects. Prebaked once, no files or voices to load.
var _channels: Array[AudioStreamPlayer] = []

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for kind in 10:
		var channel := AudioStreamPlayer.new()
		channel.max_polyphony = 2 if kind < 3 else 1
		channel.volume_db = -15.0 if kind < 3 else -12.0
		channel.stream = _make(kind)
		add_child(channel)
		_channels.append(channel)

func cue(kind: int) -> void:
	if kind >= 0 and kind < _channels.size():
		_channels[kind].play()

static func _make(kind: int) -> AudioStreamWAV:
	const RATE := 22050
	var dur: float = [0.097, 0.061, 0.150, 0.27, 0.26, 0.17, 0.24, 0.39, 0.31, 0.15][kind]
	var hz: float = [290.0, 640.0, 119.0, 225.0, 430.0, 940.0, 94.0, 161.0, 256.0, 175.0][kind]
	var smp := PackedByteArray()
	var count := roundi(dur * RATE)
	smp.resize(count*2)
	var seed_value := 2617 + kind*197
	var last := 0.0
	for i in count:
		var t := float(i)/RATE
		var phase := t/dur
		seed_value = (seed_value * 48271) % 2147483647
		var noise := float(seed_value)/1073741823.5-1.0
		last = lerpf(last,noise,0.38)
		var body := sin(TAU * hz * t * (1.0-0.48*phase))
		var shine := sin(TAU * (hz*3.17) * t) * exp(-phase*10.0)
		var tail := 0.0
		if kind in [3, 5, 7, 8]:
			var pulse := (0.5 + 0.5*sin(phase*TAU*(2.4 if kind == 7 else 1.2)))
			tail = sin(TAU*hz*(2.34 if kind == 5 else 1.52)*t) * smoothstep(0.13,0.27,phase) * pulse
		if kind == 4:
			body = sin(TAU * hz * t * (0.9+phase*0.46))
		if kind in [6, 8]:
			last *= 1.55
		if kind == 9:
			body = sin(TAU * (hz * t + 260.0 * t * phase)) * (1.0-0.62*phase)
			tail = sin(TAU * 465.0 * t) * (1.0-smoothstep(0.20,0.67,phase))
		var env := smoothstep(0.0,0.014,phase) * pow(1.0-phase,2.6)
		var sample := (body*0.36 + shine*0.27 + (noise-last)*0.33 + tail*0.40) * env
		smp.encode_s16(i*2,roundi(clampf(sample,-1.0,1.0)*32767.0))
	var result := AudioStreamWAV.new()
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.mix_rate = RATE
	result.data = smp
	return result
