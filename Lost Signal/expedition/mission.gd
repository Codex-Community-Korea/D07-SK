extends Node2D

const Art = preload("res://expedition/art.gd")
const Regions = preload("res://expedition/regions.gd")
const CREATURE = preload("res://expedition/creature.tscn")
const Salvage = preload("res://expedition/salvage.gd")
const FIELD_EFFECT = preload("res://expedition/impact_effect.gd")
const FieldRadio = preload("res://expedition/field_radio.gd")
const Incursion = preload("res://expedition/incursion.gd")
const SuitRecorder = preload("res://expedition/suit_recorder.gd")
const Shelter = preload("res://expedition/shelter.gd")
const Recordings = preload("res://expedition/recordings.gd")
const NAMES = ["YUN", "PARK", "HAN", "KIM", "LEE", "CHO"]
const RELAY = Regions.RELAY
const LOG_A = Regions.FLIGHT_RECORD
const LOG_B = Regions.MEDICAL_RECORD
const SURVEY_SITE = Regions.SURVEY_SITE
const ELITE_A = Regions.ELITE_BODY_A
const ELITE_B = Regions.ELITE_BODY_B
const SCATTER_CACHE := Vector2(335,115)
const ARC_CACHE := Vector2(-390,205)
const PROMPTS := {
	12:"응급 키트 사용", 15:"산탄총 회수", 16:"아크 리피터 회수",
	31:"엘리트 대원 수색", 32:"엘리트 대원 수색"
}
enum State { TITLE, ACTIVE, PAUSED, KIA, COMPLETE, STORY, BRIEFING, LANDING, TRANSIT, MOD_SELECT, KNOCK, DEPARTURE }
enum Stage { SURVEY, FIRST_TRACE, TRIANGULATION, WRECK, ESCORT, SECOND_TRACE, POWER, RELAY_DEFENSE }

# Only the current step is active. Completed steps are checkpoints for the next operative.
const STAGES := [
	{
		"name":"착륙 신호", "region":Regions.FOREST,
		"radio":"동쪽에서 정찰 드론 신호 확인.",
		"steps":[{"pos":SURVEY_SITE, "id":6, "label":"드론 연결"}]
	},
	{
		"name":"포자 속 신호", "region":Regions.FOREST,
		"radio":"조종사 이도현. 심박이 잡히지 않습니다.",
		"loot":{SCATTER_CACHE:15, ELITE_A:31},
		"steps":[
			{"pos":LOG_A, "id":14, "label":"조종사 시신 수색"},
			{"pos":Vector2(315,-180), "id":6, "label":"사막 쪽 퇴로 확보", "waves":2}
		]
	},
	{
		"name":"사막 삼각 측량", "region":Regions.DESERT,
		"radio":"같은 신호가 세 방향에서 옵니다. 안테나 세 곳의 수신 시각을 대조해 볼게요.",
		"loot":{Vector2(80,210):12},
		"steps":[
			{"pos":Vector2(-345,175), "id":7, "label":"서쪽 안테나", "hold":7.0},
			{"pos":Vector2(30,-205), "id":7, "label":"북쪽 안테나", "hold":7.0},
			{"pos":Vector2(365,135), "id":7, "label":"동쪽 안테나", "hold":7.0}
		]
	},
	{
		"name":"추락한 화물선", "region":Regions.DESERT,
		"radio":"화물칸에 조종사의 발신기가 있어요. 마지막 교신 상대를 찾을 수 있습니다.",
		"loot":{ARC_CACHE:16, Vector2(205,140):12},
		"steps":[
			{"pos":Vector2(290,210), "id":30, "label":"화물칸 개방", "waves":3},
			{"pos":Vector2(-350,-180), "id":13, "label":"발신기 회수"},
			{"pos":Vector2(395,-125), "id":6, "label":"의무관 신호 추적"}
		]
	},
	{
		"name":"밀림의 길잡이", "region":Regions.JUNGLE,
		"radio":"의무소를 찾으려면 수진 씨가 남긴 응급 표식 다섯 개를 읽어야 해요.",
		"loot":{ELITE_B:32, Vector2(270,80):12},
		"steps":[
			{"pos":Vector2(-390,165), "id":6, "label":"드론 호위 시작",
			 "path":[Vector2(-390,-205),Vector2(60,-205),Vector2(60,190),Vector2(410,190),Vector2(410,-155)]}
		]
	},
	{
		"name":"야전 의무소", "region":Regions.JUNGLE,
		"radio":"마지막 표식이 여기서 끊겼어요. 수진 씨 손에 녹음기가 있습니다.",
		"loot":{Vector2(-115,-190):12},
		"steps":[
			{"pos":LOG_B, "id":14, "label":"의무관 시신 수색"},
			{"pos":Vector2(310,-185), "id":6, "label":"해독 단말까지 돌파", "waves":3},
			{"pos":Vector2(-345,-205), "id":7, "label":"대피소 좌표 해독", "hold":12.0}
		]
	},
	{
		"name":"빙하 발전소", "region":Regions.ARCTIC,
		"radio":"눈 위에 발자국이 있습니다. 발전소에서 끊깁니다.",
		"loot":{SCATTER_CACHE:15, ARC_CACHE:16, ELITE_A:31, ELITE_B:32},
		"steps":[
			{"pos":Vector2(-410,-165), "id":13, "label":"서쪽 전지 회수"},
			{"pos":Vector2(0,170), "id":7, "label":"첫 전지 연결", "hold":6.0},
			{"pos":Vector2(415,-210), "id":13, "label":"동쪽 전지 회수"},
			{"pos":Vector2(0,170), "id":7, "label":"발전소 재가동", "waves":2}
		]
	},
	{
		"name":"마지막 송신", "region":Regions.ARCTIC,
		"radio":"눈보라로 착륙선이 우리를 못 찾습니다. 통신탑에서 착륙 좌표를 보내야 해요.",
		"loot":{Vector2(195,95):12},
		"steps":[
			{"pos":RELAY, "id":7, "label":"착륙 좌표 송신", "hold":36.0},
			{"pos":Shelter.CONTACT, "id":34, "label":"류서린 호위 시작"},
			{"pos":Shelter.SHIP, "id":29, "label":"서린과 함께 탑승"}
		]
	}
]
const TRANSCRIPTS = {
	LOG_A:"추락 6분 전, 사막에서 우리 함선의 조난 신호가 먼저 왔다.",
	LOG_B:"도현 씨가 문밖에 서 있어. 내가 사망을 확인했는데. 서린은 설원으로 보냈어."
}
const LOG_OWNERS = {LOG_A:"조종사 이도현",LOG_B:"의무관 한수진"}
const ELITE_LOGS = {
	31:["선발대  /  SEO  07","내 산탄총은 동쪽에 뒀다. 도현 씨 목소리가 들려도 따라가지 마."],
	32:["선발대  /  JIN  12","서린 씨에게 내 목도리를 줬다. 눈밭에서도 잘 보일 거야."]
}
const CODA_START := 18.0
const DEPARTURE_LENGTH := CODA_START+10.0
const MOD_IDS := ["overclock", "stabilizer"]
const MOD_NAMES := ["과충전 코일", "위상 안정기"]
const MOD_DESCRIPTIONS := [
	"위력과 탄속 증가 / 발사 간격 증가",
	"연사와 탄속 증가 / 산탄 폭 감소"
]
const HOLD_RADIUS := 146.0
const ESCORT_RADIUS := 165.0
const DRONE_SPEED := 63.0
# The perimeter is kept clear in every layout.
const ENTRY_POINTS := [
	Vector2(-555,-310),Vector2(-260,-355),Vector2(0,-345),Vector2(255,-350),
	Vector2(555,-310),Vector2(550,0),Vector2(550,310),Vector2(185,355),
	Vector2(-50,360),Vector2(-320,350),Vector2(-550,310),Vector2(-550,0)
]
const LANDING_LENGTH := 4.3
const BURST_COOLDOWN := 3.0
const BIOME_CROSSING := 4.6
const SECTOR_FADE := 0.65
const LINK_LENGTH := 5.45
const ENTRY_INTERVAL := 0.65
const FIRST_WARNING := 2.6
const PACK_WARNING := 1.45

