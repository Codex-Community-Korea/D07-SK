extends RefCounted

const Art = preload("res://expedition/art.gd")
const SAMPLE_PERIOD := 0.1
const WINDOW := 5.0
var fallen: Array[Dictionary] = []
var buffer: Array[Dictionary] = []
var nearby: Dictionary = {}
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
		"task":game.task.label,"samples":buffer.duplicate(),"found":false,"announced":false})
	reset_track()

func tick(game, delta: float) -> void:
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
