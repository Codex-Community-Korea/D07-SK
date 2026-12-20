extends Node2D

const Art = preload("res://expedition/art.gd")
const Regions = preload("res://expedition/regions.gd")
const CREATURE = preload("res://expedition/creature.tscn")
const FIELD_EFFECT = preload("res://expedition/impact_effect.gd")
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
enum State { BRIEFING, ACTIVE, PAUSED, KIA, COMPLETE, STORY, LANDING, GUIDE, STAGE, MOD_SELECT }
enum Stage { SURVEY, FIRST_TRACE, TRIANGULATION, WRECK, ESCORT, SECOND_TRACE, POWER, RELAY_DEFENSE }

# Only the current step is active. Completed steps are checkpoints for the next operative.
const STAGES := [
	{
		"name":"착륙 신호", "region":Regions.FOREST,
		"brief":"착륙선 동쪽에서 정찰 드론을 연결해 첫 신호를 찾으세요.",
		"steps":[{"pos":SURVEY_SITE, "id":6, "label":"드론 연결"}]
	},
	{
		"name":"포자 속 신호", "region":Regions.FOREST,
		"brief":"조종사의 기록을 찾고 퇴로를 확보하세요. 남쪽에 산탄총이 있습니다.",
		"loot":{SCATTER_CACHE:15, ELITE_A:31},
		"steps":[
			{"pos":LOG_A, "id":14, "label":"조종사 시신 수색"},
			{"pos":Vector2(315,-180), "id":6, "label":"퇴로 확보", "waves":2}
		]
	},
	{
		"name":"사막 삼각 측량", "region":Regions.DESERT,
		"brief":"세 안테나를 켜고 원 안에서 모래전갈의 가시를 피하세요.",
		"loot":{Vector2(80,210):12},
		"steps":[
			{"pos":Vector2(-345,175), "id":7, "label":"서쪽 안테나", "hold":7.0},
			{"pos":Vector2(30,-205), "id":7, "label":"북쪽 안테나", "hold":7.0},
			{"pos":Vector2(365,135), "id":7, "label":"동쪽 안테나", "hold":7.0}
		]
	},
	{
		"name":"추락한 화물선", "region":Regions.DESERT,
		"brief":"서쪽에 아크 리피터가 있습니다. 화물칸을 열고 발신기를 찾으세요.",
		"loot":{ARC_CACHE:16, Vector2(205,140):12},
		"steps":[
			{"pos":Vector2(290,210), "id":30, "label":"화물칸 개방", "waves":3},
			{"pos":Vector2(-350,-180), "id":13, "label":"발신기 회수"},
			{"pos":Vector2(395,-125), "id":6, "label":"정글 신호 추적"}
		]
	},
	{
		"name":"밀림의 길잡이", "region":Regions.JUNGLE,
		"brief":"드론 주변의 원을 따라 이동하며 잎사마귀의 매복을 돌파하세요.",
		"loot":{ELITE_B:32, Vector2(270,80):12},
		"steps":[
			{"pos":Vector2(-390,165), "id":6, "label":"드론 호위",
			 "path":[Vector2(-390,-205),Vector2(60,-205),Vector2(60,190),Vector2(410,190),Vector2(410,-155)]}
		]
	},
	{
		"name":"야전 의무소", "region":Regions.JUNGLE,
		"brief":"의무관의 기록을 복구하고 매복을 뚫어 생존자의 좌표를 찾으세요.",
		"loot":{Vector2(-115,-190):12},
		"steps":[
			{"pos":LOG_B, "id":14, "label":"의무관 시신 수색"},
			{"pos":Vector2(310,-185), "id":6, "label":"매복 돌파", "waves":3},
			{"pos":Vector2(-345,-205), "id":7, "label":"구조 좌표 해독", "hold":12.0}
		]
	},
	{
		"name":"빙하 발전소", "region":Regions.ARCTIC,
		"brief":"두 전지를 하나씩 발전소로 운반하세요. 돌진은 옆으로 피하세요.",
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
		"brief":"중계기 원 안에서 36초간 신호를 전송하고 착륙선으로 탈출하세요.",
		"loot":{Vector2(195,95):12},
		"steps":[
			{"pos":RELAY, "id":7, "label":"중계기 가동", "hold":36.0},
			{"pos":Vector2(-390,190), "id":29, "label":"착륙선 탑승"}
		]
	}
]
const TRANSCRIPTS = {
	LOG_A:"비행 기록   /   추락 6분 전, 사막에서 우리 함선의 조난 신호가 먼저 왔다.",
	LOG_B:"의무 기록   /   생존자들은 설원으로 이동했다. 중계기 전력이 끊겼다."
}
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
const CHAPTER_LENGTH := 6.0
const LANDING_LENGTH := 4.3

