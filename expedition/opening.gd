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
const Regions = preload("res://expedition/regions.gd")
const CHAPTERS = preload("res://assets/field/chapters.png")
const HELP := Rect2(18,88,111,34)
const CLOSE := Rect2(743,62,45,44)
const SKIP := Rect2(796,16,144,36)
const NEXT := Rect2(748,463,172,49)
const STORY = [
	["01    /    FEDERATION", "첫 수교", "먼 미래, 인류는 우주연맹에 가입했다.",
	"지구가 처음으로 외교 관계를 맺은 곳은 푸른 고리의 행성 토머스였다."],
	["02    /    DEPARTURE", "토머스행 대표단", "지구는 수교를 기념해 토머스에 첫 대표단을 보냈다.",
	"함선에는 두 행성의 우정을 기리는 금과 보석이 실렸다."],
	["03    /    DISTRESS", "항로 이탈", "그런데 함선이 알 수 없는 이유로 항로를 벗어났다.",
	"우주연맹의 관할 밖, 이름 없는 행성에 추락한 뒤 마지막 신호만 남았다."],
	["04    /    RESCUE", "구조 명령", "지구는 신호가 끊긴 좌표로 정예 구조대를 급파했다.",
	"네가 첫 번째 투입 대원이다. 실종된 대표단을 찾아 지구로 데려와라."]
]
const KEYS = [
	["마우스 + 좌클릭","적을 조준하고 왼쪽 버튼을 누르고 있으면 연속 사격합니다."],
	["W A S D","상하좌우로 이동합니다. 이동 중 Space를 눌러 회피하세요."],
	["우클릭","중력 파동으로 적을 밀어냅니다. 재사용까지 3초가 걸립니다."],
	["E","주변 인물과 대화하거나 보급품과 기록을 회수합니다."],
	["Esc  /  R","작전 정보와 기록을 봅니다. 전사하면 R로 다음 대원을 보냅니다."]
]
@onready var game = get_parent().get_parent()
var clock := 0.0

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

func _button_rect() -> Rect2:
	match game.state:
		game.State.BRIEFING:
			return BUTTON
		game.State.GUIDE:
			return Rect2(367,428,222,46)
		game.State.STORY, game.State.LANDING:
			return NEXT
	return Rect2(369,332,222,46)

func _skip() -> void:
	draw_rect(SKIP,Color(INK,0.94))
	draw_rect(SKIP,Art.MINT if SKIP.has_point(get_local_mouse_position()) else LINE,false)
	_label(Vector2(868,40),"건너뛰기   ESC",14,DIM,KOREAN,true)

func _story() -> void:
	var i: int = game.chapter
	var page: Array = STORY[i]
	var t: float = game.elapsed / game.CHAPTER_LENGTH
	var cell := CHAPTERS.get_size() * 0.5
	var src := Rect2(Vector2(i%2, i>>1)*cell,cell).grow(-5)
	# A letterboxed frame keeps the subtitles out of the illustration.
	draw_rect(SCREEN,INK)
	var h := src.size.x * 356.0/960
	src.position.y += (src.size.y-h) * (0.37 if i != 1 else 0.86)
	src.size.y = h
	draw_texture_rect_region(CHAPTERS,Rect2(0,0,960,356),src)
	draw_rect(Rect2(0,0,960,356),Color(INK,1.0-smoothstep(0,0.07,t)))
	var accent := Art.GOLD if i==2 else Art.MINT
	_skip()
	for n in 4:
		draw_rect(Rect2(n*240,356,238,3),LINE)
		draw_rect(Rect2(n*240,356,238*clampf(i+t-n,0,1),3),accent)
	_label(Vector2(44,391),page[0],14,accent)
	_label(Vector2(43,433),page[1],30,PAPER,KOREAN)
	_label(Vector2(45,469),page[2],18,PAPER,KOREAN)
	_label(Vector2(45,500),page[3],18,DIM,KOREAN)
	draw_rect(NEXT,Color(accent,0.16 if NEXT.has_point(get_local_mouse_position()) else 0.06))
	draw_rect(NEXT,Color(accent,0.6),false)
	_label(Vector2(834,494),"착륙   ENTER" if i == 3 else "다음   ENTER",15,accent,KOREAN,true)

func _pan_landing() -> void:
	var t: float = game.elapsed
	var camera: Camera2D = game.player.get_node("Camera2D")
	var shake := maxf(0,1-absf(t-2.3)*3.5)
	camera.offset = Vector2(0,-185*(1-smoothstep(0.0,2.4,t))+sin(t*54)*shake*5)
	camera.force_update_scroll()

