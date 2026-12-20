extends "res://expedition/opening.gd"

const Radio = preload("res://expedition/field_radio.gd")
const MAP_RECT := Rect2(560,111,312,218)
const JOURNAL := Rect2(650,367,222,43)
const PREVIOUS := Rect2(88,442,48,40)
const NEXT_PAGE := Rect2(231,442,48,40)
const PAGE_SIZE := 5
var reading := false
var page := 0

const Salvage = preload("res://expedition/salvage.gd")

func _process(delta: float) -> void:
	clock += delta
	game.tick_intro(delta)
	if game.state == game.State.LANDING:
		_pan_landing()
	queue_redraw()
	var mouse := get_local_mouse_position()
	var cursor := Input.CURSOR_ARROW
	match game.state:
		game.State.ACTIVE:
			cursor = Input.CURSOR_CROSS
		game.State.PAUSED:
			if _button_rect().has_point(mouse) or (not reading and (JOURNAL.has_point(mouse) or _weapon_at(mouse) >= 0)) or (reading and _over_arrows(mouse)):
				cursor = Input.CURSOR_POINTING_HAND
		game.State.TRANSIT:
			if (game.recording.active() and (NEXT.has_point(mouse) or SKIP.has_point(mouse))) or (game.stage == game.Stage.SURVEY and SKIP.has_point(mouse)):
				cursor = Input.CURSOR_POINTING_HAND
		game.State.MOD_SELECT:
			cursor = Input.CURSOR_POINTING_HAND if MOD_CHOICE_A.has_point(mouse) or MOD_CHOICE_B.has_point(mouse) or _weapon_at(mouse) >= 0 else Input.CURSOR_ARROW
		game.State.STORY, game.State.BRIEFING:
			if NEXT.has_point(mouse):
				cursor = Input.CURSOR_POINTING_HAND
		game.State.LANDING, game.State.KNOCK, game.State.DEPARTURE:
			if SKIP.has_point(mouse):
				cursor = Input.CURSOR_POINTING_HAND
		_:
			if _button_rect().has_point(mouse) or (game.state == game.State.COMPLETE and _over_arrows(mouse)):
				cursor = Input.CURSOR_POINTING_HAND
	Input.set_default_cursor_shape(cursor)

func _input(event: InputEvent) -> void:
	var click := event.is_action_pressed("fire")
	var escape := event.is_action_pressed("pause")
	var accept := event.is_action_pressed("ui_accept")
	var mouse: Vector2 = make_input_local(event).position if event is InputEventMouseButton else Vector2.INF
	var confirm := accept or (click and _button_rect().has_point(mouse))
	var next_page := click and NEXT.has_point(mouse)
	if event is InputEventKey:
		next_page = event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]
	elif accept:
		next_page = true
	match game.state:
		game.State.TITLE:
			if confirm:
				game.advance_intro()
		game.State.STORY, game.State.BRIEFING:
			if next_page:
				game.advance_intro()
		game.State.LANDING:
			if escape or accept or (click and SKIP.has_point(mouse)):
				game.advance_intro()
		game.State.KNOCK, game.State.DEPARTURE:
			if escape or (click and SKIP.has_point(mouse)):
				game.finish_scene()
		game.State.TRANSIT:
			if game.recording.active():
				var skip := escape or (click and SKIP.has_point(mouse))
				if next_page or skip:
					game.advance_recording(skip)
			elif escape or accept or (click and game.stage == game.Stage.SURVEY and SKIP.has_point(mouse)):
				game.arrive()
		game.State.MOD_SELECT:
			if escape:
				game.state = game.State.ACTIVE
				get_tree().paused = false
			elif event.is_action_pressed("weapon_slot_1"):
				game.change_mod_weapon(0)
			elif event.is_action_pressed("weapon_slot_2"):
				game.change_mod_weapon(1)
			elif event.is_action_pressed("weapon_slot_3"):
				game.change_mod_weapon(2)
			elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_LEFT:
				game.move_mod_choice(-1)
			elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_RIGHT:
				game.move_mod_choice(1)
			elif click and _weapon_at(mouse) >= 0:
				game.change_mod_weapon(_weapon_at(mouse))
			elif click and MOD_CHOICE_A.has_point(mouse):
				game.mod_choice = 0
				game.choose_mod()
			elif click and MOD_CHOICE_B.has_point(mouse):
				game.mod_choice = 1
				game.choose_mod()
			elif accept:
				game.choose_mod()
		game.State.ACTIVE:
			if not escape:
				return
			reading = false
			page = 0
			game.state = game.State.PAUSED
			get_tree().paused = true
		game.State.PAUSED:
			var journal_key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_J
			if reading:
				if escape or confirm or journal_key:
					reading = false
					page = 0
				else:
					_flip(event,mouse,click,game.radio.history.size())
			elif journal_key or (click and JOURNAL.has_point(mouse)):
				reading = true
				page = 0
			elif escape or confirm:
				game.begin()
			elif click:
				var slot: int = _weapon_at(mouse)
				if slot >= 0:
					var id: String = game.player.get_weapon_id_for_slot(slot)
					if _upgrade_rect(slot).has_point(mouse):
						game.player.upgrade_weapon(id)
					else:
						game.player.select_weapon(slot)
			elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_U:
				game.player.upgrade_weapon(game.player.active_weapon_id)
			else:
				for i: int in game.player.get_weapon_slot_count():
					if event.is_action_pressed("weapon_slot_%d" % (i+1)):
						game.player.select_weapon(i)
		game.State.KIA:
			if confirm or event.is_action_pressed("redeploy"):
				game.redeploy()
		game.State.COMPLETE:
			_flip(event,mouse,click,game.recorder.fallen.size()+1)
			if confirm:
				game.begin()
				return
	if click and is_instance_valid(game.player):
		game.player.ui_click = true
	get_viewport().set_input_as_handled()