var state := State.TITLE
var stage: int = Stage.SURVEY
var chapter := 0
var recording := Recordings.new()
var elapsed := 0.0
var sites: Dictionary = {}
var arrival_time := 0.0
var logs: Array[Vector2] = []
var nearest := Vector2.INF
var radio := FieldRadio.new()
var recorder := SuitRecorder.new()
var incursion := Incursion.new()
var shelter := Shelter.new()
var gear_notice := ""
var gear_time := 0.0
var drone := false
var drone_pos := Vector2.ZERO
var pulse := 0.0
var burst_origin := Vector2.ZERO
var burst_cd := 0.0
var clouds: Array[Dictionary] = []
var salvage := Salvage.new()
var step_index := 0
var task: Dictionary
var task_running := false
var hold_time := 0.0
var landing_started := -INF
var waypoint := 0
var waves := 0
var wave_size := 1
var play_time := 0.0
var wave_time := 0.0
var alerted := false
var pending_spawns: Array[Vector2] = []
var entry_time := 0.0
var carrier_pending := false
var rustle := AudioStreamPlayer2D.new()
var used_medkit := false
var recovered_elite_bodies: Array[int] = []
var searched_bodies: Array[Vector2] = []
var pending_elite_id := 0
var mod_choice := 0
var signal_phase := 0.0
var beacon := AudioStreamPlayer2D.new()
var reception := 0
var echo_age := 1.0
@onready var player = $Player

func _ready() -> void:
	add_child(radio)
	player.died.connect(_fallen)
	beacon.stream = _beacon_tone()
	radio.signature = beacon.stream
	add_child(beacon)
	rustle.stream = _approach_sound()
	add_child(rustle)
	_prepare_stage()
	get_tree().paused = true

# A short pair of radio tones, generated once per mission.
func _beacon_tone() -> AudioStreamWAV:
	const RATE := 22050
	var data := PackedByteArray()
	var frames: int = int(RATE * 0.28)
	data.resize(frames * 2)
	for i in frames:
		var t: float = float(i) / RATE
		var age: float = t if t < 0.13 else t - 0.13
		var hz: float = 740.0 if t < 0.13 else 988.0
		var envelope: float = smoothstep(0.0,0.006,age) * exp(-34.0*age) * (1.0-smoothstep(0.10,0.13,age))
		data.encode_s16(i*2,roundi(22000.0*sin(TAU*hz*age)*envelope))
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = RATE
	tone.data = data
	return tone

