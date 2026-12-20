extends "res://expedition/opening.gd"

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
			cursor = Input.CURSOR_POINTING_HAND if HELP.has_point(mouse) else Input.CURSOR_CROSS
		game.State.MOD_SELECT:
			cursor = Input.CURSOR_POINTING_HAND if MOD_CHOICE_A.has_point(mouse) or MOD_CHOICE_B.has_point(mouse) else Input.CURSOR_ARROW
		game.State.STORY, game.State.LANDING:
			if SKIP.has_point(mouse) or NEXT.has_point(mouse):
				cursor = Input.CURSOR_POINTING_HAND
		_:
			if _button_rect().has_point(mouse) or (game.state == game.State.GUIDE and CLOSE.has_point(mouse)) or (game.state == game.State.PAUSED and HELP.has_point(mouse)):
				cursor = Input.CURSOR_POINTING_HAND
	Input.set_default_cursor_shape(cursor)

func _input(event: InputEvent) -> void:
	var click := event.is_action_pressed("fire")
	var escape := event.is_action_pressed("pause")
	var accept := event.is_action_pressed("ui_accept")
	var mouse := get_local_mouse_position()
	var confirm := accept or (click and _button_rect().has_point(mouse))
	var help: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H
	match game.state:
		game.State.BRIEFING:
			if confirm:
				game.advance_intro()
		game.State.STORY, game.State.LANDING:
			var skip := escape or (click and SKIP.has_point(mouse))
			if skip or accept or (click and NEXT.has_point(mouse)):
				game.advance_intro(skip)
		game.State.GUIDE:
			if confirm or escape or help or (click and CLOSE.has_point(mouse)):
				game.toggle_guide()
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
			elif click and MOD_CHOICE_A.has_point(mouse):
				game.mod_choice = 0
				game.choose_mod()
			elif click and MOD_CHOICE_B.has_point(mouse):
				game.mod_choice = 1
				game.choose_mod()
			elif confirm:
				game.choose_mod()
		game.State.STAGE:
			if confirm:
				game.begin()
		game.State.ACTIVE, game.State.PAUSED:
			if help or (click and HELP.has_point(mouse)):
				game.toggle_guide()
			elif game.state == game.State.ACTIVE and escape:
				game.state = game.State.PAUSED
				get_tree().paused = true
			elif game.state == game.State.PAUSED and (escape or confirm):
				game.begin()
			else:
				return
		game.State.KIA:
			if confirm or event.is_action_pressed("redeploy"):
				game.redeploy()
		game.State.COMPLETE:
			if confirm:
				game.begin()
				return
	if click and is_instance_valid(game.player):
		game.player.ui_click = true
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if game.state == game.State.BRIEFING:
		_title()
		return
	match game.state:
		game.State.STORY:
			_story()
		game.State.LANDING:
			_landing()
		game.State.GUIDE:
			_guide()
		game.State.STAGE:
			_stage_card()
		game.State.MOD_SELECT:
			_mod_select()
		_:
			_hud()
			if game.state != game.State.ACTIVE:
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

func _portrait(index: int, at: Vector2, side: float) -> void:
	var cell := float(CREW.get_height())
	var src := Rect2(index * cell, 0, cell, cell).grow(-3)
	draw_texture_rect_region(CREW, Rect2(at, Vector2.ONE * side), src)