func _draw() -> void:
	match game.state:
		game.State.TITLE:
			_title()
		game.State.STORY:
			_story()
		game.State.BRIEFING:
			_briefing()
		game.State.LANDING:
			_landing()
		game.State.TRANSIT:
			if game.recording.active():
				game.recording.draw(self)
			else:
				_crossing()
		game.State.ACTIVE:
			_hud()
		game.State.MOD_SELECT:
			_mod_select()
		game.State.KNOCK:
			_knock()
		game.State.DEPARTURE:
			_departure()
		game.State.COMPLETE:
			_roster()
		game.State.PAUSED:
			if reading:
				_journal()
			else:
				_field_report()
		_:
			_report()

func _title() -> void:
	draw_texture_rect(KEY_ART,SCREEN,false)
	for i in 24:
		var p := Vector2(410+fmod(53*i+clock*3,550),540-fmod(i*79+clock*7,350))
		draw_circle(p,1.25,Color(Art.MINT,0.38+sin(clock*1.2+i)*0.32))
	# A faint pulse marks the mast in the illustration.
	draw_arc(Vector2(588,80),fmod(clock*16,40),0,TAU,56,Color(Art.GOLD,0.58*(1-fmod(clock,2.5)/2.5)),1,true)
	for i in 9:
		var h := 2 + (15-absi(4-i)*3)*absf(sin(clock*2.5+i*2.1))
		draw_rect(Rect2(60+i*4,80-h/2,2,h),Art.MINT)
	_label(Vector2(108,85),"FEDERATION    /    SEARCH & RESCUE",13,Art.MINT)
	_label(Vector2(54,172),"LOST",96)
	_label(Vector2(54,247),"SIGNAL",96)
	draw_rect(Rect2(60,268,38,3),Art.GOLD)
	_label(Vector2(60,309),"토머스행 지구 대표단의 통신이 끊겼다.",17,PAPER,KOREAN)
	_label(Vector2(60,336),"마지막 신호를 추적하고 생존자를 구출하라.",15,DIM,KOREAN)
	_button("작전 시작","ENTER")
	_label(Vector2(60,493),"01    /    FIRST CONTACT",13,DIM)
	draw_line(Vector2(217,488),Vector2(270,488),LINE,1)
	_label(Vector2(286,493),"첫 교신",13,DIM,KOREAN)

func _hud() -> void:
	_weather(game.biome())
	_vitals()
	_weapon_hud()
	_signal()
	_caption()
	if game.arrival_time < game.SECTOR_FADE and game.stage != game.Stage.SURVEY:
		draw_rect(SCREEN,Color(INK,1.0-smoothstep(0.0,game.SECTOR_FADE,game.arrival_time)))

