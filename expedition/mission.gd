extends Node2D

const Art = preload("res://expedition/art.gd")
const Regions = preload("res://expedition/regions.gd")
const CREATURE = preload("res://expedition/creature.tscn")
const NAMES = ["YUN", "PARK", "HAN", "KIM", "LEE", "CHO"]
const RELAY = Vector2(-2300,-1810)
const LOG_A = Vector2(-2420,620)
const LOG_B = Vector2(1240,-1690)
const PROMPTS = {
	2:"조종사 진우와 대화", 3:"의무관 수아와 대화", 6:"정찰 드론 연결",
	7:"신호 중계기 접속", 12:"응급 키트 사용", 13:"소총 과충전", 14:"대표단 기록 복구", 30:"외교 예물 확인",31:"숨겨진 포털 조사"
}
enum State { BRIEFING, ACTIVE, PAUSED, KIA, COMPLETE, STORY, LANDING, GUIDE }
const SUPPLIES = {
	LOG_A:14, LOG_B:14, RELAY:7,
	Vector2(-126,-78):2, Vector2(1030,-1580):3, Vector2(124,76):6,
	Vector2(-385,194):12, Vector2(690,268):12, Vector2(-983,475):12,
	Vector2(367,-701):12, Vector2(-558,-355):12,
	Vector2(265,137):13, Vector2(-760,740):13, Vector2(860,-425):13,
	Vector2(-310,-750):13,
	Vector2(-2520,745):30, Vector2(-1520,515):13, Vector2(-2175,380):12,
	Vector2(-1140,-365):12, Vector2(-2830,-1540):13, Vector2(-2000,-1260):12,
	Vector2(1185,-880):12, Vector2(858,-1850):13, Vector2(-1050,-1480):13,
	Vector2(-350,1250):31
}
const STALKERS = [Vector2(310,65), Vector2(368,-205), Vector2(1170,740), Vector2(1350,-174)]
const CARRIERS = [Vector2(-337,30), Vector2(646,410), Vector2(1060,190)]
const SENTRIES = [
	Vector2(-820,190),Vector2(-1260,550),Vector2(-1770,220),Vector2(-2130,705),
	Vector2(-2480,330),Vector2(-2950,1020),Vector2(-1470,-310),Vector2(-3230,380),
	Vector2(-930,-827),Vector2(-1610,-1170),Vector2(-2260,-1520),Vector2(-2040,-1920),
	Vector2(-2660,-2040),Vector2(-3240,-1400),Vector2(-1560,-1800),Vector2(-2340,-840),
	Vector2(35,-740),Vector2(515,-795),Vector2(780,-1430),Vector2(1080,-1930),
	Vector2(1600,-1650),Vector2(1840,-760),Vector2(-400,-1410),Vector2(410,-2060)
]
const TRANSCRIPTS = {
	LOG_A:"비행 기록   /   항로 이탈 6분 전, 미지의 행성에서 우리 조난 신호가 먼저 왔다.",
	LOG_B:"의무 기록   /   대표단 생존 확인. 설원 중계기로 지구에 좌표를 보낼 수 있다."
}
var state := State.BRIEFING
var chapter := 0
var elapsed := 0.0
var guide_return := State.ACTIVE
var first_contact := true
const CHAPTER_LENGTH := 6.0
const LANDING_LENGTH := 4.3
var sites := SUPPLIES.duplicate()
var speaker := 0
var logs: Array[Vector2] = []
var nearest := Vector2.INF
var message := ""
var message_time := 0.0
var drone := false
var drone_pos := Vector2.ZERO
var pulse := 0.0
var burst_origin := Vector2.ZERO
var burst_cd := 0.0
var clouds: Array[Dictionary] = []
var death_fx: Array[Dictionary] = []
var storm_time := 0.0
var chess_board: Control
var waves := 0
var wave_time := 14.0
@onready var player = $Player

func _enter_tree() -> void:
	$Forest.clearings.assign(sites.keys())
	$Forest.clearings.append(Vector2.ZERO)

func _ready() -> void:
	player.died.connect(_fallen)
	chess_board=Control.new()
	chess_board.set_script(load("res://expedition/chess_soccer.gd"))
	$HUD.add_child(chess_board)
	chess_board.visible=false
	get_tree().paused = true

func callsign() -> String:
	return "%s  /  %03d" % [NAMES[(RunState.operative_number-1) % NAMES.size()],RunState.operative_number]