func _hud() -> void:
	var player = game.player
	var region: int = game.biome()
	_weather(region)
	var hp: int = player.current_health
	var vital := Art.MINT if hp > 2 else Art.PINK
	if player._hit_flash > 0:
		draw_rect(SCREEN,Color(Art.PINK,player._hit_flash))
	_plate(Rect2(18,17,202,63),vital)
	_portrait(0,Vector2(23,23),51)
	_label(Vector2(78,41),game.callsign(),15)
	_label(Vector2(174,41),"%d / 5" % hp,13,vital)
	for i in 5:
		draw_rect(Rect2(78+25*i,53,22,9),vital if i < hp else LINE)
	_map()
	_plate(HELP, Art.MINT)
	if HELP.has_point(get_local_mouse_position()):
		draw_rect(HELP,Color(Art.MINT,0.17))
	_label(Vector2(30,111),"H",15,Art.MINT)
	_label(Vector2(53,111),"교전 안내",14,PAPER,KOREAN)
	var current: Dictionary = game.STAGES[game.stage]
	var tint: Color = Regions.COLORS[region]
	_plate(Rect2(18,131,211,31),tint)
	_label(Vector2(30,152),"%02d / %02d" % [game.stage+1,game.STAGES.size()],14,tint)
	_label(Vector2(98,152),current.name,14,PAPER,KOREAN)
	_plate(Rect2(796,121,146,26),tint)
	_label(Vector2(869,139),Regions.NAMES[region],13,tint,KOREAN,true)
	var target: Vector2 = game.objective()
	var offset: Vector2 = target-player.position
	_plate(Rect2(332,18,296,37),Art.GOLD)
	var pivot := Vector2(351,36)
	draw_set_transform(pivot,offset.angle())
	draw_colored_polygon(PackedVector2Array([Vector2(-7,-7),Vector2(9,0),Vector2(-7,7),Vector2(-3,0)]),Art.GOLD)
	draw_set_transform(Vector2.ZERO)
	_label(Vector2(370,42),game.task.label,15,PAPER,KOREAN)
	_label(Vector2(517,42),"%d / %d" % [game.step_index+1,current.steps.size()],13,DIM)
	_label(Vector2(577,42),"%d m" % ceili(offset.length()/10),14,Art.GOLD)
	if game.carrying_cell():
		_plate(Rect2(378,57,204,26),Art.GOLD)
		_label(Vector2(480,76),"전지 운반 중   /   발전소 복귀",13,Art.GOLD,KOREAN,true)
	if game.task_running:
		var active: bool = game.task.has("waves") or game.in_range()
		var accent := Art.MINT if active else Art.GOLD
		_plate(Rect2(332,57,296,36),accent)
		_label(Vector2(480,77),game.task_status(),14,accent,KOREAN,true)
		draw_rect(Rect2(344,84,272,4),LINE)
		draw_rect(Rect2(344,84,272*game.task_progress(),4),accent)
	# Direction marker stays on-screen at the camera limits.
	var point: Vector2 = game.get_canvas_transform() * target
	if not Rect2(35,90,890,345).has_point(point):
		var dir := point-SCREEN.get_center()
		var v := SCREEN.get_center()+dir/maxf(absf(dir.x)/445,absf(dir.y)/178)
		draw_set_transform(v,dir.angle())
		draw_polyline(PackedVector2Array([Vector2(-6,-8),Vector2(2,0),Vector2(-6,8)]),Art.GOLD,3,true)
		draw_set_transform(Vector2.ZERO)
	_plate(Rect2(18,475,264,50),Art.MINT)
	_label(Vector2(31,495),"SPACE   대시",12,DIM,KOREAN)
	_label(Vector2(131,495),"우클릭   중력 파동",12,DIM,KOREAN)
	for bar in [[31,83,1-player._dash_cooldown],[131,135,1-game.burst_cd/3]]:
		draw_rect(Rect2(bar[0],505,bar[1],5),LINE)
		draw_rect(Rect2(bar[0],505,bar[1]*bar[2],5),Art.MINT)
	_arsenal(player)
	draw_rect(Rect2(326,491,308,32),Color(INK,0.84))
	_label(Vector2(480,513),"WASD   이동      E   조사      ESC   작전 정보",13,DIM,KOREAN,true)
	if game.state != game.State.ACTIVE:
		return
	if game.nearest != Vector2.INF:
		_plate(Rect2(369,344,222,37),Art.MINT)
		_label(Vector2(480,369),"[ E ]   "+game.action_prompt(),15,Art.MINT,KOREAN,true)
	if game.message_time > 0:
		if game.speaker:
			_plate(Rect2(144,389,672,76),Art.MINT)
			_portrait(game.speaker - 1,Vector2(150,391),72)
			_label(Vector2(237,414),"RECOVERED LOG   /   %02d" % game.logs.size(),12,Art.MINT)
			_label(Vector2(237,442),game.message,15,PAPER,KOREAN)
		else:
			_plate(Rect2(157,407,646,43),Art.GOLD)
			_label(Vector2(480,435),game.message,15,PAPER,KOREAN,true)