func _vitals() -> void:
	var player = game.player
	var hp: int = player.current_health
	var tint: Color = Art.MINT if hp > 2 else Art.PINK
	if player._hit_flash > 0:
		draw_rect(SCREEN,Color(Art.PINK,player._hit_flash))
	# Keep the suit readout legible against snow without a panel.
	var origin := Vector2(30,32)
	var beat: float = 0.7 + 0.3*sin(clock*6.0) if hp <= 2 else 1.0
	for axis: Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
		draw_line(origin-axis*6,origin+axis*6,INK,6)
	for axis: Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
		draw_line(origin-axis*6,origin+axis*6,Color(tint,beat),3)
	for i: int in player.max_health:
		var tick := Rect2(45+i*19,29,16,6)
		draw_rect(tick.grow(1.5),Color(INK,0.85))
		draw_rect(tick,Color(tint,beat) if i < hp else LINE)
	var start: float = 45.0 + 19.0*player.max_health
	if player._dash_cooldown > 0.0:
		_charge(Vector2(start+12,32),1.0-player._dash_cooldown/player.DASH_COOLDOWN,true)
	if game.burst_cd > 0.0:
		_charge(Vector2(start+39,32),1.0-game.burst_cd/game.BURST_COOLDOWN,false)
	if player.shields > 0:
		Salvage.draw_icon(self,Vector2(34,60),Salvage.Kind.SHIELD)
		_small_number(Vector2(50,65),str(player.shields))
	if player.boost > 0.0:
		Salvage.draw_icon(self,Vector2(88,60),Salvage.Kind.BOOST)
		_small_number(Vector2(104,65),"%ds" % ceili(player.boost))

func _small_number(at: Vector2, value: String) -> void:
	draw_string_outline(FACE,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,14,4,INK)
	_label(at,value,14)

func _weapon_hud() -> void:
	var player = game.player
	var id: String = player.active_weapon_id
	var accent: Color = player.get_weapon_color(id)
	# Leave room for the relay and the player's head at the upper camera limit.
	var view: Transform2D = game.get_canvas_transform()
	var corner := Rect2(705,0,255,110)
	if corner.has_point(view*player.position) or (not game.task.has("waves") and corner.has_point(view*game.task.pos)):
		draw_set_transform(Vector2(-713,64))
	var mod_name: String = player.get_weapon_mod_name(id)
	var cost: int = player.upgrade_cost(id)
	var ready: bool = cost > 0 and player.parts >= cost
	draw_rect(Rect2(733,14,207,49),Color(INK,0.82))
	draw_rect(Rect2(937,14,3,49),accent)
	Art.weapon(self,id,Vector2(775,39),67)
	_label(Vector2(818,34),player.get_weapon_name(id),14,accent)
	_label(Vector2(818,53),"LV %d   %s" % [player.weapon_level(id),mod_name],12,PAPER)
	var gold: Color = Art.GOLD if ready else DIM
	_part_cost(Vector2(896,48),player.parts,gold)
	if game.gear_time > 0.0:
		_subtitle(Vector2(837,85),game.gear_notice,14,Color(Art.MINT,smoothstep(0.0,0.4,game.gear_time)))
	elif game.salvage.notice_time > 0.0:
		var notice: String = game.salvage.notice
		if ready and game.salvage.notice_color == Art.GOLD:
			notice += "   /   ESC  무기 강화"
		var alpha: float = smoothstep(0.0,0.35,game.salvage.notice_time)
		_subtitle(Vector2(837,85),notice,14,Color(game.salvage.notice_color,alpha))
	draw_set_transform(Vector2.ZERO)

func _part_cost(at: Vector2, count: int, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2(0,-6),at+Vector2(5,0),at+Vector2(0,6),at+Vector2(-5,0)]),color)
	_label(at+Vector2(10,5),str(count),13,color)

func _charge(at: Vector2, fraction: float, dash: bool) -> void:
	draw_circle(at,10,Color(INK,0.85))
	draw_arc(at,9,-PI/2,-PI/2+TAU*fraction,32,Art.MINT,1.6,true)
	if dash:
		draw_polyline(PackedVector2Array([at+Vector2(-2,-4),at+Vector2(2,0),at+Vector2(-2,4)]),PAPER,1.5,true)
	else:
		draw_arc(at,3.5,0,TAU,16,PAPER,1.5,true)