func _landing() -> void:
	var t: float = game.elapsed
	var touchdown: Vector2 = game.get_canvas_transform() * Vector2(0,-48)
	var height := pow(1.0 - minf(1,t/2.3),1.65)*535
	var pos := touchdown - Vector2(0,54+height)
	var flame := clampf((2.46-t)*4,0,1)
	Art.shadow(self,touchdown,64-height*0.065)
	if flame > 0:
		for side in [-1,1]:
			var jet := pos + Vector2(side*41,20)
			var tip := jet + Vector2(0,(54+sin(t*72)*10)*flame)
			Art.glow(self,jet,65,Art.MINT,0.6*flame)
			draw_colored_polygon(PackedVector2Array([jet+Vector2(-10,0),jet+Vector2(10,0),tip]),Color(Art.MINT,0.7))
			draw_line(jet,jet.lerp(tip,0.72),PAPER,4)
	for i in 58:
		# Ballistic grit thrown sideways by the braking jets.
		var age := t-1.54-(i%13)*0.072
		if age > 0 and age < 1.15:
			var side := 1 if i%2 else -1
			var p := touchdown+Vector2(side*(31+age*(85+i*2)),(i%7)*6-18-(95+(i%5)*30)*age+195*age*age)
			draw_circle(p,2+i%4,Color(DIM,0.56*(1-age/1.15)))
	Art.sprite(self,29 if t>2.86 else 28,pos,143)
	if t > 2.95:
		var step := smoothstep(2.95,3.95,t)
		var feet := touchdown + Vector2(0,48*step)
		Art.shadow(self,feet+Vector2(0,19),18)
		Art.sprite(self,int(step*6)%2,feet-Vector2(5,7),68)
	if t > 3.25:
		var approach := smoothstep(3.25,4.15,t)
		for mark in [game.STALKERS[0], game.CARRIERS[0]]:
			var end: Vector2 = game.get_canvas_transform() * mark
			var enemy := end + Vector2(signf(mark.x)*240*(1-approach),0)
			Art.sprite(self,4 if mark.x > 0 else 5,enemy-Vector2(0,5),54 if mark.x > 0 else 66)
			draw_arc(enemy,48-approach*15,0,TAU,32,Color(Art.PINK,approach*0.8),2)
			_label(enemy-Vector2(0,44),"!",24,Art.PINK,FACE,true)
	draw_rect(Rect2(0,0,960,66),Color(INK,0.95))
	draw_rect(Rect2(0,448,960,92),Color(INK,0.95))
	_label(Vector2(33,40),"01    /    PLANETFALL      +      "+game.callsign(),16,Art.MINT)
	_label(Vector2(35,486),"균류 숲   /   하강 중" if t<2.3 else "착륙 완료   /   정예 대원 투입",20,PAPER,KOREAN)
	_label(Vector2(35,515),"고도  %03d m" % roundi(height/3) if t<2.3 else "관제소   /   착륙 지점 양쪽에서 움직임이 감지된다.",14,DIM,KOREAN)
	_skip()

func _guide() -> void:
	draw_rect(SCREEN,Color(INK,0.67))
	_plate(Rect2(165,50,630,441),Art.GOLD)
	draw_rect(CLOSE,Color(PAPER,0.14 if CLOSE.has_point(get_local_mouse_position()) else 0.04))
	for side in [-1,1]:
		draw_line(CLOSE.get_center()-Vector2(7,side*7),CLOSE.get_center()+Vector2(7,side*7),PAPER,2,true)
	var region := Regions.at(game.player.position)
	var alert: bool = game.first_contact
	var heading: String = "경고    적대 생물 접근" if alert else Regions.LABELS[region]
	var tip: String = "착륙 직후 양쪽에서 적이 접근합니다. 안내를 닫으면 교전이 시작됩니다." if alert else Regions.ADVICE[region]
	_label(Vector2(196,84),"FIELD MANUAL    /    FIRST CONTACT" if alert else "FIELD MANUAL    /    "+Regions.NAMES[region],13,Art.GOLD,KOREAN)
	_label(Vector2(195,124),heading,27,PAPER,KOREAN)
	Art.sprite(self,4 if alert else Regions.BEASTS[region],Vector2(669,106),78)
	_label(Vector2(196,156),tip,15,DIM,KOREAN)
	for i in KEYS.size():
		var y := 176+i*39
		draw_rect(Rect2(195,y,118,30),Color(Art.MINT,0.09))
		_label(Vector2(254,y+21),KEYS[i][0],14,Art.MINT,KOREAN,true)
		_label(Vector2(325,y+21),KEYS[i][1],14,PAPER,KOREAN)
	_label(Vector2(196,390),"주황 표식을 따라 사막과 정글의 기록을 찾고 설원 중계기에 접속하세요.",15,Art.GOLD,KOREAN)
	_label(Vector2(196,413),"왼쪽 위의 교전 안내 버튼 또는 H 키로 언제든 다시 볼 수 있습니다.",14,DIM,KOREAN)
	_button("안내 닫기","ENTER")

func _weather(region: int) -> void:
	var tint: Color = Regions.COLORS[region]
	for i in 55:
		var p: Vector2 = Vector2(193.1*i,76*i) - game.player.position*0.4
		var speed := 5+i%5
		match region:
			Regions.ARCTIC:
				p += Vector2(28*clock+sin(clock+i)*18, clock*speed*7)
				draw_circle(p.posmodv(SCREEN.size),1.1+i%3*0.6,Color(PAPER,0.72))
			Regions.DESERT:
				p += Vector2(clock*speed*19,sin(i+clock)*7)
				p = p.posmodv(SCREEN.size)
				draw_line(p,p+Vector2(speed*2,1),Color("ffd59f",0.34),1.4)
			Regions.JUNGLE:
				p += Vector2(-clock*38,clock*speed*24)
				p = p.posmodv(SCREEN.size)
				draw_line(p,p+Vector2(-2,11),Color("befff5",0.29),1)
			_:
				p += Vector2(sin(clock*0.42+i)*13,-clock*speed)
				draw_circle(p.posmodv(SCREEN.size),0.65+i%3*0.4,Color(tint,0.3+0.21*sin(clock+i)))
