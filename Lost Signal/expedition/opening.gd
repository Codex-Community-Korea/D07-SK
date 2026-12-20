extends Control

const Art = preload("res://expedition/art.gd")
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
const Field = preload("res://expedition/forest.gd")
const PASSAGES := {
	Regions.DESERT: "죽은 조종사의 구조 요청이 사막에서 또 들렸다. 어디서 보내는 걸까?",
	Regions.JUNGLE: "한수진  /  “무전이 끊기면 제가 남긴 응급 표식을 따라오세요.”",
	Regions.ARCTIC: "대피소 난방과 통신탑이 함께 멎었다. 빙하 발전소에 전지 두 개가 필요하다."
}
const CHAPTERS = preload("res://assets/field/chapters.png")
const CREW = preload("res://assets/field/crew.png")
const MOD_CHOICE_A := Rect2(204,310,262,92)
const MOD_CHOICE_B := Rect2(494,310,262,92)
const SKIP := Rect2(796,16,144,36)
const NEXT := Rect2(748,463,172,49)
const STORY = [
	["01    /    FEDERATION", "첫 수교", "인류가 우주연맹에 가입한 해, 푸른 고리의 행성 토머스에서 초대장이 왔다.",
	"지구의 첫 대표단은 인사말 하나를 배우는 데 꼬박 하루를 썼다.",0],
	["02    /    DEPARTURE", "출항 전날", "통역관 류서린이 선실 문을 두 번 두드렸다. 조종사 이도현이 안에서 두 번 답했다.",
	"“틀렸어요, 기장님. 안에 있는 사람은 한 번만.”",1],
	["03    /    KNOCK", "마지막 한 번", "“그럼 아무 소리도 안 들리면요?”  의무관 한수진이 물었다.",
	"“조금 기다려 줘요. 문까지 오는 데 오래 걸리는 사람도 있잖아요.”",1],
	["04    /    14:02", "예정에 없던 교신", "“우현에 불이 붙었다. 여기는… 지구 대표단… 제발, 누가 좀…”",
	"지구에서 출발한 수송선은 단 한 척이었다. 바로 이 배였다.",-1],
	["05    /    14:08", "항로 이탈", "이도현은 신호가 들려온 쪽으로 기수를 돌렸다.",
	"6분 뒤, 우현에 불이 붙었다. 함선은 연맹 관할 밖의 행성에 추락했다.",2],
	["06    /    RESCUE", "두 번째 구조대", "선발대의 마지막 보고가 도착했다. “시신 두 구 확인. 한 명은 걸어서 나갔습니다.”",
	"윤 대원은 그 한 사람을 데려오려고 착륙선에 올랐다.",3]
]
const BRIEFING = [
	["교전 지시", "이 행성의 토착 생물은 모두 적대적이다.",
	"장치를 가동하면 소리를 따라 접근한다."],
	["정찰 드론", "동쪽의 드론을 슈트에 연결해라. 적의 접근을 알려 준다.",
	"슈트와 드론이 연결돼야 대표단의 응급 표식을 읽을 수 있다."],
	["대표단 수색", "조종사와 의무관의 기록에서 생존자를 찾아라.",
	"철수할 땐 통신탑에서 착륙선에 위치를 보내라."]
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
		game.State.TITLE:
			return BUTTON
		game.State.PAUSED:
			return Rect2(650,440,222,46)
		game.State.STORY, game.State.BRIEFING:
			return NEXT
		game.State.COMPLETE:
			return Rect2(650,440,222,46)
	return Rect2(369,332,222,46)

func _skip() -> void:
	draw_rect(SKIP,Color(INK,0.94))
	draw_rect(SKIP,Art.MINT if SKIP.has_point(get_local_mouse_position()) else LINE,false)
	_label(Vector2(868,40),"건너뛰기   ESC",14,DIM,KOREAN,true)

func _story() -> void:
	var i: int = game.chapter
	var page: Array = STORY[i]
	var t: float = game.elapsed
	var accent := Art.GOLD if i in [3,4] else Art.MINT
	draw_rect(SCREEN,INK)
	if page[4] == -1:
		game.Recordings.cockpit(self,t,0.0,0.0)
	else:
		_chapter_shot(page[4],t)
	draw_rect(Rect2(0,0,960,356),Color(INK,1.0-smoothstep(0,0.38,t)))
	draw_rect(Rect2(0,356,960,184),INK)
	_segments(Vector2(0,356),960,STORY.size(),i,accent)
	_label(Vector2(44,391),page[0],14,accent)
	_label(Vector2(43,433),page[1],30,PAPER,KOREAN)
	_label(Vector2(45,469),page[2],18,PAPER,KOREAN)
	_label(Vector2(45,500),page[3],18,DIM,KOREAN)
	_next_page(accent,false)

func _chapter_shot(index: int, t: float) -> void:
	var cell := CHAPTERS.get_size()*0.5
	var frame := Rect2(Vector2(index%2,index>>1)*cell,cell).grow(-5)
	var drift := smoothstep(0.0,8.0,t)
	var closeup: bool = game.chapter == 2
	var zoom := (1.34 if closeup else 1.0)+0.065*drift
	var crop := Vector2(960,356)*frame.size.x/(960.0*zoom)
	var anchor: Vector2 = [Vector2(0.5,0.42),Vector2(0.69,0.23),Vector2(0.35,0.35),Vector2(0.42,0.16)][index]
	if closeup:
		anchor = Vector2(0.99-0.25*drift,0.25)
	var src := Rect2(frame.position+(frame.size-crop)*anchor,crop)
	draw_texture_rect_region(CHAPTERS,Rect2(0,0,960,356),src)
	if index == 2:
		var flash := maxf(0,1.0-absf(t-0.72)*8.0)
		draw_rect(Rect2(0,0,960,356),Color(PAPER,flash*0.19))
		for n in 60:
			var spark := Vector2(fposmod(167*n-127*t,860),fposmod(37*n+46*t,356))
			draw_line(spark,spark+Vector2(6+n%10,-3),Color(Art.GOLD,0.35),1.3)
	elif index == 3:
		for n in 90:
			var drop := Vector2(fposmod(179*n-36*t,960),fposmod(37*n+296*t,356))
			draw_line(drop,drop+Vector2(-2,13),Color(DIM,0.42),1.2)
	else:
		for n in 36:
			var mote := Vector2(fposmod(187*n+9*t,960),fposmod(79*n-8*t,356))
			draw_circle(mote,1.0+n%2,Color(Art.GOLD,0.28+sin(t*2+n)*0.2))
	if closeup:
		game.Recordings.portrait(self,2,drift,-30.0)
		for n in game.Shelter.BEATS.size():
			var age: float = t-game.Shelter.BEATS[n]
			if age >= 0 and age < 0.85:
				draw_arc(Vector2(571+drift*96,224),10+age*76,0,TAU,60,Color(Art.MINT if n==2 else Art.GOLD,0.85-age),2,true)

func _segments(at: Vector2, width: float, count: int, index: int, tint: Color) -> void:
	var span := width/count
	for i in count:
		draw_rect(Rect2(at+Vector2(i*span,0),Vector2(span-4,3)),tint if i<=index else LINE)

func _next_page(accent: Color, landing: bool) -> void:
	draw_rect(NEXT,Color(accent,0.16 if NEXT.has_point(get_local_mouse_position()) else 0.06))
	draw_rect(NEXT,Color(accent,0.6),false)
	_label(Vector2(834,494),"착륙   ENTER" if landing else "다음   ENTER",15,accent,KOREAN,true)

func _briefing() -> void:
	var index: int = game.chapter
	var page: Array = BRIEFING[index]
	var tint: Color = [Art.PINK,Art.MINT,Art.GOLD][index]
	draw_rect(SCREEN,INK)
	_label(Vector2(54,46),"MISSION BRIEFING     /     "+game.callsign(),15,Art.MINT)
	draw_line(Vector2(54,70),Vector2(906,70),LINE)
	# One short transmission at a time. The briefing does not cover the landing.
	for i in 13:
		var h: float = 2.0+absf(sin(clock*7+i*1.8))*(19-absf(6-i)*2.8)
		draw_rect(Rect2(55+i*4,170-h*0.5,2,h),Art.MINT)
	_label(Vector2(120,176),"관제소",16,Art.MINT,KOREAN)
	_label(Vector2(52,237),page[0],40,PAPER,KOREAN)
	_label(Vector2(55,292),page[1],18,PAPER,KOREAN)
	_label(Vector2(55,326),page[2],18,DIM,KOREAN)
	var center := Vector2(719,266)
	_scope(center,tint)
	match index:
		0:
			Art.shadow(self,center+Vector2(46,55),58)
			Art.sprite(self,5,center+Vector2(46,-14+sin(clock*2.2)*2),173)
			Art.shadow(self,center+Vector2(-57,64),54)
			Art.sprite(self,4,center+Vector2(-56,17+sin(clock*3)*2),145)
		1:
			_drone_scan(center)
		2:
			_crew_signal(center+Vector2(-78,-8),1,"조종사 이도현")
			_crew_signal(center+Vector2(78,-8),2,"의무관 한수진")
	_segments(Vector2(55,486),594,BRIEFING.size(),index,Art.MINT)
	_next_page(Art.MINT,index == BRIEFING.size()-1)
	draw_rect(SCREEN,Color(INK,1.0-smoothstep(0.0,0.32,game.elapsed)))

func _scope(center: Vector2, tint: Color) -> void:
	Art.glow(self,center,211,tint,0.13)
	for i in range(-4,5):
		var offset: float = i*34.0
		var span: float = sqrt(154.0*154.0-offset*offset)
		draw_line(center+Vector2(offset,-span),center+Vector2(offset,span),Color(tint,0.09))
		draw_line(center+Vector2(-span,offset),center+Vector2(span,offset),Color(tint,0.09))
	draw_arc(center,154,0,TAU,112,Color(tint,0.36),1.2,true)
	for i in 48:
		var ray := Vector2.from_angle(i*TAU/48.0)
		draw_line(center+ray*159,center+ray*(168 if i%4 == 0 else 162),Color(tint,0.55),1.3,true)
	var angle: float = clock*0.63
	draw_arc(center,154,angle,angle+0.65,20,tint,2.5,true)

func _drone_scan(center: Vector2) -> void:
	var drone := center+Vector2(-20,6*sin(clock*2.7))
	var contact := center+Vector2(111,-67)
	var angle := drone.angle_to_point(contact)
	var pulse: float = fmod(clock,1.2)/1.2
	Art.glow(self,contact,22,Art.PINK,0.58)
	draw_circle(contact,4,Art.PINK)
	draw_arc(drone,75+30*pulse,angle-0.55,angle+0.55,28,Color(Art.PINK,1.0-pulse),3,true)
	Art.glow(self,drone,95,Art.MINT,0.27)
	Art.sprite(self,6,drone,165)

func _portrait(center: Vector2, cell: int, radius: float, tint: Color) -> void:
	# Sample the pilot and medic from the same sheet as the operative.
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 56:
		var ray := Vector2.from_angle(i*TAU/56.0)
		points.append(center+ray*radius)
		uvs.append(Vector2((cell+0.5+ray.x*0.49)/3.0,0.5+ray.y*0.49))
	draw_colored_polygon(points,tint,uvs,CREW)

func _crew_signal(center: Vector2, cell: int, role: String) -> void:
	_portrait(center,cell,63.0,Color.WHITE)
	draw_arc(center,65,0,TAU,64,Art.GOLD,1.5,true)
	_label(center+Vector2(0,91),role,15,PAPER,KOREAN,true)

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
		Art.operative(self,feet,int(step*6)%2,game.player.active_weapon_id)
	if t > 3.25:
		var survey: Vector2 = game.get_canvas_transform() * game.SURVEY_SITE
		var scan := smoothstep(3.25,4.15,t)
		draw_arc(survey,22+scan*17,0,TAU,48,Color(Art.GOLD,scan*0.8),2)
		Art.sprite(self,6,survey-Vector2(0,10),42)
	draw_rect(Rect2(0,0,960,66),Color(INK,0.95))
	draw_rect(Rect2(0,448,960,92),Color(INK,0.95))
	_label(Vector2(33,40),"01    /    PLANETFALL      +      "+game.callsign(),16,Art.MINT)
	_label(Vector2(35,486),"균류 숲   /   하강 중" if t<2.3 else "착륙 완료   /   정예 대원 투입",20,PAPER,KOREAN)
	_label(Vector2(35,515),"고도  %03d m" % roundi(height/3) if t<2.3 else "관제소   /   지상 교신 연결 중",14,DIM,KOREAN)
	_skip()

func _crossing() -> void:
	var t: float = game.elapsed
	var outgoing: int = game.biome()
	if game.stage == game.Stage.SURVEY:
		_weather(outgoing)
		draw_rect(Rect2(0,0,960,58),INK)
		draw_rect(Rect2(0,440,960,100),INK)
		_label(Vector2(42,38),"01    /    DRONE LINK",15,Art.MINT)
		var greeting: bool = t < 2.75
		var source: String = "드론" if greeting else game.callsign()
		var line: String = "돌아오셨군요, %s 대원." % game.callsign() if greeting else "…난 오늘 처음 내려왔는데."
		_label(Vector2(480,475),source,15,Art.MINT if greeting else Art.GOLD,KOREAN,true)
		_label(Vector2(480,508),line,19,PAPER,KOREAN,true)
		_skip()
		draw_rect(SCREEN,Color(INK,smoothstep(game.LINK_LENGTH-game.SECTOR_FADE,game.LINK_LENGTH,t)))
		return
	if not game.crossing_biomes() or t < game.SECTOR_FADE:
		_weather(outgoing)
		draw_rect(SCREEN,Color(INK,smoothstep(0.0,game.SECTOR_FADE,t)))
		return
	var incoming: int = game.STAGES[game.stage+1].region
	var ratio: float = (t-game.SECTOR_FADE)/(game.BIOME_CROSSING-game.SECTOR_FADE)
	var scroll: float = ratio*720.0
	_crossing_ground(outgoing,incoming,scroll)
	# The path is bordered by the old biome on the left and the new one on the right.
	for i in 8:
		var x: float = [30,184,472,680,956,1127,1428,1630][i]
		var region: int = outgoing if x < 840 else incoming
		var pos := Vector2(x-scroll,128.0+sin(i*2.5)*30)
		var size: float = [176,112,191,142,151,211,118,184][i]
		Art.shadow(self,pos+Vector2(0,size*0.26),size*0.29)
		Art.sprite(self,Regions.DECOR[region][i%3],pos,size,Color("d5dce4"))
	_crossing_team(scroll,ratio)
	for i in 6:
		var x: float = [40,387,658,1080,1390,1730][i]
		var region: int = outgoing if x < 900 else incoming
		var pos := Vector2(x-1.17*scroll,475.0+cos(i*2.3)*24)
		Art.sprite(self,Regions.DECOR[region][i%3],pos,237+31*(i%2),Color("94a2b6"))
	var change: float = smoothstep(0.25,0.75,ratio)
	_weather(outgoing,1.0-change)
	_weather(incoming,change)
	draw_rect(Rect2(0,0,960,55),INK)
	draw_rect(Rect2(0,467,960,73),INK)
	_label(Vector2(480,509),PASSAGES[incoming],17,PAPER,KOREAN,true)
	var visibility: float = smoothstep(0.0,0.14,ratio)*(1.0-smoothstep(0.85,1.0,ratio))
	draw_rect(SCREEN,Color(INK,1.0-visibility))

func _crossing_ground(outgoing: int, incoming: int, scroll: float) -> void:
	# Overlap two crops of the existing ground atlas across a soft diagonal seam.
	var cell: Vector2 = Field.GROUND.get_size()*0.5
	var origin: Vector2 = Field.CELLS[outgoing]*cell + cell*Vector2(0.01,0.26)
	var src := Rect2(origin,cell*Vector2(0.98,0.48))
	draw_texture_rect_region(Field.GROUND,Rect2(-scroll,0,1120,540),src,Color("9ba5b0"))
	var corners := [
		Vector2(560,0),Vector2(1020,0),Vector2(1680,0),
		Vector2(650,540),Vector2(1110,540),Vector2(1680,540)
	]
	for i in 2:
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		for index: int in [i,i+1,i+4,i+3]:
			var p: Vector2 = corners[index]
			points.append(p-Vector2(scroll,0))
			var uv := Vector2(0.01+(p.x-560.0)*0.98/1120.0,0.26+p.y*0.48/540.0)
			uvs.append((Field.CELLS[incoming]+uv)*0.5)
			colors.append(Color(0.66,0.71,0.75,0.0 if index%3 == 0 else 1.0))
		draw_polygon(points,colors,uvs,Field.GROUND)

func _crossing_team(scroll: float, ratio: float) -> void:
	var feet := Vector2(387+ratio*186,298+sin(ratio*TAU)*13)
	var stride: float = (feet.x+scroll)/33.0
	for i in 6:
		var step: int = floori(stride)-i
		var age: float = stride-step
		var mark := Vector2(step*33.0-scroll,298+sin((step*33.0-387.0)/906.0*TAU)*13+(-4 if step%2 else 4))
		draw_line(mark-Vector2(6,0),mark+Vector2(4,0),Color(INK,0.47*(1.0-age/6.0)),4,true)
	Art.shadow(self,feet,27)
	Art.operative(self,feet-Vector2(0,28+absf(sin(stride*PI))*3),floori(stride)%2,game.player.active_weapon_id,95.0/68.0)
	var drone := feet+Vector2(122+12*sin(ratio*TAU),-68+sin(clock*4)*5)
	Art.shadow(self,Vector2(drone.x,feet.y-5),14)
	Art.glow(self,drone,36,Art.MINT,0.4)
	Art.sprite(self,6,drone,47)

func _weather(region: int, opacity := 1.0) -> void:
	var tint: Color = Regions.COLORS[region]
	for i in 55:
		var p: Vector2 = Vector2(193.1*i,76*i) - game.player.position*0.4
		var speed := 5+i%5
		match region:
			Regions.ARCTIC:
				p += Vector2(28*clock+sin(clock+i)*18, clock*speed*7)
				draw_circle(p.posmodv(SCREEN.size),1.1+i%3*0.6,Color(PAPER,0.72*opacity))
			Regions.DESERT:
				p += Vector2(clock*speed*19,sin(i+clock)*7)
				p = p.posmodv(SCREEN.size)
				draw_line(p,p+Vector2(speed*2,1),Color("ffd59f",0.34*opacity),1.4)
			Regions.JUNGLE:
				p += Vector2(-clock*38,clock*speed*24)
				p = p.posmodv(SCREEN.size)
				draw_line(p,p+Vector2(-2,11),Color("befff5",0.29*opacity),1)
			_:
				p += Vector2(sin(clock*0.42+i)*13,-clock*speed)
				draw_circle(p.posmodv(SCREEN.size),0.65+i%3*0.4,Color(tint,(0.3+0.21*sin(clock+i))*opacity))

func _knock() -> void:
	var t: float = game.elapsed
	_weather(game.biome())
	draw_rect(Rect2(0,0,960,60),INK)
	draw_rect(Rect2(0,440,960,100),INK)
	_label(Vector2(44,38),"08    /    SHELTER     +     FIRST CONTACT",15,Art.GOLD)
	var title := "구조대"
	var line := "똑."
	if t >= 6.45:
		title = "통역관 류서린"
		line = "밖에서 두 번 두드린 건 당신이 처음이에요. 제 목소리는 계속 들렸는데."
	elif t >= 4.65:
		title = "통역관 류서린"
		line = "…늦었잖아요."
	elif t >= 2.95:
		title = "문 안쪽"
		line = "똑."
	elif t >= 1.42:
		title = ""
		line = ""
	elif t >= 0.88:
		line = "똑.   똑."
	elif t < 0.45:
		line = ""
	var accent := Art.GOLD if t<2.95 else Art.MINT
	_label(Vector2(480,474),title,14,accent,KOREAN,true)
	_label(Vector2(480,509),line,21,PAPER,KOREAN,true)
	_skip()

func _departure() -> void:
	var t: float = game.elapsed
	var deceived: bool = game.shelter.outcome == game.Shelter.Outcome.DECEIVED
	var alone: bool = game.shelter.outcome == game.Shelter.Outcome.ALONE
	draw_rect(SCREEN,Color("040c17"))
	if t >= game.CODA_START:
		_homecoming(t-game.CODA_START,deceived,alone)
		_skip()
		return
	if t < 10.55:
		var ascent := smoothstep(0.0,10.5,t)
		for i in 98:
			var star := Vector2(fposmod(i*421.3,960),fposmod(i*i*33.73+t*3,540))
			draw_circle(star,0.5+(i%4)*0.26,Color(PAPER,0.3+sin(t+i*1.3)*0.19))
		var center := Vector2(470,1340+ascent*155)
		for i in 12:
			draw_circle(center,1080-i*4,Color(0.23,0.64,0.79,0.025+i*0.005))
		draw_circle(center,1038,Color("2d526b"))
		draw_circle(center+Vector2(0,9),1038,Color("132b42"))
		for i in 6:
			draw_arc(center,1038+i*3,-1.98,-1.18,80,Color(Art.MINT,0.43-i*0.07),1.25,true)
		var craft := Vector2(480,270-116*ascent)
		var scale := 1.0-0.55*ascent
		for side in [-1,1]:
			var jet := craft+Vector2(32*side,44)*scale
			Art.glow(self,jet,37*scale,Art.MINT,0.74)
			draw_line(jet,jet+Vector2(0,scale*(26+sin(t*54)*5)),Art.MINT,3*scale,true)
		Art.sprite(self,28,craft,137*scale)
		draw_rect(Rect2(0,0,960,58),INK)
		draw_rect(Rect2(0,430,960,110),INK)
		_label(Vector2(42,36),"EVAC    /    "+game.callsign(),15,Art.MINT)
		var source := "관제소"
		var line := "통역관 류서린 탑승 확인. 귀환을 허가한다."
		if deceived:
			if t >= 7.15:
				source = "류서린"
				line = "보조석 마이크를 꺼 주세요. 자꾸 제 목소리가 돌아옵니다."
			elif t >= 3.3:
				source = game.callsign()
				line = "보조석 마이크를 꺼 주세요. 자꾸 제 목소리가 돌아옵니다."
		elif alone:
			line = "탑승 인원 한 명. 지구로 복귀한다."
			if t >= 7.15:
				source = "대피소  /  근거리 통신"
				line = "저기요… 방금 이륙한 거예요?"
			elif t >= 3.3:
				source = "드론"
				line = "대피소 안쪽에서 진동이 감지됩니다."
		elif t >= 7.15:
			source = game.callsign()
			line = "6분 뒤에 추락할 우리 목소리야. 응답하지 마. 항로 유지."
		elif t >= 3.3:
			source = "드론"
			line = "지상에서 구조 요청 수신. 발신자는… 우리 구조선입니다."
		_label(Vector2(480,469),source,15,Art.MINT,KOREAN,true)
		_label(Vector2(480,505),line,19,PAPER,KOREAN,true)
		draw_rect(SCREEN,Color(INK,1.0-smoothstep(0.0,0.5,t)+smoothstep(10.0,10.55,t)))
	else:
		var late := t >= 14.1
		var source := "T  +  06:00     /     EARTHBOUND"
		var line := "예정된 추락 시각을 지났습니다. 항로 이상 없음."
		var tint := Art.MINT
		if deceived:
			source = "EARTH ORBIT     /     " + ("CABIN 02" if late else "CONTROL")
			line = "귀환을 환영합니다. 탑승 인원을 보고하십시오."
			tint = Art.PINK if late else Art.MINT
			if late:
				var shake := sin(t*124.0)*9.0
				for i in 7:
					draw_rect(Rect2(240+shake*i,260+i*5,500-17*i,2),Color(tint,0.11))
		elif alone:
			source = "SHELTER     /     " + ("NO CARRIER" if late else "LOCAL")
			line = "…수진 선생님, 저 한 번만 답했는데요." if not late else "마지막 수신 이후  06:00"
			tint = Art.GOLD if not late else DIM
		elif late:
			source = "RYU SEO-RIN     /     FIRST CONTACT"
			line = "토머스 말로는 이게 ‘잘 오셨어요’란 뜻이에요."
		_label(Vector2(480,193),source,17,tint,FACE,true)
		for i in 91:
			var height := 2.0 if alone and late else 2.0+absf(sin(i*5.4+t*3.5)*cos(i*0.13+t))*17.0
			draw_line(Vector2(300+i*4,251-height),Vector2(300+i*4,251+height),Color(tint,0.76),1.7)
		var age := t-(14.1 if late else 10.55)
		_label(Vector2(480,319),line,21,Color(PAPER,smoothstep(0.0,0.27,age)),KOREAN,true)
	_skip()

# A light left on at two very different doors.
func _homecoming(t: float, deceived: bool, alone: bool) -> void:
	var late := t >= 5.0
	var title := "EARTH     /     22:16"
	var source := "윤 대원"
	var line := "아버지, 현관 불은 꺼 두시라니까요."
	var warmth := 1.0
	if alone:
		title = "SHELTER     /     06:00"
		source = "류서린"
		line = "문까지 오는 데 오래 걸리는 사람도 있으니까." if late else "불은 켜 둘게요, 선생님."
		warmth = 1.0-smoothstep(7.6,10.0,t)*0.7
	elif deceived:
		source = "현관 통신기    /    YUN  001" if not late else "같은 시각    /    지구 전역의 수신기"
		line = "아버지. 불 좀 켜 주세요. 집을 못 찾겠어요."
		warmth = smoothstep(2.2,2.6,t)
	elif not game.recorder.fallen.is_empty():
		source = "윤 대원의 아버지" if late else "류서린"
		line = "…먼 길 오셨네. 들어와요. 밖이 춥지요." if late else "아버님, 저는 류서린입니다. 아드님이 저를 찾으러 오셨어요."
	elif late:
		source = "윤 대원의 아버지"
		line = "그래도 켜 놔야지. 멀리서도 여기가 집인 줄 알게."
	_night_sky(t,alone,deceived)
	_porch(t,warmth,alone)
	if not alone and not deceived:
		var gap := 34.0*smoothstep(5.8,7.35,t)
		if gap > 0:
			draw_rect(Rect2(791-gap,147,gap,220),Color("ffdc95"))
			Art.glow(self,Vector2(791-gap*0.5,261),124,Art.GOLD,gap/55.0)
			draw_colored_polygon(PackedVector2Array([Vector2(791-gap,367),Vector2(791,367),Vector2(850,416),Vector2(850-4.8*gap,416)]),Color(Art.GOLD,gap/95.0))
	if alone:
		_weather(Regions.ARCTIC)
	else:
		_weather(Regions.JUNGLE,0.72)
	draw_rect(Rect2(0,0,960,59),INK)
	draw_rect(Rect2(0,416,960,124),INK)
	var tint := Art.PINK if deceived and late else Art.GOLD
	_label(Vector2(42,38),title,15,tint)
	var opacity := smoothstep(0.0,0.4,t-5.0 if late else t)
	_label(Vector2(480,459),source,15,Color(tint,opacity),KOREAN,true)
	_label(Vector2(480,500),line,21,Color(PAPER,opacity),KOREAN,true)
	draw_rect(SCREEN,Color(INK,1.0-smoothstep(0.0,0.9,t)+smoothstep(9.4,10.0,t)))

func _night_sky(t: float, ice: bool, spread: bool) -> void:
	for y in 48:
		draw_rect(Rect2(0,54+y*8,960,8),Color("08162e").lerp(Color("5397ac"),float(y)/54))
	var moon := Vector2(155,132) if ice else Vector2(256,115)
	Art.glow(self,moon,95,Color("9de8ff"),0.39)
	draw_circle(moon,33,Color("a6cada"))
	draw_circle(moon-Vector2(12,6),32,Color("23405c"))
	for i in 84:
		var pt := Vector2(fmod(i*143.6,530.0),60+fmod(37.97*i,193.0))
		draw_circle(pt,0.65+i%2*0.42,Color(PAPER,0.47+sin(i+t)*0.19))
	if ice:
		for i in 8:
			var pos := Vector2(i*71,290+cos(i*2)*29)
			Art.sprite(self,18,pos,242,Color("6085a7"))
		for i in 4:
			Art.sprite(self,19,Vector2(45+i*142,295+sin(i*5)*42),211,Color("597799"))
		return
	for depth in 2:
		for i in 11:
			var x := i*58.0-25.0+depth*22.0
			var y := 182.0+sin(i*3.8+depth*6.8)*42.0+depth*72.0
			var paint := Color("142e45") if depth == 0 else Color("0c2134")
			draw_rect(Rect2(x,y,48,278),paint)
			draw_rect(Rect2(x+7,y-9,27,9),paint)
			draw_line(Vector2(x+13,y),Vector2(x+13,y-27),paint,2)
			draw_circle(Vector2(x+13,y-27),1.5,Color(Art.PINK,0.6+0.3*sin(i+t*2)))
			for j in 32:
				var lit := (i*29+j*31+depth)%11 < 2
				var reached := spread and t > 5.0+(10-i)*0.22+(j%7)*0.18
				var point := Vector2(x+6+(j%4)*10,y+10+floori(j/4.0)*17)
				if lit or reached:
					draw_rect(Rect2(point,Vector2(6,8)),Color(Art.GOLD,0.9) if reached else Color("6395a6"))
	draw_rect(Rect2(0,354,572,65),INK)
	draw_rect(Rect2(0,323,570,6),INK)
	for i in 8:
		draw_rect(Rect2(14+i*70,325,5,31),INK)

func _porch(t: float, power: float, ice: bool) -> void:
	var lamp := Vector2(686,106)
	var wall := Color("243849") if not ice else Color("4e6d86")
	draw_rect(Rect2(475,60,485,310),wall)
	draw_rect(Rect2(475,60,23,313),INK)
	for j in 13:
		draw_line(Vector2(500,74+j*23),Vector2(960,74+j*23),Color(INK,0.37),2)
	draw_rect(Rect2(427,59,533,29),INK)
	draw_rect(Rect2(567,134,238,241),Color("101e2a"))
	draw_rect(Rect2(581,147,210,226),Color("263340"))
	draw_rect(Rect2(598,162,176,104),INK,false,3)
	draw_rect(Rect2(598,278,176,84),INK,false,3)
	draw_rect(Rect2(624,182,124,47),INK)
	draw_rect(Rect2(629,187,114,37),Color(Art.GOLD,power*0.45))
	for i in 5:
		draw_rect(Rect2(626,188+i*8,119,3),INK)
	draw_rect(Rect2(743,240,14,41),INK)
	draw_rect(Rect2(725,250,33,6),DIM)
	draw_rect(Rect2(829,220,28,46),INK)
	draw_circle(Vector2(843,250),4,Art.MINT if ice else Art.GOLD)
	_label(Vector2(846,196),"08" if ice else "507",22,Color("aec7d2"),FACE,true)
	draw_rect(Rect2(0,370,960,48),Color("466885") if ice else Color("0a1827"))
	draw_rect(Rect2(546,367,282,17),Color("122434"))
	var beam := PackedVector2Array([lamp-Vector2(33,0),lamp+Vector2(33,0),Vector2(864,371),Vector2(510,371)])
	draw_colored_polygon(beam,Color(Art.GOLD,0.13*power))
	Art.glow(self,lamp,154,Art.GOLD,0.7*power)
	Art.glow(self,lamp,58,Art.GOLD,0.84*power)
	draw_rect(Rect2(645,91,82,18),INK)
	draw_rect(Rect2(652,97,68,8),Color("3e4441").lerp(Color("ffebb2"),power))
	for n in 20:
		var x := 649+sin(n*11+t)*62
		draw_rect(Rect2(x,386+n*1.6,18+n*3,1.2),Color(Art.GOLD,0.25*power))
	if ice:
		Art.sprite(self,18,Vector2(470,374),183,Color("95adc6"))
		Art.sprite(self,17,Vector2(930,362),194,Color("a2c4d4"))