var state := State.BRIEFING
var stage: int = Stage.SURVEY
var chapter := 0
var elapsed := 0.0
var guide_return := State.ACTIVE
var first_contact := true
var sites: Dictionary = {}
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
var step_index := 0
var task: Dictionary
var task_running := false
var hold_time := 0.0
var waypoint := 0
var waves := 0
var wave_size := 1
var play_time := 0.0
var wave_time := 0.0
var used_medkit := false
var recovered_elite_bodies: Array[int] = []
var pending_elite_id := 0
var mod_choice := 0
var signal_phase := 0.0
@onready var player = $Player

func _ready() -> void:
	player.died.connect(_fallen)
	_prepare_stage()
	get_tree().paused = true

func callsign() -> String:
	return "%s  /  %03d" % [NAMES[(RunState.operative_number-1) % NAMES.size()],RunState.operative_number]

func biome() -> int:
	return STAGES[stage].region

func objective() -> Vector2:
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

func action_prompt() -> String:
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
	var remaining := get_tree().get_node_count_in_group("enemies")
	return clampf((waves - float(remaining) / wave_size) / float(task.waves),0,1)

func task_status() -> String:
	if task.has("waves"):
		var remaining := get_tree().get_node_count_in_group("enemies")
		if remaining == 0 and waves < int(task.waves):
			return "다음 공격 준비   %d초" % ceili(maxf(0,wave_time))
		return "교전   %d / %d   ·   남은 적 %d" % [waves,task.waves,remaining]
	if not in_range():
		return "드론에 접근하세요" if task.has("path") else "원 안으로 돌아가세요"
	if task.has("path"):
		return "드론 호위   %d%%" % floori(task_progress() * 100.0)
	return "%s   %d초" % [task.label,ceili(float(task.hold)-hold_time)]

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
			player.visible = true
			player.immunity = 1.2
			player.get_node("Camera2D").offset = Vector2.ZERO
			player.get_node("Camera2D").force_update_scroll()
			queue_redraw()
			guide_return = State.STAGE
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
		_open_stage(Stage.SURVEY)
		return
	state = State.ACTIVE
	get_tree().paused = false

func _open_stage(next: int) -> void:
	if next != stage:
		step_index = 0
		used_medkit = false
	stage = next
	_clear_combat()
	player.reset_run()
	_prepare_stage()
	state = State.STAGE
	get_tree().paused = true
	queue_redraw()

func _prepare_stage() -> void:
	Regions.active_region = biome()
	nearest = Vector2.INF
	message_time = 0.0
	speaker = 0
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
	wave_time = 0.8
	player.get_node("Camera2D").force_update_scroll()

func _set_step(start := Vector2.ZERO) -> void:
	task = STAGES[stage].steps[step_index]
	task_running = false
	hold_time = 0.0
	waves = 0
	waypoint = 0
	nearest = Vector2.INF
	sites[task.pos] = task.id
	$Forest.trace(start,task.pos,task.id)
	queue_redraw()

func _finish_step() -> void:
	sites.erase(task.pos)
	if step_index + 1 < STAGES[stage].steps.size():
		step_index += 1
		_set_step(task.pos)
	elif stage + 1 < STAGES.size():
		_open_stage(stage + 1)
	else:
		task_running = false
		nearest = Vector2.INF
		state = State.COMPLETE
		get_tree().paused = true