# Two low, muffled impacts give the first movement a direction off screen.
func _approach_sound() -> AudioStreamWAV:
	const RATE := 22050
	var data := PackedByteArray()
	var frames := int(0.84*RATE)
	data.resize(frames*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 285
	var noise := 0.0
	for i in frames:
		var t: float = float(i)/RATE
		var age: float = t if t < 0.36 else t-0.36
		noise = lerpf(noise,rng.randf_range(-1.0,1.0),0.18)
		var envelope: float = smoothstep(0.0,0.035,age)*exp(-9.0*age)*(1.0-smoothstep(0.27,0.36,age))
		var impact: float = sin(TAU*age*(127.0-93.0*age))*0.44 + noise
		data.encode_s16(i*2,roundi(21000.0*impact*envelope))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream

func _track_beacon(delta: float) -> void:
	echo_age += delta
	if task.id != 14 or arrival_time < 0.35 or reception == 3:
		return
	# Each distance band sounds only once, even if the operative doubles back.
	var distance: float = player.position.distance_to(task.pos)
	var band: int = int(distance < 330.0) + int(distance < 195.0) + int(distance < 95.0)
	if band > reception:
		reception = band
		echo_age = 0.0
		beacon.position = task.pos
		beacon.volume_db = -23.0 + band*3.0
		beacon.play()

func notify(text: String) -> void:
	gear_notice = text
	gear_time = 3.0

func say(source: String, text: String, duration := 4.0, cue := FieldRadio.Cue.NONE) -> void:
	radio.receive(stage,source,text,duration,true,cue)

func _first_contact() -> void:
	if stage == Stage.SURVEY:
		say("관제소",STAGES[stage].radio,2.45)
	else:
		say("드론",STAGES[stage].radio,3.7)

func _report_step() -> void:
	match stage:
		Stage.TRIANGULATION:
			if step_index == 0:
				say("서쪽 안테나","14시 02분. 조난 신호 수신. 구조를 위해 항로 변경.",4.0,FieldRadio.Cue.ANTENNA)
			elif step_index == 1:
				say("북쪽 안테나","14시 08분. 지면 충돌. 방금 들은 것과 똑같은 구조 요청입니다.",4.0,FieldRadio.Cue.ANTENNA)
			else:
				say("동쪽 안테나","14시 14분. 또 6분 간격입니다. 신호가 온 곳은 추락한 화물선입니다.",4.0,FieldRadio.Cue.ANTENNA)
		Stage.WRECK:
			if step_index == 1:
				say("드론","전지도 없는데 아직 신호가 옵니다. 마지막 교신 상대는 의무관 한수진.",4.8)
		Stage.SECOND_TRACE:
			if step_index == 0:
				say("드론","녹음기에 대피소 좌표가 있어요. 저쪽 단말에 연결해야 읽을 수 있습니다.",4.4)
		Stage.POWER:
			if step_index == 1:
				say("선발대  /  마지막 교신","균사체가 전파를 6분 전으로 돌려보낸다. 구조선에 알려야 해.",5.0)
			elif step_index == 2:
				say("드론","주황색 목도리에서 풀린 실입니다. 발자국이 대피소로 이어집니다.")
		Stage.RELAY_DEFENSE:
			if step_index == 0:
				radio.cut()
				say("관제소","류서린 신원 확인. 수색을 중단하고 표시 지점의 생존자를 호위하라.",3.8,FieldRadio.Cue.SPOOF)
				say("류서린","문 좀 열어 줘. 나야. 추워.",3.0,FieldRadio.Cue.SPOOF)

func callsign() -> String:
	return "%s  /  %03d" % [NAMES[(RunState.operative_number-1) % NAMES.size()],RunState.operative_number]

func biome() -> int:
	return STAGES[stage].region

func objective() -> Vector2:
	if incursion.active:
		return player.position
	if not recorder.first_signal.is_empty():
		return recorder.first_signal.pos
	if task_running and task.has("path"):
		return drone_pos
	if task_running and task.has("waves"):
		var closest: Vector2 = task.pos
		var best := INF
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not enemy.is_queued_for_deletion():
				var d: float = player.position.distance_squared_to(enemy.position)
				if d < best:
					best = d
					closest = enemy.position
		return closest
	return task.pos

func can_recover() -> bool:
	if recorder.nearby.is_empty():
		return false
	return recorder.nearby == recorder.first_signal or nearest == Vector2.INF or player.position.distance_to(recorder.nearby.pos) < 34.0

func action_prompt() -> String:
	if can_recover():
		return recorder.nearby.name+" 수색"
	if nearest == Shelter.DOOR and sites.get(nearest) == 33:
		return "문 두드리기"
	if nearest == Shelter.SHIP and sites.get(nearest) == 29 and step_index == 1:
		return "서린을 남기고 이륙" if shelter.confirm_time > 0.0 else "단독 이륙"
	if nearest == task.pos:
		return task.label
	return PROMPTS[sites[nearest]]

func carrying_cell() -> bool:
	return stage == Stage.POWER and step_index in [1,3] and not task_running

func in_range() -> bool:
	if task.has("path"):
		return player.position.distance_to(drone_pos) <= ESCORT_RADIUS
	return player.position.distance_to(task.pos) <= HOLD_RADIUS

func task_progress() -> float:
	if task.has("hold"):
		return clampf(hold_time / float(task.hold),0,1)
	if task.has("path"):
		var start: Vector2 = task.pos if waypoint == 0 else task.path[waypoint-1]
		var finish: Vector2 = task.path[waypoint]
		var segment := start.distance_to(drone_pos) / start.distance_to(finish)
		return (waypoint + segment) / float(task.path.size())
	var remaining: int = get_tree().get_node_count_in_group("enemies")+pending_spawns.size()
	return clampf((waves - float(remaining) / wave_size) / float(task.waves),0,1)

func task_status() -> String:
	if incursion.active:
		return incursion.status()
	if task.has("waves"):
		var alive := get_tree().get_node_count_in_group("enemies")
		if alive == 0 and not pending_spawns.is_empty():
			return "주변에서 움직임 감지"
		var remaining: int = alive+pending_spawns.size()
		if remaining == 0 and waves < int(task.waves):
			return "다음 교전   %d초" % ceili(maxf(0,wave_time))
		return "교전   %d / %d     남은 적 %d" % [waves,task.waves,remaining]
	if not in_range():
		if task.has("path"):
			return "드론 연결 끊김   /   표식 해독 중단"
		if stage == Stage.RELAY_DEFENSE:
			return "통신탑 연결 끊김   /   착륙 보류"
		return "신호 연결 끊김"
	if task.has("path"):
		return "의무소 추적   /   응급 표식  %d / %d" % [waypoint,task.path.size()]
	if stage == Stage.RELAY_DEFENSE and hold_time >= 24.0:
		return "착륙선 유도   %d초" % ceili(float(task.hold)-hold_time)
	return "%s   %d초" % [task.label,ceili(float(task.hold)-hold_time)]

# The HUD runs while the scene tree is paused. Only it advances these cutscenes.
func advance_intro() -> void:
	radio.impact.stop()
	radio.receiver.stop()
	elapsed = 0.0
	match state:
		State.TITLE:
			state = State.STORY
			radio.room_tone(false)
			chapter = 0
		State.STORY:
			chapter += 1
			if chapter >= $HUD/Display.STORY.size():
				state = State.BRIEFING
				chapter = 0
		State.BRIEFING:
			chapter += 1
			if chapter >= $HUD/Display.BRIEFING.size():
				state = State.LANDING
				radio.room.stop()
				player.visible = false
		State.LANDING:
			player.visible = true
			player.immunity = 1.2
			player.get_node("Camera2D").offset = Vector2.ZERO
			player.get_node("Camera2D").force_update_scroll()
			queue_redraw()
			begin()

func crossing_biomes() -> bool:
	return state == State.TRANSIT and biome() != STAGES[stage+1].region

func advance_recording(skip := false) -> void:
	if state != State.TRANSIT or not recording.active():
		return
	elapsed = 0.0
	recording.advance(self,skip)
	if not recording.active():
		elapsed = SECTOR_FADE

func arrive() -> void:
	if state != State.TRANSIT or recording.active():
		return
	_open_stage(stage+1)
	player.ui_click = Input.is_action_pressed("fire")

func tick_intro(delta: float) -> void:
	if state == State.KNOCK:
		elapsed += delta
		while shelter.taps < Shelter.BEATS.size() and elapsed >= Shelter.BEATS[shelter.taps]:
			radio.knock(shelter.taps == 2)
			shelter.taps += 1
		queue_redraw()
		if elapsed >= Shelter.LENGTH:
			finish_scene()
		return
	if state == State.DEPARTURE:
		var before := elapsed
		elapsed += delta
		if shelter.outcome == Shelter.Outcome.RESCUED:
			for beat in [13.0,13.43,14.1]:
				if before < beat and elapsed >= beat:
					radio.knock(beat == 14.1)
		elif shelter.outcome == Shelter.Outcome.ALONE and before < 10.55 and elapsed >= 10.55:
			radio.knock(true)
		elif shelter.outcome == Shelter.Outcome.DECEIVED and before < 14.1 and elapsed >= 14.1:
			radio.echo()
		if before < CODA_START and elapsed >= CODA_START:
			radio.room_tone(true)
		if shelter.outcome == Shelter.Outcome.DECEIVED and before < CODA_START+5.0 and elapsed >= CODA_START+5.0:
			radio.echo()
		if elapsed >= DEPARTURE_LENGTH:
			finish_scene()
		return
	if state == State.TRANSIT:
		elapsed += delta
		if recording.active():
			recording.tick(self,delta)
			return
		var duration := BIOME_CROSSING if crossing_biomes() else SECTOR_FADE
		if elapsed >= (LINK_LENGTH if stage == Stage.SURVEY else duration):
			arrive()
		return
	if state == State.STORY or state == State.BRIEFING:
		# Reading time only moves the camera and cues sound. Input turns the page.
		var before := elapsed
		elapsed += delta
		if state == State.STORY:
			if chapter == 2:
				for beat in Shelter.BEATS:
					if before < beat and elapsed >= beat:
						radio.knock(beat == Shelter.BEATS.back())
			elif chapter == 3 and before < 0.38 and elapsed >= 0.38:
				radio.echo()
		return
	if state == State.LANDING:
		elapsed += delta
		if elapsed >= LANDING_LENGTH:
			advance_intro()

func finish_scene() -> void:
	if state == State.KNOCK:
		shelter.taps = 3
		shelter.open(self)
		radio.impact.stop()
		sites.erase(Shelter.DOOR)
		if step_index == 1:
			_finish_step()
		else:
			$Forest.trace(Shelter.DOOR,Shelter.SHIP,29)
		# With the channel exposed, the thing at the rendezvous gives chase.
		_add_enemy(Shelter.CONTACT,false)
		alerted = true
		wave_time = 1.1
		state = State.ACTIVE
		get_tree().paused = false
		player.ui_click = Input.is_action_pressed("fire")
		radio.receive(stage,"통역관 류서린","밖에서 두 번 두드린 건 당신이 처음이에요. 제 목소리는 계속 들렸는데.",4.0,false)
	elif state == State.DEPARTURE:
		radio.cut()
		radio.impact.stop()
		radio.room.stop()
		state = State.COMPLETE
	elapsed = 0.0

func begin() -> void:
	if state == State.COMPLETE:
		RunState.operative_number = 1
		RunState.recovered_logs = 0
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	if state == State.TITLE:
		_open_stage(Stage.SURVEY)
		return
	if state == State.LANDING:
		radio.tune(biome())
		_first_contact()
	state = State.ACTIVE
	get_tree().paused = false

func _open_stage(next: int) -> void:
	recording.clear()
	radio.room.stop()
	var entering := next != stage or state == State.TITLE
	if next != stage:
		step_index = 0
		used_medkit = false
		searched_bodies.clear()
	stage = next
	_clear_combat()
	player.reset_run()
	_prepare_stage()
	radio.tune(biome())
	if entering:
		_first_contact()
	state = State.ACTIVE
	get_tree().paused = false
	queue_redraw()

func _prepare_stage() -> void:
	Regions.active_region = biome()
	nearest = Vector2.INF
	arrival_time = 0.0
	recorder.reset_track()
	gear_time = 0.0
	drone_pos = player.position + Vector2(-45,-47)
	sites.clear()
	var loot: Dictionary = STAGES[stage].get("loot", {})
	for point: Vector2 in loot:
		var id: int = loot[point]
		if id in recovered_elite_bodies or (id == 12 and used_medkit):
			continue
		if (id == 15 and player.owns_weapon("scattergun")) or (id == 16 and player.owns_weapon("arc_repeater")):
			continue
		sites[point] = id
	$Forest.configure_stage(stage, biome())
	_set_step()
	if stage == Stage.RELAY_DEFENSE and step_index == 2:
		shelter.guest = player.position+Vector2(32,12)
		shelter.path.clear()
	alerted = shelter.answered
	pending_spawns.clear()
	entry_time = 0.0
	wave_time = 0.0
	player.get_node("Camera2D").force_update_scroll()

func _set_step(start := Vector2.ZERO) -> void:
	reception = 0
	echo_age = 1.0
	task = STAGES[stage].steps[step_index]
	task_running = false
	hold_time = 0.0
	waves = 0
	waypoint = 0
	nearest = Vector2.INF
	sites[task.pos] = task.id
	if shelter.waiting(self):
		sites[Shelter.DOOR] = 33
		sites[Shelter.SHIP] = 29
	$Forest.trace(start,task.pos,task.id)
	queue_redraw()

func _finish_step() -> void:
	_report_step()
	sites.erase(task.pos)
	if stage == Stage.RELAY_DEFENSE and step_index == 0:
		# The lander can only home in once the suit has finished transmitting.
		landing_started = play_time
		salvage.recover_parts(player)
		_silence_field()
		_clear_combat()
		alerted = false
	if step_index + 1 < STAGES[stage].steps.size():
		if task.has("waves"):
			wave_time = 7.0
		step_index += 1
		_set_step(Shelter.DOOR if shelter.answered else task.pos)
		return
	nearest = Vector2.INF
	salvage.recover_parts(player)
	_silence_field()
	# Keep the departing arena intact until the travel shot has faded out.
	state = State.TRANSIT
	elapsed = 0.0
	get_tree().paused = true
	recording.begin(self)

func _evacuate(site: int) -> void:
	match site:
		33:
			radio.cut()
			radio.knock(false)
			shelter.taps += 1
			shelter.pulse_age = 0.0
			if shelter.taps == 2:
				shelter.side = -1.0 if player.position.x > Shelter.DOOR.x else 1.0
				state = State.KNOCK
				elapsed = Shelter.BEATS[1]
				get_tree().paused = true
		34:
			shelter.recruit(self)
			_finish_step()
		29:
			if step_index == 1:
				if shelter.confirm_time <= 0.0:
					shelter.confirm_time = 4.0
					return
				shelter.outcome = Shelter.Outcome.ALONE
			elif shelter.guest.distance_to(Shelter.SHIP) > 118.0:
				notify("서린이 따라올 때까지 기다리세요")
				return
			else:
				shelter.outcome = Shelter.Outcome.RESCUED if shelter.answered else Shelter.Outcome.DECEIVED
			nearest = Vector2.INF
			salvage.recover_parts(player)
			_silence_field()
			radio.cut()
			radio.ambience.stop()
			state = State.DEPARTURE
			elapsed = 0.0
			get_tree().paused = true

func _silence_field() -> void:
	beacon.stop()
	rustle.stop()
	pending_spawns.clear()

func _clear_combat() -> void:
	for node in get_children():
		if node is EnemyBase or node is PulseProjectile or node.is_in_group("field_effects"):
			node.queue_free()
	clouds.clear()
	salvage.clear()
	burst_cd = 0.0
	pulse = 0.0

func _start_wave() -> void:
	waves += 1
	var count := 3 if stage == Stage.FIRST_TRACE else 4
	var alive := get_tree().get_node_count_in_group("enemies")
	_queue_pack(count-alive-pending_spawns.size())
	wave_size = maxi(1,alive+pending_spawns.size())
	# This interval only counts down once the last creature falls.
	wave_time = 2.0

func _entry_points(count: int) -> Array[Vector2]:
	var candidates: Array[Vector2] = []
	var enemies := get_tree().get_nodes_in_group("enemies")
	for point: Vector2 in ENTRY_POINTS:
		if point in pending_spawns or point.distance_to(player.position) < 270 or $Forest.blocked(point):
			continue
		if enemies.any(func(enemy): return point.distance_to(enemy.position) < 55):
			continue
		candidates.append(point)
	# Keep attacks close enough for the existing chase logic, but vary their direction.
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(player.position) < b.distance_squared_to(player.position))
	candidates.resize(mini(candidates.size(), count + 1))
	candidates.shuffle()
	candidates.resize(mini(candidates.size(),count))
	return candidates