func _arsenal(player) -> void:
	var accent: Color = Art.GOLD if player.boost > 0 else Art.MINT
	_plate(Rect2(704,453,238,72),accent)
	var heading := "ARSENAL  /  1–3"
	if player.boost > 0:
		heading += "  BOOST %dS" % ceili(player.boost)
	_label(Vector2(718,469),heading,11,accent)
	for slot_index: int in player.get_weapon_slot_count():
		var weapon_id: String = player.get_weapon_id_for_slot(slot_index)
		var owns: bool = player.owns_weapon(weapon_id)
		var active: bool = player.active_weapon_id == weapon_id
		var state := "ACTIVE" if active else ("READY" if owns else "LOCKED")
		var tint: Color = accent if active else (PAPER if owns else DIM)
		var mod_name: String = player.get_weapon_mod_name(weapon_id)
		var mod_label := "  /  "+mod_name if mod_name != "" else ""
		var row := "%d  %s   %s%s" % [slot_index+1,player.get_weapon_name(weapon_id),state,mod_label]
		_label(Vector2(718,488+slot_index*17),row,11,tint)


func _map_point(p: Vector2) -> Vector2:
	return Vector2(869,69) + p / Regions.SPAN * Vector2(64,42)

func _map() -> void:
	var center := Vector2(869,69)
	var tint: Color = Regions.COLORS[game.biome()]
	_plate(Rect2(796,17,146,104),tint)
	draw_rect(Rect2(801,23,136,92),Color(tint,0.16))
	for i in range(-2,3):
		draw_line(center+Vector2(34*i,-44),center+Vector2(34*i,44),Color(LINE,0.45))
		draw_line(center+Vector2(-66,22*i),center+Vector2(66,22*i),Color(LINE,0.45))
	for p: Vector2 in game.sites:
		if p == game.task.pos:
			continue
		var marker := _map_point(p)
		var id: int = game.sites[p]
		if id == 12:
			draw_line(marker-Vector2(3,0),marker+Vector2(3,0),Art.MINT,2)
			draw_line(marker-Vector2(0,3),marker+Vector2(0,3),Art.MINT,2)
		else:
			draw_rect(Rect2(marker-Vector2(3,3),Vector2(6,6)),Art.MINT,id in [15,16])
	if game.drone:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			draw_circle(_map_point(enemy.position),2.2,Art.PINK)
	var goal := _map_point(game.objective())
	var you := _map_point(game.player.position)
	if game.task_running and not game.task.has("waves"):
		var radius: float = game.ESCORT_RADIUS if game.task.has("path") else game.HOLD_RADIUS
		draw_arc(goal,radius*0.103,0,TAU,32,Art.GOLD,1,true)
	draw_line(you,goal,Color(Art.GOLD,0.58),1,true)
	draw_set_transform(goal,PI/4)
	draw_rect(Rect2(-3,-3,6,6),Art.GOLD)
	draw_set_transform(Vector2.ZERO)
	draw_circle(you,3.5,Art.MINT)
	draw_arc(you,6+sin(clock*3),0,TAU,24,Art.MINT,1,true)

func _stage_card() -> void:
	var index: int = game.stage
	var current: Dictionary = game.STAGES[index]
	var region: int = current.region
	var accent: Color = Regions.COLORS[region]
	draw_rect(SCREEN,Color(INK,0.73))
	_plate(Rect2(146,46,668,448),accent)
	_label(Vector2(184,84),"FIELD OPERATION    /    STAGE %02d OF %02d" % [index+1,game.STAGES.size()],15,accent)
	_label(Vector2(182,135),current.name,32,PAPER,KOREAN)
	_label(Vector2(184,162),Regions.NAMES[region],14,accent,KOREAN)
	Art.glow(self,Vector2(719,115),63,accent,0.48)
	Art.sprite(self,6 if index == game.Stage.SURVEY else Regions.BEASTS[region],Vector2(719,115),96)
	draw_line(Vector2(184,183),Vector2(776,183),LINE,1)
	_label(Vector2(184,213),current.brief,16,PAPER,KOREAN)
	_label(Vector2(184,243),"목표 %d / %d    %s" % [game.step_index+1,current.steps.size(),game.task.label],14,Art.GOLD,KOREAN)
	var width: float = 592.0 / float(game.STAGES.size())
	for i: int in game.STAGES.size():
		var x: float = 184.0 + i * width
		var route_color: Color = Regions.COLORS[game.STAGES[i].region]
		draw_rect(Rect2(x,271,width-6,5),route_color if i <= index else LINE)
		_label(Vector2(x,301),"%02d" % (i+1),14,route_color if i <= index else DIM)
		if i == index:
			draw_circle(Vector2(x+30,296),3,route_color)
	_button("작전 계속","ENTER")
	draw_line(Vector2(184,404),Vector2(776,404),LINE,1)
	if index == game.Stage.SURVEY:
		_label(Vector2(184,435),"정찰 드론",15,accent,KOREAN)
		_label(Vector2(184,462),"주황 표식 근처에서 E를 누르세요. 드론이 미니맵에 적을 표시합니다.",14,DIM,KOREAN)
	else:
		_label(Vector2(184,435),Regions.LABELS[region],15,accent,KOREAN)
		_label(Vector2(184,462),Regions.ADVICE[region],14,DIM,KOREAN)