func _clear_combat() -> void:
	for node in get_children():
		if node is EnemyBase or node is PulseProjectile or node.is_in_group("field_effects"):
			node.queue_free()
	clouds.clear()
	burst_cd = 0.0
	pulse = 0.0

func _start_wave() -> void:
	waves += 1
	var count := 3 if stage == Stage.FIRST_TRACE else 4
	var alive := get_tree().get_node_count_in_group("enemies")
	if alive < count:
		_spawn_pack(count-alive)
	wave_size = maxi(1,get_tree().get_node_count_in_group("enemies"))
	wave_time = 3.5

func _spawn_pack(count: int) -> void:
	var candidates: Array[Vector2] = []
	var enemies := get_tree().get_nodes_in_group("enemies")
	for point: Vector2 in ENTRY_POINTS:
		if point.distance_to(player.position) < 235 or $Forest.blocked(point):
			continue
		if enemies.any(func(enemy): return point.distance_to(enemy.position) < 55):
			continue
		candidates.append(point)
	# Keep attacks close enough for the existing chase logic, but vary their direction.
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(player.position) < b.distance_squared_to(player.position))
	candidates.resize(mini(candidates.size(), count + 1))
	candidates.shuffle()
	for i in mini(count, candidates.size()):
		_add_enemy(candidates[i], biome() == Regions.FOREST and i == 0)

func _add_enemy(p: Vector2, carrier: bool) -> void:
	var enemy = CREATURE.instantiate()
	enemy.carrier = carrier and biome() == Regions.FOREST
	enemy.position = p
	if enemy.carrier:
		enemy.max_health = 3
		enemy.move_speed = 48
		enemy.died.connect(_release_spores)
	enemy.impact_requested.connect(_on_creature_impact)
	enemy.died.connect(_on_creature_died.bind(biome(), enemy.carrier))
	add_child(enemy)
	enemy.awake = true

func _on_creature_impact(at: Vector2, region: int, carrier: bool) -> void:
	_spawn_field_effect(at, FIELD_EFFECT.HIT, region, carrier)

func _on_creature_died(at: Vector2, region: int, carrier: bool) -> void:
	_spawn_field_effect(at, FIELD_EFFECT.DEATH, region, carrier)

func _spawn_field_effect(at: Vector2, kind: int, region: int, carrier: bool) -> void:
	var effect = FIELD_EFFECT.new()
	effect.setup(kind, region, carrier)
	effect.position = to_local(at)
	call_deferred("add_child", effect)

func _release_spores(p: Vector2) -> void:
	clouds.append({"pos":p,"life":5.0,"tick":0.25})

func _fallen() -> void:
	state = State.KIA
	get_tree().paused = true

func redeploy() -> void:
	if state != State.KIA:
		return
	RunState.operative_number += 1
	_open_stage(stage)

func change_mod_weapon(slot: int) -> void:
	player.select_weapon(slot)

func move_mod_choice(direction: int) -> void:
	mod_choice = posmod(mod_choice + direction, MOD_IDS.size())

func choose_mod() -> void:
	var weapon_id: String = player.active_weapon_id
	player.apply_weapon_mod(weapon_id, MOD_IDS[mod_choice])
	recovered_elite_bodies.append(pending_elite_id)
	var body_pos: Vector2 = ELITE_A if pending_elite_id == 31 else ELITE_B
	sites.erase(body_pos)
	nearest = Vector2.INF
	message = "%s에 %s 장착" % [player.get_weapon_name(weapon_id),MOD_NAMES[mod_choice]]
	message_time = 3.0
	state = State.ACTIVE
	get_tree().paused = false

func _physics_process(delta: float) -> void:
	if state != State.ACTIVE:
		return
	queue_redraw()
	play_time += delta
	signal_phase += delta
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
	if drone and not (task_running and task.has("path")):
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
	if state == State.ACTIVE and stage != Stage.SURVEY:
		_update_task(delta)