func _queue_pack(count: int) -> void:
	if count <= 0:
		return
	var incoming := _entry_points(count)
	if incoming.is_empty():
		return
	if pending_spawns.is_empty():
		entry_time = PACK_WARNING if alerted else FIRST_WARNING
		if not alerted:
			# Hear the black box before the first pack reaches the player.
			var protected_time := radio.remaining
			for packet in radio.pending:
				if packet.source in LOG_OWNERS.values() or packet.source == "헬멧 진단" or packet.cue == FieldRadio.Cue.DISTRESS:
					protected_time += packet.seconds
			entry_time = maxf(entry_time,maxf(4.2-arrival_time,protected_time+0.5))
		rustle.position = incoming[0]
		rustle.pitch_scale = [0.72,1.14,0.92,0.82][biome()]
		rustle.volume_db = -16.0 if alerted else -10.0
		rustle.play()
		carrier_pending = biome() == Regions.FOREST
		alerted = true
	pending_spawns.append_array(incoming)

func _advance_pack(delta: float) -> void:
	if pending_spawns.is_empty():
		return
	entry_time -= delta
	if entry_time > 0.0:
		return
	var point: Vector2 = pending_spawns.pop_front()
	# Recheck the location because the player can move during the warning.
	if point.distance_to(player.position) < 225.0:
		var alternate := _entry_points(1)
		pending_spawns.append(point if alternate.is_empty() else alternate[0])
		entry_time = PACK_WARNING
		return
	_add_enemy(point,carrier_pending)
	carrier_pending = false
	entry_time = ENTRY_INTERVAL

