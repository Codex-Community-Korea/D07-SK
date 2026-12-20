extends Control

const Art = preload("res://expedition/art.gd")
const CREW = preload("res://assets/field/crew.png")
const KEY_ART = preload("res://assets/field/signal.png")
const FACE = preload("res://assets/fonts/ChakraPetch-Bold.ttf")
const KOREAN = preload("res://assets/fonts/FieldSans.otf")
const PAPER = Color("edf9f9")
const DIM = Color("a5c0ce")
const LINE = Color("365369")
const INK = Color("071423")
const BUTTON = Rect2(59, 375, 222, 46)
const SCREEN = Rect2(0,0,960,540)
@onready var game = get_parent().get_parent()
var clock := 0.0

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
	var active: bool = game.state == game.State.ACTIVE
	var over := _button_rect().has_point(get_local_mouse_position())
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if active else (Input.CURSOR_POINTING_HAND if over else Input.CURSOR_ARROW))

func _button_rect() -> Rect2:
	return BUTTON if game.state == game.State.BRIEFING else Rect2(369,332,222,46)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if game.state == game.State.ACTIVE:
			game.state = game.State.PAUSED
			get_tree().paused = true
		elif game.state == game.State.PAUSED:
			game.begin()
		return
	if game.state == game.State.ACTIVE:
		return
	var clicked := event.is_action_pressed("fire") and _button_rect().has_point(get_local_mouse_position())
	if clicked or event.is_action_pressed("ui_accept") or (event.is_action_pressed("redeploy") and game.state == game.State.KIA):
		if game.state == game.State.KIA:
			game.redeploy()
		else:
			game.begin()
		get_viewport().set_input_as_handled()

func _label(pos: Vector2, value: String, px: int, color := PAPER, font: Font = FACE, centered := false) -> void:
	if centered:
		pos.x -= roundf(font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x / 2.0)
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _plate(rect: Rect2, accent: Color) -> void:
	draw_rect(rect, Color(INK,0.92))
	draw_rect(rect, Color(LINE,0.7),false,1)
	draw_rect(Rect2(rect.position, Vector2(3,rect.size.y)),accent)

func _button(value: String, shortcut: String) -> void:
	var r := _button_rect()
	var tint := PAPER if r.has_point(get_local_mouse_position()) else Art.MINT
	draw_colored_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),
		r.end-Vector2(0,11),r.end-Vector2(11,0),Vector2(r.position.x,r.end.y)]),tint)
	_label(r.position+Vector2(19,29),value,17,INK,KOREAN)
	_label(r.position+Vector2(137,28),shortcut,12,Color("225765"))
	var a := r.position+Vector2(198,23)
	draw_polyline(PackedVector2Array([a-Vector2(5,6),a+Vector2(1,0),a+Vector2(-5,6)]),INK,2,true)

func _draw() -> void:
	if game.state == game.State.BRIEFING:
		_title()
		return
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
	_label(Vector2(60,309),"실종 탐사대의 마지막 신호가 수신됐다.",17,PAPER,KOREAN)
	_label(Vector2(60,336),"기록 두 개를 회수하고 중계기를 복구하라.",15,DIM,KOREAN)
	_button("작전 시작","ENTER")
	_label(Vector2(60,493),"01    /    FUNGAL FOREST",13,DIM)
	draw_line(Vector2(217,488),Vector2(270,488),LINE,1)
	_label(Vector2(286,493),"균류 숲",13,DIM,KOREAN)

func _portrait(index: int, at: Vector2, side: float) -> void:
	var cell := float(CREW.get_height())
	var src := Rect2(index * cell, 0, cell, cell).grow(-3)
	draw_texture_rect_region(CREW, Rect2(at, Vector2.ONE * side), src)

func _hud() -> void:
	var player = game.player
	# Slow spores drift across the visor with a small amount of camera parallax.
	for i in 52:
		var x := fposmod(193.1*i - player.position.x*0.4 + sin(clock*0.42+i)*13,960)
		var y := fposmod(76*i - player.position.y*0.4 - clock*(5+i%5),540)
		draw_circle(Vector2(x,y),0.65+i%3*0.4,Color(Art.MINT,0.3+0.21*sin(clock+i)))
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
	var target: Vector2 = game.objective()
	var offset: Vector2 = target-player.position
	var objective := "중계기 접속" if game.logs.size() == 2 else "기록 회수  %d/2" % game.logs.size()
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
	for i in range(-2,3):
		draw_line(center+Vector2(24*i,-48),center+Vector2(24*i,48),Color(LINE,0.45))
		draw_line(center+Vector2(-70,22*i),center+Vector2(70,22*i),Color(LINE,0.45))
	for p: Vector2 in game.sites:
		var id: int = game.sites[p]
		var v := center+p/24
		if id in [14,7]:
			var tint := Art.GOLD if id == 14 or game.logs.size()==2 else DIM
			draw_rect(Rect2(v-Vector2(3,3),Vector2(6,6)),tint,id == 14)
		elif id in [3,12]:
			draw_circle(v,1.6,Color("6ac196"))
	if game.drone:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if game.player.position.distance_to(enemy.position) < 620:
				draw_circle(center+enemy.position/24,2,Art.PINK)
	var you: Vector2 = center+game.player.position/24
	draw_circle(you,3.5,Art.MINT)
	draw_arc(you,6+sin(clock*3),0,TAU,24,Art.MINT,1,true)

func _report() -> void:
	draw_rect(SCREEN,Color(INK,0.9))
	var heading := "ON STANDBY"
	var info := "균류의 포자는 적에게도 위험합니다. 중력 파동으로 밀어 넣으세요."
	var action := "작전 복귀"
	var tint := Art.MINT
	if game.state == game.State.PAUSED:
		for i in game.logs.size():
			_label(Vector2(480,416+25*i),game.TRANSCRIPTS[game.logs[i]],14,DIM,KOREAN,true)
	if game.state == game.State.KIA:
		heading = "SIGNAL LOST"
		info = "대원 전사   /   다음 대원에게 탐사 기록 %d개를 전송합니다." % game.logs.size()
		action = "다음 대원 투입"
		tint = Art.PINK
	elif game.state == game.State.COMPLETE:
		heading = "SIGNAL RESTORED"
		info = "중계기 복구 완료   /   방금 수신한 다음 조난 신호는 당신의 심장 박동입니다."
		action = "새 작전"
		tint = Art.GOLD
	_label(Vector2(480,167),"FEDERATION    /    "+game.callsign(),16,tint,FACE,true)
	_label(Vector2(480,229),heading,52,PAPER,FACE,true)
	_label(Vector2(480,270),info,16,PAPER,KOREAN,true)
	_label(Vector2(480,300),"FIELD LOGS    %d / 2" % game.logs.size(),14,tint,FACE,true)
	_button(action,"R" if game.state == game.State.KIA else "ENTER")
