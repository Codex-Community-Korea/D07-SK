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
		_:
			_hud()
			if game.state == game.State.ACTIVE and Regions.at(game.player.position) == Regions.DESERT and game.storm_time > 18:
				var strength: float = 0.12+0.25*(game.storm_time-18)/5.0
				draw_rect(SCREEN,Color("c68442",strength))
				for i in 7:
					var y := fposmod(clock*(150+i*21)+i*83,540)
					draw_line(Vector2(0,y),Vector2(960,y-54),Color("ffd59f",0.11),8)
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
	var region := Regions.at(player.position)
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
	_plate(Rect2(796,121,146,26),Regions.COLORS[region])
	_label(Vector2(869,139),Regions.NAMES[region],13,Regions.COLORS[region],KOREAN,true)
	var target: Vector2 = game.objective()
	var offset: Vector2 = target-player.position
	var objective := "설원 중계기 접속"
	if game.logs.size() < 2:
		objective = ("사막" if target == game.LOG_A else "정글") + " 기록  %d/2" % game.logs.size()
	_plate(Rect2(359,18,242,37),Art.GOLD)
	var pivot := Vector2(382,36)
	draw_set_transform(pivot,offset.angle())
	draw_colored_polygon(PackedVector2Array([Vector2(-7,-7),Vector2(9,0),Vector2(-7,7),Vector2(-3,0)]),Art.GOLD)
	draw_set_transform(Vector2.ZERO)
	_label(Vector2(405,42),objective,15,PAPER,KOREAN)
	_label(Vector2(545,42),"%d m" % ceili(offset.length()/10),14,Art.GOLD)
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
	_plate(Rect2(766,475,176,50),Art.GOLD if player.boost > 0 else DIM)
	_label(Vector2(780,495),"PULSE RIFLE",14)
	_label(Vector2(780,514),"과충전  %d 초" % ceili(player.boost) if player.boost > 0 else "좌클릭   연속 사격",12,Art.GOLD if player.boost > 0 else DIM,KOREAN)
	draw_rect(Rect2(326,491,308,32),Color(INK,0.84))
	_label(Vector2(480,513),"WASD   이동      E   조사      ESC   작전 정보",13,DIM,KOREAN,true)
	if game.state != game.State.ACTIVE:
		return
	if game.nearest != Vector2.INF:
		_plate(Rect2(369,344,222,37),Art.MINT)
		_label(Vector2(480,369),"[ E ]   "+game.PROMPTS[game.sites[game.nearest]],15,Art.MINT,KOREAN,true)
	if game.message_time > 0:
		if game.speaker:
			_plate(Rect2(144,389,672,76),Art.MINT)
			_portrait(game.speaker - 1,Vector2(150,391),72)
			_label(Vector2(237,414),"RESCUE COMMS   /   07",12,Art.MINT)
			_label(Vector2(237,442),game.message,15,PAPER,KOREAN)
		else:
			_plate(Rect2(157,407,646,43),Art.GOLD)
			_label(Vector2(480,435),game.message,15,PAPER,KOREAN,true)

func _map() -> void:
	var center := Vector2(869,69)
	_plate(Rect2(796,17,146,104),Art.MINT)
	for i in 4:
		var corner := Vector2(801,23)+Vector2(i%2, i>>1)*Vector2(68,46)
		draw_rect(Rect2(corner,Vector2(67,45)),Color(Regions.COLORS[i],0.23))
	for i in range(-2,3):
		draw_line(center+Vector2(24*i,-48),center+Vector2(24*i,48),Color(LINE,0.45))
		draw_line(center+Vector2(-70,22*i),center+Vector2(70,22*i),Color(LINE,0.45))
	for p: Vector2 in game.sites:
		var id: int = game.sites[p]
		var v := center+(p-Regions.CENTER)/45
		if id == 31:
			draw_arc(v,5+sin(clock*4)*1.2,0,TAU,20,Color("d59aff",0.8),1.4)
			draw_colored_polygon(PackedVector2Array([v+Vector2(0,-4),v+Vector2(4,0),v+Vector2(0,4),v+Vector2(-4,0)]),Color("d59aff"))
		elif id in [14,7]:
			var tint := Art.GOLD if id == 14 or game.logs.size()==2 else DIM
			draw_rect(Rect2(v-Vector2(3,3),Vector2(6,6)),tint,id == 14)
		elif id in [3,12]:
			draw_circle(v,1.6,Color("98ffd2"))
	if game.drone:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if game.player.position.distance_to(enemy.position) < 620:
				draw_circle(center+(enemy.position-Regions.CENTER)/45,2,Art.PINK)
	var you: Vector2 = center+(game.player.position-Regions.CENTER)/45
	draw_circle(you,3.5,Art.MINT)
	draw_arc(you,6+sin(clock*3),0,TAU,24,Art.MINT,1,true)

func _report() -> void:
	draw_rect(SCREEN,Color(INK,0.9))
	var heading := "ON STANDBY"
	var info := "사막과 정글에서 기록을 회수하고 설원 중계기로 구조 좌표를 전송하세요."
	var action := "작전 복귀"
	var tint := Art.MINT
	if game.state == game.State.PAUSED:
		_plate(HELP,Art.MINT)
		_label(Vector2(30,111),"H   교전 안내",14,Art.MINT,KOREAN)
		for i in game.logs.size():
			_label(Vector2(480,416+25*i),game.TRANSCRIPTS[game.logs[i]],14,DIM,KOREAN,true)
	if game.state == game.State.KIA:
		heading = "SIGNAL LOST"
		info = "대원 전사   /   다음 대원에게 현장 기록 %d개를 전송합니다." % game.logs.size()
		action = "다음 대원 투입"
		tint = Art.PINK
	elif game.state == game.State.COMPLETE:
		heading = "SIGNAL RESTORED"
		info = "대표단 구조 완료   /   마지막 생존자가 탑승한 뒤에도 지상에서 신호가 울린다."
		action = "새 작전"
		tint = Art.GOLD
	_label(Vector2(480,167),"FEDERATION    /    "+game.callsign(),16,tint,FACE,true)
	_label(Vector2(480,229),heading,52,PAPER,FACE,true)
	_label(Vector2(480,270),info,16,PAPER,KOREAN,true)
	_label(Vector2(480,300),"FIELD LOGS    %d / 2" % game.logs.size(),14,tint,FACE,true)
	_button(action,"R" if game.state == game.State.KIA else "ENTER")