func _add_enemy(p: Vector2, carrier: bool) -> void:
	var enemy = CREATURE.instantiate()
	enemy.carrier = carrier and biome() == Regions.FOREST
	enemy.position = p
	if incursion.active:
		enemy.move_speed = 158.0
		enemy.collision_mask |= 4
	if enemy.carrier:
		enemy.max_health = 3
		enemy.move_speed = 94.0 if incursion.active else 48.0
		enemy.died.connect(_release_spores)
	enemy.impact_requested.connect(_on_creature_impact)
	enemy.died.connect(_on_creature_died.bind(biome(), enemy.carrier))
	add_child(enemy)
	enemy.awake = true
	enemy.modulate.a = 0.32
	enemy.create_tween().tween_property(enemy,"modulate:a",1.0,0.42)

func _on_creature_impact(at: Vector2, region: int, carrier: bool) -> void:
	_spawn_field_effect(at, FIELD_EFFECT.HIT, region, carrier)

func _on_creature_died(at: Vector2, region: int, carrier: bool) -> void:
	_spawn_field_effect(at, FIELD_EFFECT.DEATH, region, carrier)
	if state == State.ACTIVE:
		if incursion.active:
			incursion.drops += 1
			if incursion.drops%4 != 1:
				return
		salvage.drop(to_local(at))

func _spawn_field_effect(at: Vector2, kind: int, region: int, carrier: bool) -> void:
	var effect = FIELD_EFFECT.new()
	effect.setup(kind, region, carrier)
	effect.position = to_local(at)
	call_deferred("add_child", effect)

func _release_spores(p: Vector2) -> void:
	clouds.append({"pos":p,"life":5.0,"tick":0.25})

func _fallen() -> void:
	if state != State.ACTIVE:
		return
	recorder.lost(self)
	incursion.active = false
	radio.cut()
	_silence_field()
	state = State.KIA
	get_tree().paused = true

func redeploy() -> void:
	if state != State.KIA:
		return
	RunState.operative_number += 1
	_open_stage(stage)
	recorder.handover(self)
	notify("%s  /  신호 인계" % callsign())

func change_mod_weapon(slot: int) -> void:
	player.select_weapon(slot)

func move_mod_choice(direction: int) -> void:
	mod_choice = posmod(mod_choice + direction, MOD_IDS.size())

