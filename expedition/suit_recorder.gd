extends RefCounted

const Art = preload("res://expedition/art.gd")
const SAMPLE_PERIOD := 0.1
const WINDOW := 5.0
var fallen: Array[Dictionary] = []
var buffer: Array[Dictionary] = []
var nearby: Dictionary = {}
var first_signal: Dictionary = {}
var next_call := 0.0
var call_index := 0
var last_call_stage := -1
var replay: Dictionary = {}
var cursor := 0.0
var next_sample := 0.0

func reset_track() -> void:
	buffer.clear()
	nearby = {}
	replay = {}
	next_sample = 0.0

func _sample(game) -> Dictionary:
	var suit = game.player
	return {"time":game.play_time,"pos":suit.position,"angle":suit.rotation,
		"weapon":suit.active_weapon_id,"hp":suit.current_health,"radio":game.radio.current}

func lost(game) -> void:
	buffer.append(_sample(game))
	while buffer.size() > 1 and game.play_time-buffer[0].time > WINDOW:
		buffer.pop_front()
	fallen.append({"stage":game.stage,"pos":game.player.position,"name":game.callsign(),
		"task":"포위 돌파" if game.incursion.active else game.task.label,
		"samples":buffer.duplicate(),"found":false,"announced":false})
	if game.incursion.active:
		first_signal = fallen.back()
	reset_track()

func handover(game) -> void:
	var body: Dictionary = fallen.back()
	if not first_signal.is_empty():
		game.sites.erase(game.task.pos)
		game.get_node("Forest").trace(game.player.position,first_signal.pos,14)
		body = first_signal
		body.announced = true
	var line := "아직 살아 있다. 내 신호를 따라와 줘."
	if body.name.ends_with("001"):
		line = "여기 윤이다. 아직 살아 있어. 내 신호를 따라와 줘."
	game.radio.replay_call(game.stage,body.name,line)
	last_call_stage = -1
	next_call = game.play_time+10.0
	call_index = 0

func _distress(game) -> void:
	if fallen.is_empty() or game.play_time < next_call or game.radio.remaining > 0.0 or not game.radio.pending.is_empty():
		return
	if game.stage == game.Stage.RELAY_DEFENSE and game.step_index > 0:
		return
	# Keep the pilot's exchange on the drone channel uninterrupted.
	if game.stage == game.Stage.ESCORT or last_call_stage == game.stage:
		return
	var body: Dictionary = fallen[call_index % fallen.size()]
	var line := "여기야. 아직 살아 있어. 들리면 대답해 줘."
	if not first_signal.is_empty():
		line = "왜 안 와? 여기야. 내 신호를 따라와."
	elif fallen.size() > 1:
		line = "동쪽으로 와. 다른 신호는 믿지 마." if call_index%2 == 0 else "아니, 서쪽이야. 이쪽으로 와 줘."
	elif game.stage == game.Stage.WRECK:
		line = "나도 그 신호 들었어. 화물칸을 열어 줘."
	elif game.stage == game.Stage.SECOND_TRACE:
		line = "수진아, 문 좀 열어 줘. 나야. 추워."
	elif game.stage == game.Stage.POWER:
		line = "눈 위에 발자국이 있습니다. 발전소에서 끊깁니다."
	elif game.stage == game.Stage.RELAY_DEFENSE:
		line = "나 먼저 탔어. 이제 한 사람만 더 데려오면 돼."
	game.radio.replay_call(game.stage,body.name,line)
	call_index += 1
	if not first_signal.is_empty():
		next_call = game.play_time+8.0
	elif fallen.size()>1 and call_index%2==1:
		next_call = game.play_time+7.0
	else:
		last_call_stage = game.stage
		next_call = game.play_time+28.0