func _mod_select() -> void:
	draw_rect(SCREEN,Color(INK,0.86))
	_plate(Rect2(150,72,660,394),Art.GOLD)
	_label(Vector2(190,112),"RECOVERED ELITE    /    WEAPON MOD",14,Art.GOLD)
	_label(Vector2(190,158),"무기 개조 장착",30,PAPER,KOREAN)
	_label(Vector2(190,195),"개조할 무기를 1–3으로 고르고 부착물을 선택하세요.",15,DIM,KOREAN)
	for slot: int in game.player.get_weapon_slot_count():
		var weapon_id: String = game.player.get_weapon_id_for_slot(slot)
		var owns: bool = game.player.owns_weapon(weapon_id)
		var selected: bool = game.player.active_weapon_id == weapon_id
		var tint: Color = Art.MINT if selected else (PAPER if owns else DIM)
		var label := "%d  %s" % [slot+1,game.player.get_weapon_name(weapon_id)] if owns else "%d  LOCKED" % (slot+1)
		_label(Vector2(194+slot*190,236),label,13,tint)
	for index in 2:
		var rect: Rect2 = MOD_CHOICE_A if index == 0 else MOD_CHOICE_B
		var accent: Color = Art.GOLD if index == game.mod_choice else Art.MINT
		_plate(rect,accent)
		_label(rect.position+Vector2(17,30),"%d  %s" % [index+1,game.MOD_NAMES[index]],16,accent,KOREAN)
		_label(rect.position+Vector2(17,60),game.MOD_DESCRIPTIONS[index],12,PAPER,KOREAN)
	_label(Vector2(190,435),"현재 무기   "+game.player.get_weapon_name(game.player.active_weapon_id),13,Art.MINT,KOREAN)
	_label(Vector2(695,435),"ENTER 장착   /   ESC 취소",12,Art.GOLD,KOREAN,true)

func _report() -> void:
	draw_rect(SCREEN,Color(INK,0.9))
	var heading := "ON STANDBY"
	var info := "STAGE %02d / %02d    %s    ·    %s" % [game.stage+1,game.STAGES.size(),game.STAGES[game.stage].name,game.task.label]
	var action := "작전 복귀"
	var tint := Art.MINT
	if game.state == game.State.PAUSED:
		_plate(HELP,Art.MINT)
		_label(Vector2(30,111),"H   교전 안내",14,Art.MINT,KOREAN)
		for i: int in game.logs.size():
			_label(Vector2(480,416+25*i),game.TRANSCRIPTS[game.logs[i]],14,DIM,KOREAN,true)
	if game.state == game.State.KIA:
		heading = "SIGNAL LOST"
		info = "장비와 기록을 인계했습니다. 다음 목표   /   %s" % game.task.label
		action = "다음 대원 투입"
		tint = Art.PINK
	elif game.state == game.State.COMPLETE:
		heading = "SIGNAL RESTORED"
		info = "구조 완료   /   스테이지 %d개 통과   ·   대원 %d명 투입   ·   지상에 신호 하나가 남아 있다." % [game.STAGES.size(),RunState.operative_number]
		action = "새 작전"
		tint = Art.GOLD
	_label(Vector2(480,167),"FEDERATION    /    "+game.callsign(),16,tint,FACE,true)
	_label(Vector2(480,229),heading,52,PAPER,FACE,true)
	_label(Vector2(480,270),info,16,PAPER,KOREAN,true)
	var seconds := floori(game.play_time)
	var stats := "FIELD LOGS    %d / %d      /      TIME    %02d:%02d" % [
		game.logs.size(),game.TRANSCRIPTS.size(),floori(seconds / 60.0),seconds % 60]
	_label(Vector2(480,300),stats,14,tint,FACE,true)
	_button(action,"R" if game.state == game.State.KIA else "ENTER")