func choose_mod() -> void:
	var weapon_id: String = player.active_weapon_id
	player.apply_weapon_mod(weapon_id, MOD_IDS[mod_choice])
	recovered_elite_bodies.append(pending_elite_id)
	var body_pos: Vector2 = ELITE_A if pending_elite_id == 31 else ELITE_B
	searched_bodies.append(body_pos)
	sites.erase(body_pos)
	nearest = Vector2.INF
	var entry: Array = ELITE_LOGS[pending_elite_id]
	radio.receive(stage,entry[0],entry[1],4.0,false)
	notify(MOD_NAMES[mod_choice]+" 장착")
	state = State.ACTIVE
	get_tree().paused = false

func _physics_process(delta: float) -> void:
	if state != State.ACTIVE:
		return
	queue_redraw()
	play_time += delta
	arrival_time += delta
	signal_phase += delta
	_track_beacon(delta)
	salvage.tick(delta,player)
	gear_time = maxf(0.0,gear_time-delta)
	radio.tick(delta)
	recorder.tick(self,delta)
	shelter.tick(self,delta)
	pulse = maxf(0,pulse-delta)
	burst_cd = maxf(0,burst_cd-delta)
	if Input.is_action_just_pressed("gravity_burst") and burst_cd <= 0:
		burst_cd = BURST_COOLDOWN
		pulse = 0.35
		burst_origin = player.position
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if player.position.distance_to(enemy.position) < 172:
				enemy.apply_knockback(player.position.direction_to(enemy.position),490.0)
	if drone and not (task_running and task.has("path")):
		drone_pos = drone_pos.lerp(player.position+Vector2(-45,-47),minf(1,delta*5))
	nearest = Vector2.INF
	var best := 72.0
	for p: Vector2 in sites:
		var distance: float = p.distance_to(player.position)
		if distance < best:
			nearest = p
			best = distance
	if Input.is_action_just_pressed("interact"):
		if can_recover():
			recorder.recover(self)
		elif nearest != Vector2.INF:
			_interact(nearest)
		if state != State.ACTIVE:
			return
	_update_clouds(delta)
	if state == State.ACTIVE and stage != Stage.SURVEY:
		_update_task(delta)

func _explain_operation() -> void:
	match stage:
		Stage.ESCORT:
			radio.instruct(stage,"드론","표식은 대원님 슈트와 연결해야 읽을 수 있어요. 그동안 놈들을 막아 주세요.")
		Stage.POWER:
			if step_index == 3:
				radio.instruct(stage,"드론","대피소 열선이 켜졌어요. 통신탑에 전력이 들어갈 때까지 여길 지켜 주세요.")
		Stage.RELAY_DEFENSE:
			radio.instruct(stage,"착륙선","슈트의 위치 신호를 잡았다. 착륙할 때까지 통신탑과 연결을 유지해라.")

func _relay_update(previous: float) -> void:
	# These reports follow transmitted data, not time spent fighting outside the link.
	if previous < 12.0 and hold_time >= 12.0:
		radio.instruct(stage,"드론","문에 붙은 얼음이 녹고 있어요. 안쪽에서 뭔가 문을 긁는 소리가 납니다.")
	if previous < 24.0 and hold_time >= 24.0:
		radio.instruct(stage,"착륙선","눈보라 속에 네 신호만 보인다. 조금만 더 버텨. 이제 내려간다.")

func _update_task(delta: float) -> void:
	if incursion.active:
		incursion.tick(self,delta)
		return
	# Searching, scavenging and reading records do not alert the local wildlife.
	if not alerted and not task_running and not carrying_cell():
		return
	_advance_pack(delta)
	var active_enemies := get_tree().get_node_count_in_group("enemies")
	if task_running:
		if task.has("waves"):
			if active_enemies == 0 and pending_spawns.is_empty():
				wave_time -= delta
				if waves >= int(task.waves):
					_finish_step()
				elif wave_time <= 0.0:
					_start_wave()
			return
		if task.has("hold") and in_range():
			var previous := hold_time
			hold_time += delta
			if stage == Stage.RELAY_DEFENSE:
				_relay_update(previous)
			if hold_time >= float(task.hold):
				_finish_step()
				return
		if task.has("path") and in_range():
			var destination: Vector2 = task.path[waypoint]
			drone_pos = drone_pos.move_toward(destination, DRONE_SPEED * delta)
			if drone_pos == destination:
				waypoint += 1
				if waypoint == 1:
					say("이도현  /  드론 채널","수진아, 문 좀 열어 줘. 나야. 추워.",3.6,FieldRadio.Cue.ECHO)
				elif waypoint == 2:
					say(callsign(),"방금 그 목소리… 조종사잖아.",3.0)
					say("드론","지난 10초간 제 스피커는 꺼져 있었습니다.",4.2)
				elif waypoint == 3:
					say("한수진  /  응급 표식 03","저체온 환자 한 명. 이름은 류서린. 손을 쥐면 아주 약하게 맞잡아 준다.",4.5,FieldRadio.Cue.MEDIC)
				if waypoint == task.path.size():
					_finish_step()
					return
				$Forest.trace(drone_pos,task.path[waypoint],6)
	# Patrols give way to faster reinforcements during a scan or an escort.
	wave_time -= delta
	if wave_time <= 0.0 and pending_spawns.is_empty():
		var limit := 5 if task_running else 3
		if active_enemies < limit:
			var pack := 3 if stage == Stage.RELAY_DEFENSE or biome() == Regions.FOREST else 2
			_queue_pack(mini(pack,limit-active_enemies))
		wave_time = 5.5 if task_running else 10.0

func _update_clouds(delta: float) -> void:
	for c in clouds.duplicate():
		c.life -= delta
		c.tick -= delta
		if c.life <= 0:
			clouds.erase(c)
		elif c.tick <= 0:
			c.tick = 0.85
			for body in get_tree().get_nodes_in_group("enemies") + [player]:
				if not body.is_queued_for_deletion() and body.position.distance_to(c.pos) < 75:
					body.take_damage(1)

