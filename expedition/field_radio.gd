extends Node

# Received traffic and suit notifications have separate lifetimes.
var history: Array[Dictionary] = []
var pending: Array[Dictionary] = []
var current: Dictionary = {}
var remaining := 0.0
var ambience := AudioStreamPlayer.new()
var impact := AudioStreamPlayer.new()
var beds: Dictionary = {}
var taps: Array[AudioStreamWAV] = []
const RATE := 12000

func _ready() -> void:
	add_child(ambience)
	add_child(impact)
	impact.process_mode = Node.PROCESS_MODE_ALWAYS
	taps = [_tap(182.0),_tap(114.0)]

func receive(stage: int, source: String, line: String, seconds := 4.0, broadcast := true) -> void:
	for entry in history:
		if entry.stage == stage and entry.source == source and entry.line == line:
			return
	var packet := {"stage":stage,"source":source,"line":line,"seconds":seconds}
	history.append(packet)
	if broadcast:
		pending.append(packet)

func tick(delta: float) -> void:
	remaining = maxf(0.0,remaining-delta)
	if remaining <= 0.0:
		current = {}
		if not pending.is_empty():
			current = pending.pop_front()
			remaining = current.seconds

func tune(region: int) -> void:
	if not beds.has(region):
		beds[region] = _wind(region)
	if ambience.stream == beds[region]:
		return
	ambience.stream = beds[region]
	ambience.volume_db = -23
	ambience.play()

func knock(reply: bool) -> void:
	impact.stream = taps[1 if reply else 0]
	impact.volume_db = -5 if reply else -3
	impact.play()

func _wave(samples: PackedByteArray, repeat: bool) -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = samples
	if repeat:
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sound.loop_end = samples.size() / 2
	return sound

func _tap(hz: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(RATE)
	for i in range(RATE / 2):
		var t := float(i) / RATE
		var ring := sin(TAU*hz*t) + 0.55*sin(TAU*hz*2.73*t)
		var transient := sin(TAU*923.0*t)*exp(-149*t)
		data.encode_s16(2*i,roundi(15100*(transient+ring*exp(-17*t))))
	return _wave(data,false)

func _wind(region: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(2*RATE*6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 761+region
	var breeze := 0.0
	var low := 0.0
	var tone: float = [314.0,1180.0,124.0,64.0][region]
	var filter: float = [0.09,0.32,0.16,0.035][region]
	for i in range(6*RATE):
		var t := float(i)/RATE
		breeze = lerpf(breeze,rng.randf_range(-1.0,1.0),filter)
		low = lerpf(low,breeze,0.018)
		var gust := 0.55-0.27*cos(TAU*t/3.0)+0.14*sin(5*TAU*t/6.0)
		var pulse := pow(maxf(0,sin(TAU*t*4.0/6.0)),4.0)
		var wave := (breeze-low*0.6)*gust
		var whine := sin(TAU*t*tone+2.0*sin(TAU*t))
		match region:
			0: wave += whine*0.075*gust
			1: wave += whine*0.05*pulse*pow(sin(TAU*t*6),4.0)
			2: wave += low*1.3*gust
			3: wave += whine*0.22*pulse
		var edge := smoothstep(0.0,0.18,minf(t,6.0-t))
		data.encode_s16(i*2,roundi(25000.0*wave*edge))
	return _wave(data,true)