func _update_task(delta: float) -> void:
	wave_time -= delta
	var active_enemies := get_tree().get_node_count_in_group("enemies")
	if task_running:
		if task.has("waves"):
			if active_enemies == 0:
				if waves >= int(task.waves):
					_finish_step()
				elif wave_time <= 0.0:
					_start_wave()
			return
		if task.has("hold") and in_range():
			hold_time += delta
			if hold_time >= float(task.hold):
				_finish_step()
				return
		if task.has("path") and in_range():
			var destination: Vector2 = task.path[waypoint]
			drone_pos = drone_pos.move_toward(destination, DRONE_SPEED * delta)
			if drone_pos == destination:
				waypoint += 1
				if waypoint == task.path.size():
					_finish_step()
					return
				$Forest.trace(drone_pos,task.path[waypoint],6)
	# Patrols give way to faster reinforcements during a scan or an escort.
	if wave_time <= 0.0:
		var limit := 5 if task_running else 3
		if active_enemies < limit:
			var pack := 3 if stage == Stage.RELAY_DEFENSE or biome() == Regions.FOREST else 2
			_spawn_pack(mini(pack,limit-active_enemies))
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
	speaker = 0
	nearest = Vector2.INF
	if p == task.pos:
		if stage == Stage.SURVEY:
			drone = true
		if stage == Stage.RELAY_DEFENSE and site_type == 7 and logs.size() < TRANSCRIPTS.size():
			message = "중계기 잠김   /   대표단 기록 두 개가 필요합니다."
			message_time = 3.0
			return
		if stage == Stage.POWER and site_type == 13:
			message = "전지 회수   /   드론과 함께 발전소로 복귀하세요."
			message_time = 3.0
			wave_time = 0.0
		if site_type == 14 and p not in logs:
			logs.append(p)
			RunState.recovered_logs = logs.size()
			speaker = 2 if p == LOG_A else 3
			message = TRANSCRIPTS[p]
			message_time = 5.0
		if task.has("waves") or task.has("hold") or task.has("path"):
			sites.erase(p)
			task_running = true
			wave_time = 0.0
			if task.has("path"):
				drone_pos = p
				$Forest.trace(p,task.path[0],6)
			elif task.has("waves"):
				_start_wave()
			return
		_finish_step()
		return
	message_time = 3.0
	match site_type:
		12:
			if player.current_health >= player.max_health:
				message = "부상 시 사용할 수 있습니다."
				return
			used_medkit = true
			player.heal(3)
			message = "응급 처치 완료   /   생명력 최대 3칸 회복"
		15:
			player.unlock_weapon("scattergun")
			message = "산탄총 확보   /   2번 키로 전환"
		16:
			player.unlock_weapon("arc_repeater")
			message = "아크 리피터 확보   /   3번 키로 전환"
		31, 32:
			pending_elite_id = site_type
			mod_choice = 0
			state = State.MOD_SELECT
			get_tree().paused = true
			return
	sites.erase(p)
	queue_redraw()

func _draw() -> void:
	if stage == Stage.SURVEY and state not in [State.BRIEFING, State.STORY, State.LANDING]:
		Art.shadow(self,Vector2(0,-48),64)
		Art.sprite(self,29,Vector2(0,-102),143)
	for c in clouds:
		_draw_spore_cloud(c)
	if pulse > 0:
		draw_arc(burst_origin,172*(1-pulse/0.35),0,TAU,64,Color(Art.MINT,pulse/0.35),5)
	if task_running:
		_draw_operation()
	for p: Vector2 in sites:
		var id: int = sites[p]
		var primary: bool = p == task.pos
		var color := Art.GOLD if primary else Art.MINT
		var size := 54
		if id == 7:
			size = 112
		elif id == 29:
			size = 143
		if id in [15,16]:
			_draw_weapon_cache(p,id)
		elif id in [14,31,32]:
			_draw_corpse(p,id != 14)
		else:
			Art.shadow(self,p,size*0.35)
			Art.glow(self,p,size*0.75,color,0.28)
			Art.sprite(self,id,p-Vector2(0,size*0.33),size)
		if primary:
			var ripple := fmod(signal_phase,1.6) / 1.6
			draw_arc(p,23+31*ripple,0,TAU,48,Color(color,0.85*(1-ripple)),2,true)
		var v := p-Vector2(0,size*0.9+8+sin(signal_phase*4)*3)
		draw_polyline(PackedVector2Array([v+Vector2(-5,-5),v,v+Vector2(5,-5)]),color,2)
	if drone and (not task.has("path") or task_running):
		Art.sprite(self,6,drone_pos,39)
		if carrying_cell():
			var cell := drone_pos + Vector2(0,18)
			draw_line(drone_pos,cell,Art.GOLD,2)
			Art.glow(self,cell,23,Art.GOLD,0.45)
			Art.sprite(self,13,cell,26)