func _signal() -> void:
	var view: Transform2D = game.get_canvas_transform()
	var point: Vector2 = view * game.objective()
	var waves: bool = game.task_running and game.task.has("waves")
	var between_waves: bool = waves and get_tree().get_node_count_in_group("enemies") == 0
	if not between_waves and not SCREEN.grow(-12).has_point(point):
		var dir: Vector2 = point-SCREEN.get_center()
		var tip: Vector2 = SCREEN.get_center()+dir/maxf(absf(dir.x)/462.0,absf(dir.y)/255.0)
		draw_set_transform(tip,dir.angle())
		var mark := PackedVector2Array([Vector2(-6,-6),Vector2(0,0),Vector2(-6,6)])
		draw_polyline(mark,Color(INK,0.85),5,true)
		draw_polyline(mark,Art.PINK if waves else Art.GOLD,2.5,true)
		draw_set_transform(Vector2.ZERO)
	if game.task_running:
		var status: String = game.task_status()
		var tint: Color = Art.MINT if waves or game.in_range() else Art.GOLD
		if not status.is_empty():
			_subtitle(Vector2(480,49),status,15,Art.PINK if game.incursion.active else tint)
	elif not game.recorder.first_signal.is_empty() and game.recorder.nearby.is_empty():
		_subtitle(Vector2(480,49),game.recorder.first_signal.name+"   /   구조 요청",15,Art.PINK)
	for body in game.recorder.fallen:
		if body.stage == game.stage and not body.found and body != game.recorder.nearby:
			var label_pos: Vector2 = view*body.pos-Vector2(0,30)
			if label_pos.y>94.0 and label_pos.y<438.0:
				_subtitle(label_pos,body.name,12,Art.PINK)
	if not game.recorder.replay.is_empty():
		_subtitle(Vector2(480,79),game.recorder.replay_label(),14,Art.MINT)
	var recovery: bool = game.can_recover()
	if recovery or game.nearest != Vector2.INF:
		var site: Vector2 = view * (game.recorder.nearby.pos if recovery else game.nearest)
		var suit: Vector2 = view * game.player.position
		var y: float = minf(site.y-72.0,suit.y-58.0)
		if y < 82.0 or (not recovery and game.sites.get(game.nearest) in [7,29,33] and maxf(site.y,suit.y) < 380.0):
			y = maxf(site.y,suit.y)+53.0
		var at := Vector2(clampf(site.x,111.0,849.0),roundf(minf(y,444.0)))
		var prompt: String = game.action_prompt()
		var width: float = KOREAN.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		var left: float = roundf(at.x-width*0.5-16.0)
		var accent: Color = Art.PINK if recovery else (Art.GOLD if game.nearest == game.task.pos else Art.MINT)
		draw_rect(Rect2(left-3,at.y-14,width+40,28),Color(INK,0.86))
		draw_rect(Rect2(left,at.y-11,22,22),accent)
		_label(Vector2(left+11,at.y+5),"E",14,INK,FACE,true)
		_label(Vector2(left+29,at.y+5),prompt,14,PAPER,KOREAN)

func _subtitle(at: Vector2, value: String, size_px: int, tint: Color) -> void:
	at.x -= roundf(KOREAN.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x*0.5)
	_caption_line(at,value,size_px,tint)

func _caption_line(at: Vector2, value: String, size_px: int, tint: Color) -> void:
	draw_string_outline(KOREAN,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,5,Color(INK,0.9*tint.a))
	_label(at,value,size_px,tint,KOREAN)

func _caption() -> void:
	var channel = game.radio
	if channel.current.is_empty():
		return
	var packet: Dictionary = channel.current
	var age: float = packet.seconds-channel.remaining
	var alpha := smoothstep(0.0,0.18,age)*smoothstep(0.0,0.32,channel.remaining)
	var accent: Color = Art.MINT if packet.source in ["드론","관제소"] else Art.GOLD
	var source: String = packet.source
	if game.arrival_time < 4.0 and packet.stage == game.stage:
		source = "%02d   /   %s     ·     %s" % [game.stage+1,game.STAGES[game.stage].name,source]
	if packet.cue in [Radio.Cue.PILOT,Radio.Cue.MEDIC,Radio.Cue.ECHO,Radio.Cue.DISTRESS]:
		_recording(packet,age,alpha)
		return
	if packet.cue == Radio.Cue.SPOOF and (age < 0.48 or (age>1.49 and age<1.75)):
		for i in 3:
			var x := 425.0+sin(age*58+i)*7.0
			draw_line(Vector2(x,465+4*i),Vector2(x+13,465+4*i),Color(Art.PINK,alpha),1.4)
	_subtitle(Vector2(480,475),source,14,Color(accent,alpha))
	_subtitle(Vector2(480,503),packet.line,17,Color(PAPER,alpha))

