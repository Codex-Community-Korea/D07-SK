extends Node

# Received traffic and suit notifications have separate lifetimes.
enum Cue { NONE, PILOT, MEDIC, ECHO, ANTENNA, DISTRESS, SPOOF }

var history: Array[Dictionary] = []
var pending: Array[Dictionary] = []
var current: Dictionary = {}
var remaining := 0.0
var ambience := AudioStreamPlayer.new()
var impact := AudioStreamPlayer.new()
var receiver := AudioStreamPlayer.new()
var room := AudioStreamPlayer.new()
var cabin_tone: AudioStreamWAV
var rain: AudioStreamWAV
var signature: AudioStreamWAV
var interference: AudioStreamWAV
const FIELD_DB := -23.0
var beds: Dictionary = {}
var taps: Array[AudioStreamWAV] = []
const RATE := 12000

func _ready() -> void:
	add_child(ambience)
	add_child(receiver)
	add_child(room)
	room.process_mode = Node.PROCESS_MODE_ALWAYS
	room.volume_db = -26.0
	add_child(impact)
	impact.process_mode = Node.PROCESS_MODE_ALWAYS
	receiver.process_mode = Node.PROCESS_MODE_ALWAYS
	taps = [_tap(182.0),_tap(114.0)]

func receive(stage: int, source: String, line: String, seconds := 4.0, broadcast := true, cue := Cue.NONE) -> void:
	for entry in history:
		if entry.stage == stage and entry.source == source and entry.line == line:
			return
	var packet := {"stage":stage,"source":source,"line":line,"seconds":seconds,"cue":cue}
	history.append(packet)
	if broadcast:
		pending.append(packet)

# A redeployed operative needs the same instructions without duplicate log entries.
func instruct(stage: int, source: String, line: String) -> void:
	for packet in history:
		if packet.stage == stage and packet.source == source and packet.line == line:
			pending.append(packet)
			return
	receive(stage,source,line,4.1)

# Replays reuse the same entry in the journal instead of filling it with duplicates.
func replay_call(stage: int, source: String, line: String) -> void:
	for packet in history:
		if packet.source == source and packet.line == line and packet.cue == Cue.DISTRESS:
			pending.append(packet)
			return
	receive(stage,source,line,3.4,true,Cue.DISTRESS)

func cut() -> void:
	pending.clear()
	current = {}
	remaining = 0.0
	receiver.stop()
	ambience.volume_db = FIELD_DB

func tick(delta: float) -> void:
	remaining = maxf(0.0,remaining-delta)
	if remaining <= 0.0:
		current = {}
		if not pending.is_empty():
			current = pending.pop_front()
			remaining = current.seconds
			if current.cue != Cue.NONE:
				_play_cue(current.cue)
	# Let the location fall quiet beneath the recordings, keeping combat sounds intact.
	var focus := 0.0
	if current.get("cue",Cue.NONE) in [Cue.PILOT,Cue.MEDIC,Cue.ECHO,Cue.DISTRESS,Cue.SPOOF]:
		focus = smoothstep(0.0,0.35,current.seconds-remaining)*smoothstep(0.0,0.6,remaining)
	ambience.volume_db = FIELD_DB-7.0*focus

# The field is paused while a record is playing. This bed ends with the shot.
func room_tone(outside: bool) -> void:
	if outside and rain == null:
		rain = _room_loop(true)
	if not outside and cabin_tone == null:
		cabin_tone = _room_loop(false)
	room.stream = rain if outside else cabin_tone
	room.play()

func _room_loop(outside: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1408
	var data := PackedByteArray()
	var count := RATE*3
	data.resize(count*2)
	var low := 0.0
	for i in count:
		var t := float(i)/RATE
		var noise := rng.randf_range(-1.0,1.0)
		low = lerpf(low,noise,0.09)
		var sound := low*0.28 + sin(TAU*68*t)*0.22 + sin(TAU*102*t)*0.09
		if outside:
			sound = (noise*0.18+low*0.62)*(0.72+0.18*sin(TAU*t/3.0))
		var fade := smoothstep(0.0,0.012,minf(t,3.0-t))
		data.encode_s16(i*2,roundi(27000*sound*fade))
	return _wave(data,true)

func play_signature() -> void:
	_play_cue(Cue.ANTENNA)

func echo() -> void:
	_play_cue(Cue.SPOOF)

func _play_cue(cue: Cue) -> void:
	var broken := cue in [Cue.ECHO,Cue.DISTRESS,Cue.SPOOF]
	if broken and interference == null:
		interference = _interference()
	receiver.stream = interference if broken else signature
	receiver.volume_db = -16.0 if broken else -20.0
	receiver.play()

# The drone repeats the same two notes as the bodies, with dropouts and receiver noise.
func _interference() -> AudioStreamWAV:
	var samples := signature.data.duplicate()
	var noise := RandomNumberGenerator.new()
	noise.seed = 612
	var old := 0.0
	var frames := samples.size() / 2
	for i in frames:
		var t := float(i)/signature.mix_rate
		var note := samples.decode_s16(i*2)/32768.0
		var sample := noise.randf_range(-1.0,1.0)
		var crackle := (sample-old)*0.29
		old = sample
		var gate := 0.08 if (t>0.08 and t<0.12) or (t>0.17 and t<0.24) else 1.0
		var envelope := smoothstep(0.0,0.007,t)*smoothstep(0.0,0.06,float(frames-i)/signature.mix_rate)
		samples.encode_s16(i*2,roundi(22000*(note+crackle)*gate*envelope))
	var distorted := _wave(samples,false)
	distorted.mix_rate = signature.mix_rate
	return distorted

func tune(region: int) -> void:
	if not beds.has(region):
		beds[region] = _wind(region)
	if ambience.stream == beds[region]:
		return
	ambience.stream = beds[region]
	ambience.volume_db = FIELD_DB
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