func tick(game, delta: float) -> void:
	_distress(game)
	var time: float = game.play_time
	if time >= next_sample:
		next_sample = time + SAMPLE_PERIOD
		buffer.append(_sample(game))
		while time-buffer[0].time > WINDOW:
			buffer.pop_front()
	if not replay.is_empty():
		cursor += delta
		if cursor > replay.samples.back().time+0.6:
			replay = {}
	nearby = {}
	var closest := 72.0
	for body in fallen:
		if body.stage != game.stage or body.found:
			continue
		var distance: float = game.player.position.distance_to(body.pos)
		if distance < 165.0 and not body.announced and game.arrival_time > 0.5:
			game.radio.receive(game.stage,"드론","아군 신호입니다. …%s 대원입니다." % body.name,3.0)
			body.announced = true
		if body == first_signal and distance < 72.0:
			nearby = body
			break
		if distance < closest:
			closest = distance
			nearby = body

func recover(game) -> void:
	if nearby.is_empty() or nearby.found:
		return
	replay = nearby
	replay.found = true
	cursor = replay.samples[0].time
	game.player.parts += 1
	game.notify("유품 회수   /   부품 +1")
	var weapon: String = game.player.get_weapon_name(replay.samples.back().weapon)
	var line := "%s 중 신호 소실   /   %s   /   전투 기록 복원" % [replay.task,weapon]
	for sample in replay.samples:
		var packet: Dictionary = sample.radio
		if not packet.is_empty():
			game.radio.receive(game.stage,replay.name+"  /  마지막 교신",packet.source+"   ·   "+packet.line,4.0,false)
	game.radio.receive(game.stage,replay.name,line,3.5,false)
	if replay == first_signal:
		first_signal = {}
		call_index = 0
		game.sites[game.task.pos] = game.task.id
		game.get_node("Forest").trace(replay.pos,game.task.pos,game.task.id)
	game.radio.receive(game.stage,"헬멧 진단",replay.name+"   /   심박 없음. 송신기 파손. 전원 분리 완료.",3.8)
	game.radio.replay_call(game.stage,replay.name,"왜 그냥 지나쳐? 나 여기 있잖아.")
	next_call = game.play_time+20.0
	nearby = {}

func draw(game) -> void:
	for body in fallen:
		if body.stage != game.stage:
			continue
		var point: Vector2 = body.pos
		game._draw_corpse(point,false,true)
		if not body.found:
			var strength := 0.5+0.5*sin(game.signal_phase*4.0)
			Art.glow(game,point,26,Art.PINK,0.45*strength)
			game.draw_arc(point,15+strength*6,0,TAU,28,Color(Art.PINK,0.78),1.6,true)
			game.draw_circle(point,2.2,Art.PINK)
	if replay.is_empty():
		return
	var index := 0
	while index+1 < replay.samples.size() and replay.samples[index+1].time <= cursor:
		index += 1
	var sample: Dictionary = replay.samples[index]
	for i in range(maxi(1,index-11),index+1):
		game.draw_line(replay.samples[i-1].pos,replay.samples[i].pos,Color(Art.MINT,0.42),2,true)
	var side := -1.0 if cos(sample.angle)<0.0 else 1.0
	var tint := Color(0.42,1.45,1.5,0.55)
	var cell := Art.SUIT.get_height()
	game.draw_set_transform(sample.pos,0,Vector2(side,1))
	game.draw_texture_rect_region(Art.SUIT,Rect2(-39,-41,68,68),Rect2((index%2)*cell,0,cell,cell),tint)
	game.draw_set_transform(sample.pos+Art.GRIP,sample.angle,Vector2(1,side))
	game.draw_texture_rect(Art.WEAPONS[sample.weapon],Rect2(-14.4,-7.8,48,19.2),false,tint)
	game.draw_set_transform(Vector2.ZERO)
	Art.glow(game,sample.pos,31,Art.MINT,0.38)

func replay_label() -> String:
	var remaining: float = maxf(0.0,replay.samples.back().time-cursor)
	var hp: int = replay.samples[0].hp
	for sample in replay.samples:
		if sample.time > cursor:
			break
		hp = sample.hp
	return "%s    /    -%.1f s    /    HP %d" % [replay.name,remaining,hp]