# Only the intercepted portrait breaks up. Keep the words legible while moving.
func _recording(packet: Dictionary, age: float, alpha: float) -> void:
	var echo: bool = packet.cue in [Radio.Cue.ECHO,Radio.Cue.DISTRESS]
	var cell := 2 if packet.cue == Radio.Cue.MEDIC else 1
	if packet.cue == Radio.Cue.DISTRESS:
		cell = 0
	var tint := Art.GOLD if cell == 1 else Art.MINT
	var width := KOREAN.get_string_size(packet.line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	var left := roundf(480.0-width*0.5+38.0)
	var center := Vector2(left-46,486)
	var dropout := echo and (age<0.48 or (age>1.49 and age<1.75) or (age>2.75 and age<2.98))
	var accent := Color(Art.PINK if echo else tint,alpha)
	draw_circle(center,32,Color(INK,alpha*0.86))
	_portrait(center,cell,27.0,Color(1,0.94 if echo else 1.0,1,alpha*(0.54 if dropout else 1.0)))
	if dropout:
		var frame := floori(age*20)
		for i in 3:
			var y := (i*13+frame*7)%39-19
			var shift := -6 if (frame+i)%2 else 6
			var band := Rect2(center+Vector2(-19+shift,y),Vector2(38,4))
			var size := CREW.get_size()
			var src := Rect2(Vector2((cell+0.5-19.0/55.0)*size.x/3.0,(0.5+y/55.0)*size.y),Vector2(38*size.x/165.0,4*size.y/55.0))
			draw_texture_rect_region(CREW,band,src,Color(1,0.68,0.75,alpha))
	draw_arc(center,29,-PI/2,TAU-PI/2,52,Color(accent,0.4*alpha),1.0,true)
	if age > 0.01:
		draw_arc(center,29,-PI/2,-PI/2+TAU*age/packet.seconds,52,accent,2.0,true)
	for i in 9:
		var x := left+2+i*3
		var height := 1.0+absf(sin(i*1.7+age*8.0))*5.0
		draw_line(Vector2(x,470-height),Vector2(x,470+height),accent,1.5)
	_caption_line(Vector2(left+35,475),packet.source,14,accent)
	_caption_line(Vector2(left,503),packet.line,17,Color(PAPER,alpha))

func _rescue_focus() -> String:
	if not game.recorder.first_signal.is_empty():
		return "아군 구조 신호 추적"
	if game.shelter.answered or game.shelter.decoy:
		return "류서린과 함께 귀환"
	match game.stage:
		game.Stage.TRIANGULATION:
			return "안테나 세 곳의 수신 시각으로 조난 신호 발신지 추적"
		game.Stage.WRECK:
			return "발신기에서 조종사의 마지막 교신 상대 확인"
		game.Stage.ESCORT:
			return "슈트와 드론을 연결해 수진이 남긴 표식을 따라 의무소 찾기"
		game.Stage.SECOND_TRACE:
			return "의무관의 녹음기에서 서린이 간 대피소의 좌표 복원"
		game.Stage.POWER:
			return "전지 두 개로 대피소 열선과 통신탑에 전력 공급"
		game.Stage.RELAY_DEFENSE:
			if game.step_index == 0:
				return "슈트와 통신탑을 연결해 착륙선을 대피소로 유도"
			return "설원으로 이동한 생존자 구조"
	if game.LOG_A in game.logs:
		return "조종사의 신호를 따라 대표단 추적"
	return "실종된 지구 대표단 수색"

func _field_report() -> void:
	draw_rect(SCREEN,Color(INK,0.93))
	var current: Dictionary = game.STAGES[game.stage]
	var tint: Color = Regions.COLORS[game.biome()]
	var seconds: int = floori(game.play_time)
	_label(Vector2(88,65),"FIELD   /   "+game.callsign(),14,Art.MINT)
	_label(Vector2(480,65),_rescue_focus(),15,Art.MINT,KOREAN,true)
	_label(Vector2(792,65),"%02d : %02d" % [floori(seconds/60.0),seconds%60],16,DIM)
	draw_line(Vector2(88,78),Vector2(872,78),LINE)
	_label(Vector2(88,110),"%02d / %02d     %s" % [game.stage+1,game.STAGES.size(),Regions.NAMES[game.biome()]],13,tint,KOREAN)
	_label(Vector2(86,146),current.name,24,PAPER,KOREAN)
	var goal: String = game.task_status() if game.task_running else game.task.label
	if not game.recorder.first_signal.is_empty():
		goal = game.recorder.first_signal.name+"  /  구조 요청"
	elif game.incursion.active and goal.is_empty():
		goal = "조종사 기록 복원 중"
	_label(Vector2(88,170),"%d / %d     %s" % [game.step_index+1,current.steps.size(),goal],14,Art.GOLD,KOREAN)
	_label(Vector2(88,203),"장비  /  무기 강화",14,DIM,KOREAN)
	Salvage.draw_icon(self,Vector2(447,198),Salvage.Kind.PART)
	_label(Vector2(464,203),"부품  %d" % game.player.parts,14,Art.GOLD,KOREAN)
	for slot: int in game.player.get_weapon_slot_count():
		var weapon_id: String = game.player.get_weapon_id_for_slot(slot)
		if game.player.owns_weapon(weapon_id):
			_weapon_row(slot,weapon_id)
	_map()
	draw_line(Vector2(88,355),Vector2(872,355),LINE)
	_label(Vector2(88,389),"대표단 기록     %d / %d" % [game.logs.size(),game.TRANSCRIPTS.size()],14,Art.MINT,KOREAN)
	for i: int in game.logs.size():
		_label(Vector2(88,421+30*i),game.TRANSCRIPTS[game.logs[i]],14,PAPER,KOREAN)
	draw_rect(JOURNAL,Color(Art.MINT,0.16 if JOURNAL.has_point(get_local_mouse_position()) else 0.05))
	draw_rect(JOURNAL,LINE,false)
	_label(Vector2(670,395),"교신 기록   %02d" % game.radio.history.size(),15,PAPER,KOREAN)
	_label(Vector2(837,395),"J",14,Art.MINT)
	_button("작전 복귀","ESC")

func _row_rect(slot: int) -> Rect2:
	return Rect2(88,214+slot*45,442,42)

func _upgrade_rect(slot: int) -> Rect2:
	return Rect2(423,219+slot*45,100,32)

func _weapon_at(mouse: Vector2) -> int:
	for slot: int in game.player.get_weapon_slot_count():
		var rect := _row_rect(slot)
		if game.state == game.State.MOD_SELECT:
			rect = Rect2(201+slot*190,185,168,86)
		if rect.has_point(mouse) and game.player.owns_weapon(game.player.get_weapon_id_for_slot(slot)):
			return slot
	return -1

func _weapon_row(slot: int, id: String) -> void:
	var player = game.player
	var selected: bool = id == player.active_weapon_id
	var accent: Color = player.get_weapon_color(id)
	var row := _row_rect(slot)
	var area := _upgrade_rect(slot)
	var mouse := get_local_mouse_position()
	var p := row.position
	var cost: int = player.upgrade_cost(id)
	var ready: bool = cost > 0 and player.parts >= cost
	draw_rect(row,Color(accent,0.14 if selected or row.has_point(mouse) else 0.04))
	if selected:
		draw_rect(Rect2(p,Vector2(3,42)),accent)
	_label(p+Vector2(11,26),str(slot+1),13,DIM)
	Art.weapon(self,id,p+Vector2(58,21),60)
	_label(p+Vector2(99,17),player.get_weapon_name(id),14,accent if selected else PAPER)
	_label(p+Vector2(222,17),"LV %d   %s" % [player.weapon_level(id),player.get_weapon_mod_name(id)],12,accent)
	var info: String = player.upgrade_effect(id)
	_label(p+Vector2(99,34),info if cost == 0 else "다음   "+info,12,DIM,KOREAN)
	var color: Color = Art.GOLD if ready else LINE
	draw_rect(area,Color(color,0.3 if ready and area.has_point(mouse) else 0.10))
	draw_rect(area,Color(color,0.78),false)
	if cost == 0:
		_label(area.get_center()+Vector2(0,5),"MAX",13,accent,FACE,true)
		return
	var ink: Color = Art.GOLD if ready else DIM
	_label(area.position+Vector2(10,21),"강화",13,ink,KOREAN)
	_part_cost(area.position+Vector2(49,16),cost,ink)
	if ready and selected:
		_label(area.position+Vector2(82,21),"U",12,Art.GOLD)

func _map_point(p: Vector2) -> Vector2:
	return MAP_RECT.get_center() + p / Regions.SPAN * Vector2(142,94)

func _map() -> void:
	var center := MAP_RECT.get_center()
	var tint: Color = Regions.COLORS[game.biome()]
	draw_rect(MAP_RECT,Color(tint,0.08))
	draw_rect(MAP_RECT,Color(tint,0.38),false)
	for i in range(-2,3):
		draw_line(center+Vector2(52*i,-109),center+Vector2(52*i,109),Color(LINE,0.45))
		draw_line(center+Vector2(-156,36*i),center+Vector2(156,36*i),Color(LINE,0.45))
	for p: Vector2 in game.sites:
		if p == game.task.pos or game.sites[p] == 33:
			continue
		var marker := _map_point(p)
		var id: int = game.sites[p]
		if id == 12:
			draw_line(marker-Vector2(3,0),marker+Vector2(3,0),Art.MINT,2)
			draw_line(marker-Vector2(0,3),marker+Vector2(0,3),Art.MINT,2)
		else:
			draw_rect(Rect2(marker-Vector2(3,3),Vector2(6,6)),Art.MINT,id in [15,16])
	for body in game.recorder.fallen:
		if body.stage == game.stage and not body.found:
			var mark := _map_point(body.pos)
			for axis in [Vector2(3,3),Vector2(-3,3)]:
				draw_line(mark-axis,mark+axis,Art.PINK,1.8)
	if game.shelter.answered or game.shelter.decoy:
		draw_circle(_map_point(game.shelter.guest),3.0,PAPER)
	if game.drone:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			draw_circle(_map_point(enemy.position),2.2,Art.PINK)
	var goal := _map_point(game.objective())
	var you := _map_point(game.player.position)
	if game.task_running and not game.task.has("waves"):
		var radius: float = game.ESCORT_RADIUS if game.task.has("path") else game.HOLD_RADIUS
		draw_arc(goal,radius*142.0/Regions.SPAN.x,0,TAU,32,Art.GOLD,1,true)
	draw_line(you,goal,Color(Art.GOLD,0.58),1,true)
	draw_set_transform(goal,PI/4)
	draw_rect(Rect2(-3,-3,6,6),Art.GOLD)
	draw_set_transform(Vector2.ZERO)
	draw_circle(you,3.5,Art.MINT)
	draw_arc(you,6+sin(clock*3),0,TAU,24,Art.MINT,1,true)

func _mod_select() -> void:
	draw_rect(SCREEN,Color(INK,0.86))
	_plate(Rect2(150,72,660,394),Art.GOLD)
	var entry: Array = game.ELITE_LOGS[game.pending_elite_id]
	_label(Vector2(190,111),entry[0]+"     /     무기 개조",16,Art.GOLD,KOREAN)
	_label(Vector2(190,150),entry[1],15,PAPER,KOREAN)
	for slot: int in game.player.get_weapon_slot_count():
		var weapon_id: String = game.player.get_weapon_id_for_slot(slot)
		var owns: bool = game.player.owns_weapon(weapon_id)
		if not owns:
			continue
		var selected: bool = game.player.active_weapon_id == weapon_id
		var tint: Color = Art.MINT if selected else PAPER
		var label := "%d  %s" % [slot+1,game.player.get_weapon_name(weapon_id)]
		Art.weapon(self,weapon_id,Vector2(285+slot*190,215),94)
		_label(Vector2(285+slot*190,261),label,14,tint,FACE,true)
	for index in 2:
		var rect: Rect2 = MOD_CHOICE_A if index == 0 else MOD_CHOICE_B
		var accent: Color = Art.GOLD if index == game.mod_choice else Art.MINT
		_plate(rect,accent)
		_label(rect.position+Vector2(17,30),game.MOD_NAMES[index],16,accent,KOREAN)
		_label(rect.position+Vector2(17,60),game.MOD_DESCRIPTIONS[index],12,PAPER,KOREAN)
	_label(Vector2(695,435),"ENTER 장착   /   ESC 취소",12,Art.GOLD,KOREAN,true)

func _report() -> void:
	draw_rect(SCREEN,Color(INK,0.9))
	var info: String = game.recorder.fallen.back().task+" 도중 교신 두절   /   현장에 대원의 기록이 남았습니다."
	var tint := Art.PINK
	_label(Vector2(480,167),"FEDERATION    /    "+game.callsign(),16,tint,FACE,true)
	_label(Vector2(480,229),"SIGNAL LOST",52,PAPER,FACE,true)
	_label(Vector2(480,270),info,16,PAPER,KOREAN,true)
	var seconds := floori(game.play_time)
	var stats := "FIELD LOGS    %d / %d      /      TIME    %02d:%02d" % [
		game.logs.size(),game.TRANSCRIPTS.size(),floori(seconds / 60.0),seconds % 60]
	_label(Vector2(480,300),stats,14,tint,FACE,true)
	_button("다음 대원 투입","R")

func _over_arrows(mouse: Vector2) -> bool:
	return PREVIOUS.has_point(mouse) or NEXT_PAGE.has_point(mouse)

func _flip(event: InputEvent, mouse: Vector2, click: bool, count: int) -> void:
	var last := maxi(0,ceili(float(count)/PAGE_SIZE)-1)
	if event.is_action_pressed("ui_left") or (click and PREVIOUS.has_point(mouse)):
		page = maxi(0,page-1)
	elif event.is_action_pressed("ui_right") or (click and NEXT_PAGE.has_point(mouse)):
		page = mini(last,page+1)

func _pages(count: int) -> void:
	var total := ceili(float(count)/PAGE_SIZE)
	if total <= 1:
		return
	for rect: Rect2 in [PREVIOUS,NEXT_PAGE]:
		var active := page>0 if rect==PREVIOUS else page+1<total
		var tint := Art.MINT if active else LINE
		draw_rect(rect,Color(tint,0.17 if rect.has_point(get_local_mouse_position()) else 0.04))
		draw_rect(rect,tint,false)
		_label(rect.get_center()+Vector2(0,6),"<" if rect==PREVIOUS else ">",18,tint,FACE,true)
	_label(Vector2(183,467),"%d / %d" % [page+1,total],15,PAPER,FACE,true)

func _journal() -> void:
	draw_rect(SCREEN,Color(INK,0.96))
	_label(Vector2(88,67),"교신 기록",26,PAPER,KOREAN)
	_label(Vector2(741,65),"FIELD   /   %03d" % game.radio.history.size(),15,Art.MINT)
	draw_line(Vector2(88,84),Vector2(872,84),LINE)
	for row in PAGE_SIZE:
		var index: int = game.radio.history.size()-1-page*PAGE_SIZE-row
		if index < 0:
			break
		var entry: Dictionary = game.radio.history[index]
		var y := 111+65*row
		_label(Vector2(88,y),"%02d    /    %s" % [entry.stage+1,entry.source],14,Art.GOLD,KOREAN)
		_label(Vector2(88,y+27),entry.line,16,PAPER,KOREAN)
		draw_line(Vector2(88,y+40),Vector2(872,y+40),Color(LINE,0.55))
	_pages(game.radio.history.size())
	_button("장비와 지도","ESC")

func _roster() -> void:
	draw_rect(SCREEN,Color(INK,0.95))
	var lost: Array = game.recorder.fallen
	var recovered := 0
	for body in lost:
		if body.found:
			recovered += 1
	var seconds := floori(game.play_time)
	var title := "FIRST CONTACT"
	var result := "류서린 구조 성공   /   지구행 항로 확보"
	var status := "서린과 함께 귀환"
	var tint := Art.MINT
	if game.shelter.outcome == game.Shelter.Outcome.DECEIVED:
		title = "SIGNAL RESTORED"
		result = "구조 실패   /   모방체가 지구 궤도에 진입했습니다"
		status = "미확인 개체와 귀환"
		tint = Art.PINK
	elif game.shelter.outcome == game.Shelter.Outcome.ALONE:
		title = "SIGNAL LOST"
		result = "단독 귀환   /   마지막 수신지에서 통신 두절"
		status = "류서린 미구조"
		tint = Art.GOLD
	_label(Vector2(88,56),"EVACUATION     /     OPERATION REPORT",15,Art.MINT)
	_label(Vector2(789,56),"%02d : %02d" % [floori(seconds/60.0),seconds%60],16,DIM)
	_label(Vector2(86,110),title,37,tint,FACE)
	_label(Vector2(88,146),result,17,PAPER,KOREAN)
	_label(Vector2(520,146),"전사  %d명       기록 회수  %d / %d" % [lost.size(),recovered,lost.size()],16,DIM,KOREAN)
	draw_line(Vector2(88,169),Vector2(872,169),LINE)
	for row in PAGE_SIZE:
		var index := page*PAGE_SIZE+row
		if index > lost.size():
			break
		var alive := index==0
		var y := 206+43*row
		var name_tag: String = game.callsign() if alive else lost[index-1].name
		var reason: String = status if alive else "%02d    /    %s" % [lost[index-1].stage+1,lost[index-1].task]
		_label(Vector2(90,y),name_tag,18,PAPER)
		_label(Vector2(279,y),reason,15,DIM,KOREAN)
		if not alive and lost[index-1].found:
			_label(Vector2(583,y),"유품 회수",14,Art.GOLD,KOREAN)
		_label(Vector2(755,y),"EXTRACTED" if alive else "KIA",16,tint if alive else Art.PINK)
		draw_line(Vector2(88,y+14),Vector2(872,y+14),Color(LINE,0.5))
	_pages(lost.size()+1)
	_button("새 작전","ENTER")