func objective() -> Vector2:
	if logs.size() == 2:
		return RELAY
	if LOG_A in logs or (LOG_B not in logs and player.position.distance_to(LOG_B) < player.position.distance_to(LOG_A)):
		return LOG_B
	return LOG_A

# The HUD runs while the scene tree is paused. Only it advances these cutscenes.
func advance_intro(skip_story := false) -> void:
	elapsed = 0
	match state:
		State.BRIEFING:
			state = State.STORY
			chapter = 0
		State.STORY:
			chapter += 1
			if skip_story or chapter >= 4:
				state = State.LANDING
				player.visible = false
		State.LANDING:
			_spawn()
			player.visible = true
			player.immunity = 1.2
			player.get_node("Camera2D").offset = Vector2.ZERO
			player.get_node("Camera2D").force_update_scroll()
			queue_redraw()
			guide_return = State.ACTIVE
			state = State.GUIDE

func tick_intro(delta: float) -> void:
	if state not in [State.STORY, State.LANDING]:
		return
	elapsed += delta
	if elapsed >= (CHAPTER_LENGTH if state == State.STORY else LANDING_LENGTH):
		advance_intro()

func toggle_guide() -> void:
	if state == State.GUIDE:
		first_contact = false
		state = guide_return
		get_tree().paused = state != State.ACTIVE
	elif state in [State.ACTIVE, State.PAUSED]:
		guide_return = state
		state = State.GUIDE
		get_tree().paused = true

func begin() -> void:
	if state == State.COMPLETE:
		RunState.operative_number = 1
		RunState.recovered_logs = 0
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	if state == State.BRIEFING:
		_spawn()
	state = State.ACTIVE
	get_tree().paused = false

func _spawn() -> void:
	for p in STALKERS + CARRIERS + SENTRIES:
		if not $Forest.blocked(p):
			_add_enemy(p, p in CARRIERS)

func _add_enemy(p: Vector2, carrier: bool) -> void:
	var enemy = CREATURE.instantiate()
	enemy.carrier = carrier and Regions.at(p) == Regions.FOREST
	enemy.position = p
	if enemy.carrier:
		enemy.max_health = 3
		enemy.move_speed = 48
		enemy.died.connect(_release_spores)
	enemy.died.connect(_death_effect)
	add_child(enemy)

func _death_effect(p: Vector2) -> void:
	death_fx.append({"pos":p,"time":0.42})
	queue_redraw()

func _release_spores(p: Vector2) -> void:
	clouds.append({"pos":p,"life":5.0,"tick":0.25})

func _fallen() -> void:
	state = State.KIA
	get_tree().paused = true

func redeploy() -> void:
	if state != State.KIA:
		return
	RunState.operative_number += 1
	for node in get_children():
		if node is EnemyBase or node is PulseProjectile:
			node.queue_free()
	clouds.clear()
	burst_cd = 0
	pulse = 0
	drone = false
	waves = 0
	wave_time = 14
	nearest = Vector2.INF
	message_time = 0
	sites = SUPPLIES.duplicate()
	for p in logs:
		sites.erase(p)
	player.reset_run()
	state = State.BRIEFING
	begin()