func _interact(p: Vector2) -> void:
	if state != State.ACTIVE or not sites.has(p):
		return
	var site_type: int = sites[p]
	nearest = Vector2.INF
	if stage == Stage.RELAY_DEFENSE and step_index > 0 and site_type in [29,33,34]:
		_evacuate(site_type)
		return
	if p == task.pos:
		if stage == Stage.SURVEY:
			drone = true
			drone_pos = SURVEY_SITE
			radio.receive(stage,"드론","돌아오셨군요, %s 대원." % callsign(),3.0,false)
			radio.receive(stage,callsign(),"…난 오늘 처음 내려왔는데.",2.8,false)
			radio.remaining = 0.0
			queue_redraw()
		if stage == Stage.RELAY_DEFENSE and site_type == 7 and logs.size() < TRANSCRIPTS.size():
			notify("대표단 기록 두 개가 필요합니다")
			return
		if stage == Stage.POWER and site_type == 13:
			notify("발전소 전지 회수")
			wave_time = 0.0
		if site_type == 14 and p not in logs:
			logs.append(p)
			searched_bodies.append(p)
			RunState.recovered_logs = logs.size()
			say(LOG_OWNERS[p],TRANSCRIPTS[p],5.5,FieldRadio.Cue.PILOT if p == LOG_A else FieldRadio.Cue.MEDIC)
		if task.has("waves") or task.has("hold") or task.has("path"):
			_explain_operation()
			sites.erase(p)
			task_running = true
			wave_time = 0.0
			if task.has("path"):
				drone_pos = p
				$Forest.trace(p,task.path[0],6)
			elif task.has("waves"):
				_start_wave()
			return
		var first_search := stage == Stage.FIRST_TRACE and site_type == 14 and RunState.operative_number == 1
		_finish_step()
		if first_search:
			incursion.start(self)
		return
	match site_type:
		12:
			if player.current_health >= player.max_health:
				notify("부상 없음")
				return
			used_medkit = true
			player.heal(3)
			notify("응급 처치 완료")
		15:
			player.unlock_weapon("scattergun")
			notify("SEO 07  /  산탄총 확보")
			radio.receive(stage,"산탄총  /  SEO 07","잔탄을 세는 대신 총몸에 구해낸 사람의 수를 새겼다. 일곱 줄.",4.0,false)
		16:
			player.unlock_weapon("arc_repeater")
			notify("JIN 12  /  아크 리피터 확보")
			radio.receive(stage,"아크 리피터  /  JIN 12","탄창 안쪽에 작은 글씨가 있다. ‘수진에게 돌려줄 것.’",4.0,false)
		31, 32:
			pending_elite_id = site_type
			mod_choice = 0
			state = State.MOD_SELECT
			get_tree().paused = true
			return
	sites.erase(p)
	queue_redraw()

func _draw() -> void:
	if stage == Stage.SURVEY and state not in [State.TITLE, State.STORY, State.BRIEFING, State.LANDING]:
		Art.shadow(self,Vector2(0,-48),64)
		Art.sprite(self,29,Vector2(0,-102),143)
	for c in clouds:
		_draw_spore_cloud(c)
	if state == State.ACTIVE:
		_draw_approach()
	if pulse > 0:
		draw_arc(burst_origin,172*(1-pulse/0.35),0,TAU,64,Color(Art.MINT,pulse/0.35),5)
	if stage == Stage.POWER:
		Shelter.tracks(self,Vector2(-405,-95),Vector2(-110,96),16)
	elif stage == Stage.RELAY_DEFENSE:
		Shelter.tracks(self,Vector2(-32,60),Shelter.DOOR,11)
		shelter.draw(self)
		if step_index > 0:
			Art.sprite(self,7,RELAY-Vector2(0,38),112)
			Art.glow(self,RELAY-Vector2(0,91),18,Art.MINT,0.65)
	salvage.draw(self)
	recorder.draw(self)
	for body_pos: Vector2 in searched_bodies:
		_draw_corpse(body_pos,false)
	if task_running:
		_draw_operation()
	for p: Vector2 in sites:
		var id: int = sites[p]
		var primary: bool = p == task.pos
		var color: Color = Art.GOLD if primary else Art.MINT
		var size := 54
		if id == 7:
			size = 112
		elif id == 29:
			size = 143
			var descent := (play_time-landing_started)/2.15
			if descent < 1.0:
				_draw_lander(p,descent)
				continue
		if id == 33:
			continue
		if id == 34:
			Art.glow(self,p,37,color,0.23)
		elif id in [15,16]:
			_draw_weapon_cache(p,id)
		elif id in [14,31,32]:
			_draw_corpse(p,true)
		else:
			Art.shadow(self,p,size*0.35)
			Art.glow(self,p,size*0.75,color,0.28)
			Art.sprite(self,id,p-Vector2(0,size*0.33),size)
		if primary and echo_age < 0.65:
			var echo: float = echo_age / 0.65
			draw_arc(p,23+78*echo,0,TAU,64,Color(color,0.95*(1-echo)),2,true)
		elif primary and p != nearest:
			var ripple: float = fmod(signal_phase,1.9) / 1.9
			draw_arc(p,22+30*ripple,0,TAU,48,Color(color,0.65*(1-ripple)),1.6,true)
	if drone and (not task.has("path") or task_running):
		Art.sprite(self,6,drone_pos,39)
		if not pending_spawns.is_empty() and entry_time < FIRST_WARNING:
			var angle: float = drone_pos.angle_to_point(pending_spawns[0])
			var ping: float = fmod(entry_time,0.8)/0.8
			draw_arc(drone_pos,20+13*(1-ping),angle-0.56,angle+0.56,18,Color(Art.PINK,ping),2,true)
		if carrying_cell():
			var cell := drone_pos + Vector2(0,18)
			draw_line(drone_pos,cell,Art.GOLD,2)
			Art.glow(self,cell,23,Art.GOLD,0.45)
			Art.sprite(self,13,cell,26)

# The aircraft passes over the tower, brakes, then settles onto the boarding site.
func _draw_lander(site: Vector2, t: float) -> void:
	var ground := site+Vector2(1280,-424)*pow(1.0-t,1.6)
	var lift := 1.0-smoothstep(0.15,1.0,t)
	var craft := ground-Vector2(0,47+266*lift)
	Art.shadow(self,ground,50-21*lift)
	draw_set_transform(craft,-0.22*lift)
	var power := 1.0-smoothstep(0.76,1.0,t)
	for sign_x in [-1,1]:
		var jet := Vector2(sign_x*41,20)
		var end := jet+Vector2(0,(56+sin(t*136)*9)*power)
		Art.glow(self,jet,56,Art.MINT,0.76*power)
		draw_line(jet,end,Color(Art.MINT,0.68*power),10,true)
		draw_line(jet,jet.lerp(end,0.73),Color.WHITE,3,true)
	Art.sprite(self,28,Vector2.ZERO,143)
	draw_set_transform(Vector2.ZERO)