func _draw_operation() -> void:
	if task.has("waves"):
		var target := objective()
		draw_arc(target,32,0,TAU,40,Color(Art.PINK,0.7),1.5,true)
		return
	var escort := task.has("path")
	var center: Vector2 = drone_pos if escort else task.pos
	var radius := ESCORT_RADIUS if escort else HOLD_RADIUS
	var tint := Art.MINT if in_range() else Art.GOLD
	draw_circle(center,radius,Color(tint,0.07))
	draw_arc(center,radius,0,TAU,96,Color(tint,0.6),2,true)
	for i in 24:
		var ray := Vector2.from_angle(i*TAU/24.0)
		draw_line(center+ray*(radius-8),center+ray*radius,tint,2,true)
	if not escort:
		Art.sprite(self,7,center-Vector2(0,38),112)
		var angle := -PI/2 + TAU*task_progress()
		draw_arc(center,radius-4,-PI/2,angle,96,tint,4,true)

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

func _draw_corpse(p: Vector2, is_elite: bool) -> void:
	var suit := Color("85979a") if is_elite else Color("b58a6c")
	var trim := Art.MINT if is_elite else Art.GOLD
	Art.shadow(self,p+Vector2(0,7),29)
	Art.glow(self,p+Vector2(-21,-12),20,trim,0.34)
	draw_set_transform(p, -0.24 if is_elite else 0.19, Vector2(1.0,0.72))
	draw_line(Vector2(2,3),Vector2(20,20),suit,10,true)
	draw_line(Vector2(17,15),Vector2(31,5),suit,6,true)
	draw_line(Vector2(16,16),Vector2(32,26),suit,6,true)
	draw_line(Vector2(-7,2),Vector2(-22,-12),suit,7,true)
	draw_line(Vector2(-5,5),Vector2(-17,22),suit,7,true)
	draw_rect(Rect2(-3,-4,25,19),suit)
	draw_circle(Vector2(-20,-10),11,Color("d1d9cf"))
	draw_rect(Rect2(-28,-13,13,6),trim)
	draw_line(Vector2(5,-2),Vector2(20,9),Color("263941"),3,true)
	draw_set_transform(Vector2.ZERO)
	draw_arc(p+Vector2(-20,-12),11+sin(signal_phase*3)*2.5,0,TAU,32,Color(trim,0.75),1.6,true)
	if is_elite:
		draw_line(p+Vector2(34,-3),p+Vector2(49,-21),Color("b8d0d3"),3,true)
		draw_circle(p+Vector2(49,-21),3,Art.GOLD)

func _draw_weapon_cache(p: Vector2, supply_id: int) -> void:
	var tint: Color = Art.GOLD if supply_id == 15 else Color("87aaff")
	Art.shadow(self,p,19)
	Art.glow(self,p,31,tint,0.34)
	draw_circle(p,14,Color("071423"))
	draw_arc(p,16,0,TAU,32,tint,2)
	if supply_id == 15:
		draw_line(p+Vector2(-9,-2),p+Vector2(9,-2),tint,4,true)
		draw_line(p+Vector2(0,1),p+Vector2(5,9),tint,3,true)
	else:
		draw_arc(p,8,0,TAU,24,tint,2)
		draw_line(p+Vector2(-10,0),p+Vector2(10,0),tint,3,true)
		draw_circle(p+Vector2(10,0),2,Color.WHITE)