func _physics_process(delta: float) -> void:
	if state != State.ACTIVE:
		return
	storm_time = maxf(0,storm_time-delta)
	if Regions.at(player.position) == Regions.DESERT and storm_time <= 0:
		storm_time = 23.0
		message = "모래폭풍 접근   /   시야가 곧 흐려집니다"
		message_time = 2.5
	for fx in death_fx:
		fx.time -= delta
	if not death_fx.is_empty():
		death_fx = death_fx.filter(func(fx): return fx.time > 0)
		queue_redraw()
	queue_redraw()
	message_time -= delta
	pulse = maxf(0,pulse-delta)
	burst_cd = maxf(0,burst_cd-delta)
	if Input.is_action_just_pressed("gravity_burst") and burst_cd <= 0:
		burst_cd = 3.0
		pulse = 0.35
		burst_origin = player.position
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if player.position.distance_to(enemy.position) < 172:
				enemy.apply_knockback(player.position.direction_to(enemy.position),490.0)
	if drone:
		drone_pos = drone_pos.lerp(player.position+Vector2(-45,-47),minf(1,delta*5))
	nearest = Vector2.INF
	var best := 72.0
	for p: Vector2 in sites:
		var distance: float = p.distance_to(player.position)
		if distance < best:
			nearest = p
			best = distance
	if nearest != Vector2.INF and Input.is_action_just_pressed("interact"):
		_interact(nearest)
		if state != State.ACTIVE:
			return
	_update_clouds(delta)
	wave_time -= delta
	if wave_time < 0 and waves < 12:
		wave_time = 12
		waves += 1
		var angle := randf()*TAU
		for i in 2:
			var p: Vector2 = player.position + Vector2.from_angle(angle + i*0.65)*327
			if Regions.WORLD.grow(-50).has_point(p) and not $Forest.blocked(p):
				_add_enemy(p,i == 1 and waves%2 == 0)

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
	speaker = sites[p] if sites[p] in [2,3] else 0
	message_time = 4.5
	match sites[p]:
		2:
			message = "진우   /   서쪽 사막에 대표단 함선이 추락했어요. 비행 기록을 찾아 주세요."
			return
		3:
			player.heal(player.max_health)
			message = "수아   /   치료했어요. 피신한 대표단의 좌표는 근처 의무 기록에 있어요."
			return
		6:
			drone = true
			drone_pos = p
			message = "정찰 드론 연결   /   전술 지도에 주변 적의 위치를 표시합니다."
		7:
			if logs.size() == 2:
				state = State.COMPLETE
				get_tree().paused = true
			else:
				message = "중계기 잠김   /   두 개의 탐사 기록으로 주파수를 해독하세요."
			return
		31:
			get_tree().paused=true
			chess_board.start_game()
			chess_board.visible=true
			return
		12:
			if player.current_health >= player.max_health:
				message = "생체 신호 정상   /   부상 시 사용할 수 있습니다."
				return
			player.heal(3)
			message = "응급 처치 완료   /   생명력 최대 3칸 회복"
		13:
			player.boost = 18
			message = "펄스 소총 과충전   /   18초 동안 연사 속도 증가"
		30:
			message = "예물 보관함   /   금괴와 보석은 그대로다. 토머스 사절단의 봉인만 사라졌다."
			return
		14:
			logs.append(p)
			RunState.recovered_logs = logs.size()
			message = TRANSCRIPTS[p]
	sites.erase(p)
	nearest = Vector2.INF

func _draw() -> void:
	for fx in death_fx:
		var age: float = 1.0-fx.time/0.42
		var radius := 12+age*46
		draw_arc(fx.pos,radius,0,TAU,20,Color(Art.GOLD,1-age),2+3*(1-age))
		for i in 8:
			var d := Vector2.from_angle(i*TAU/8+age*1.3)*radius
			draw_circle(fx.pos+d,2.5*(1-age),Color(Art.MINT,1-age))
	if state not in [State.BRIEFING, State.STORY, State.LANDING]:
		Art.shadow(self,Vector2(0,-48),64)
		Art.sprite(self,29,Vector2(0,-102),143)
	for c in clouds:
		draw_circle(c.pos,75,Color("554dff8b"))
		draw_arc(c.pos,75,0,TAU,48,Color("baff73"),1.5)
		for i in 36:
			draw_circle(c.pos+Vector2.from_angle(i*2.4+c.life*0.2)*sqrt(i)*12,2,Color("baff73"))
	if pulse > 0:
		draw_arc(burst_origin,172*(1-pulse/0.35),0,TAU,64,Color(Art.MINT,pulse/0.35),5)
	for p: Vector2 in sites:
		var id: int = sites[p]
		if id==31 and player.position.distance_to(p)>190:continue
		if id==31:
			draw_arc(p,38+sin(Time.get_ticks_msec()*0.002)*5,0,TAU,32,Color("ce91ff",0.85),4)
			draw_arc(p,25,0,TAU,28,Art.MINT,2)
			continue
		var size := 43 if id >= 12 else 68
		if id == 7:
			size = 175
		elif id == 30:
			size = 76
		var color := Art.GOLD if id in [7,13,14,30] else Art.MINT
		Art.shadow(self,p,size*0.35)
		Art.glow(self,p,size*0.75,color,0.28)
		Art.sprite(self,id,p-Vector2(0,size*0.33),size)
		if id in [14,7,2,3,6,30]:
			var v := p-Vector2(0,size*0.9+8)
			draw_polyline(PackedVector2Array([v+Vector2(-5,-5),v,v+Vector2(5,-5)]),color,2)
	if drone:
		Art.sprite(self,6,drone_pos,39)