func _draw_approach() -> void:
	for i in pending_spawns.size():
		var lead: float = entry_time + i*ENTRY_INTERVAL
		if incursion.active:
			lead = maxf(incursion.next_entry,incursion.countdown-Incursion.LENGTH+1.85)+i*Incursion.INTERVAL
		if lead > FIRST_WARNING:
			break
		var pos: Vector2 = pending_spawns[i]
		var strength: float = 1.0-lead/FIRST_WARNING
		var tint: Color = Regions.COLORS[biome()].lerp(Art.PINK,strength*0.58)
		for j in 13:
			var phase: float = fposmod(signal_phase*1.65+j*0.27,1.0)
			var ray := Vector2.from_angle(j*2.4)
			var dust := pos+ray*Vector2(39,18)*(0.3+phase)
			dust.y -= phase*14.0
			draw_circle(dust,1.3+phase*2.2,Color(tint,sin(phase*PI)*strength))
		Art.glow(self,pos,42,tint,strength*0.72)
		if lead < 0.85:
			var glint: float = smoothstep(0.0,0.5,0.85-lead)
			var eyes := pos+pos.direction_to(player.position)*9.0-Vector2(0,6)
			for side in [-1,1]:
				var eye: Vector2 = eyes+Vector2(4*side,0)
				draw_circle(eye,2.6,Color("230e1e",glint))
				draw_circle(eye,1.7,Color(Art.PINK,glint))

func _draw_operation() -> void:
	if task.has("waves"):
		return
	var escort := task.has("path")
	var center: Vector2 = drone_pos if escort else task.pos
	var radius := ESCORT_RADIUS if escort else HOLD_RADIUS
	var tint := Art.MINT if in_range() else Art.GOLD
	draw_circle(center,radius,Color(tint,0.07))
	draw_arc(center,radius,0,TAU,96,Color(tint,0.6),2,true)
	if escort or stage == Stage.RELAY_DEFENSE:
		_draw_uplink(center if escort else center-Vector2(0,68))
	if escort:
		var next_marker: Vector2 = task.path[mini(waypoint,task.path.size()-1)]
		Art.glow(self,next_marker,31,tint,0.40)
		draw_circle(next_marker,11,Color("09202a"))
		draw_line(next_marker-Vector2(5,0),next_marker+Vector2(5,0),tint,3)
		draw_line(next_marker-Vector2(0,5),next_marker+Vector2(0,5),tint,3)
		var ping := fmod(signal_phase,1.8)/1.8
		draw_arc(next_marker,12+17*ping,0,TAU,40,Color(tint,1.0-ping),1.7,true)
	else:
		Art.sprite(self,7,center-Vector2(0,38),112)
		var angle := -PI/2 + TAU*task_progress()
		draw_arc(center,radius-4,-PI/2,angle,96,tint,4,true)

func _draw_uplink(target: Vector2) -> void:
	if not in_range():
		return
	var origin: Vector2 = player.position-Vector2(0,20)
	if origin.distance_to(target) < 34.0:
		return
	draw_line(origin,target,Color(Art.MINT,0.33),1.1,true)
	var packet := origin.lerp(target,fmod(signal_phase*1.4,1.0))
	draw_circle(packet,2.3,Art.MINT)
	Art.glow(self,packet,8,Art.MINT,0.45)

func _draw_spore_cloud(cloud: Dictionary) -> void:
	var center: Vector2 = cloud.pos
	var life: float = cloud.life
	var fade := clampf(life, 0, 1)
	for i in range(5, 0, -1):
		draw_circle(center, 75.0 * float(i) / 5.0, Color(0.36, 0.94, 0.25, 0.055 * fade))
	for i in 10:
		var a := TAU * i / 10.0 + life * 0.12
		draw_arc(center, 74, a, a + 0.39, 8, Color(0.73, 1, 0.42, 0.75 * fade), 1.7, true)
	for i in 36:
		var angle := i * 2.39996 + life * 0.32
		var distance := sqrt((i + 0.5) / 36.0) * 68.0
		var point := center + Vector2.from_angle(angle) * distance
		point.y -= 4.0 + sin(life * 3.0 + i) * 4.0
		var glow := (0.48 + 0.18 * sin(life * 4.0 + i)) * fade
		draw_circle(point, 2.4, Color(0.62, 1, 0.32, glow * 0.22))
		draw_circle(point, 1.1, Color(0.82, 1, 0.55, glow))

func _draw_corpse(p: Vector2, transmitting: bool, operative := false) -> void:
	var elite: bool = operative or p == ELITE_A or p == ELITE_B
	var frame: int = 1 if elite else (2 if p == LOG_A else 3)
	var angle: float = -PI/2 + (-0.25 if elite else 0.22)
	var tint := Color("d6d7d9") if transmitting else Color("838b99")
	Art.shadow(self,p+Vector2(0,5),31)
	draw_set_transform(p,angle,Vector2(0.87,1.0))
	Art.sprite(self,frame,Vector2.ZERO,69,tint)
	draw_set_transform(Vector2.ZERO)
	if not transmitting:
		return
	var light: Color = Art.MINT if elite else Art.GOLD
	var transmitter := p+Vector2(4,-12).rotated(angle)
	var strength: float = 0.5+0.5*cos(signal_phase*4.0)
	Art.glow(self,transmitter,23,light,0.36+0.38*strength)
	draw_circle(transmitter,3.5,Color("071423"))
	draw_circle(transmitter,2.2,light)
	draw_arc(transmitter,7+4*strength,0,TAU,24,Color(light,0.4+0.5*strength),1.4,true)

func _draw_weapon_cache(p: Vector2, supply_id: int) -> void:
	var weapon_id: String = "scattergun" if supply_id == 15 else "arc_repeater"
	var tint: Color = player.get_weapon_color(weapon_id)
	Art.shadow(self,p,23)
	Art.glow(self,p,34,tint,0.42)
	draw_circle(p,21,Color("071423"))
	draw_arc(p,22,0,TAU,40,tint,1.6,true)
	Art.weapon(self,weapon_id,p,39.0)
