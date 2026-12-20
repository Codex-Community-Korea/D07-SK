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
	Regions.DESERT: "사막 너머에서 죽은 조종사가 다시 구조를 요청한다.",
	Regions.JUNGLE: "전지 없는 발신기에서 두 번째 목소리가 들린다.",
	Regions.ARCTIC: "서린이 남긴 마지막 좌표는 설원 한가운데다."
}
const CHAPTERS = preload("res://assets/field/chapters.png")
const CREW = preload("res://assets/field/crew.png")
const MOD_CHOICE_A := Rect2(204,310,262,92)
const MOD_CHOICE_B := Rect2(494,310,262,92)
const SKIP := Rect2(796,16,144,36)
const NEXT := Rect2(748,463,172,49)
const STORY = [
	["01    /    FEDERATION", "첫 수교", "먼 미래, 인류는 우주연맹에 가입했다.",
	"지구가 처음으로 외교 관계를 맺은 곳은 푸른 고리의 행성 토머스였다."],
	["02    /    DEPARTURE", "토머스행 대표단", "통역관 류서린은 출항 전날, 대표단에 토머스의 인사를 가르쳤다.",
	"“문을 두 번 두드리세요. 마지막 한 번은 안에 있는 사람 몫이에요.”"],
	["03    /    DISTRESS", "항로 이탈", "항해 중 조난 신호가 들어왔다. 조종사 이도현은 구조를 위해 기수를 돌렸다.",
	"6분 뒤, 대표단의 함선은 연맹 관할 밖의 이름 없는 행성에 추락했다."],
	["04    /    RESCUE", "구조 명령", "먼저 내려간 정예 선발대마저 연락이 끊겼다.",
	"너는 두 번째 구조대의 첫 대원이다. 살아 있는 사람을 데려와라."]
]
const BRIEFING = [
	["교전 지시", "이 행성의 토착 생물은 모두 적대적이다.",
	"장치를 가동하면 소리를 따라 접근한다."],
	["정찰 드론", "착륙선 동쪽에 우리 정찰 드론이 대기 중이다.",
	"연결하면 적의 접근을 알리고 지도에 위치를 표시한다."],
	["대표단 수색", "조종사와 의무관의 기록에서 생존자를 찾아라.",
	"중계기로 좌표를 전송한 뒤 함께 귀환해라."]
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
	_next_page(accent,false)

func _next_page(accent: Color, landing: bool) -> void:
	draw_rect(NEXT,Color(accent,0.16 if NEXT.has_point(get_local_mouse_position()) else 0.06))
	draw_rect(NEXT,Color(accent,0.6),false)
	_label(Vector2(834,494),"착륙   ENTER" if landing else "다음   ENTER",15,accent,KOREAN,true)

func _briefing() -> void:
	var index: int = game.chapter
	var page: Array = BRIEFING[index]
	var tint: Color = [Art.PINK,Art.MINT,Art.GOLD][index]
	var progress: float = game.elapsed/game.CHAPTER_LENGTH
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
	var segment: float = 594.0/BRIEFING.size()
	for i in BRIEFING.size():
		var x: float = 55.0+segment*i
		draw_rect(Rect2(x,486,segment-7,3),LINE)
		draw_rect(Rect2(x,486,(segment-7)*clampf(index+progress-i,0,1),3),Art.MINT)
	_skip()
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

func _crew_signal(center: Vector2, cell: int, role: String) -> void:
	# Sample the pilot and medic from the same sheet as the operative.
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 56:
		var ray := Vector2.from_angle(i*TAU/56.0)
		points.append(center+ray*63.0)
		uvs.append(Vector2((cell+0.5+ray.x*0.49)/3.0,0.5+ray.y*0.49))
	draw_colored_polygon(points,Color.WHITE,uvs,CREW)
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
	draw_rect(SCREEN,Color("040c17"))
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
		var line := "통역관 류서린 탑승 확인. 전원 안전벨트 착용."
		if t >= 7.15:
			source = "드론"
			line = "…우리 구조선입니다. 아직 보내지 않은 신호예요."
		elif t >= 3.3:
			line = "잠깐. 지상에서 구조선 추락 신호가 들어온다. 발신자는?"
		_label(Vector2(480,469),source,15,Art.MINT,KOREAN,true)
		_label(Vector2(480,505),line,19,PAPER,KOREAN,true)
		draw_rect(SCREEN,Color(INK,1.0-smoothstep(0.0,0.5,t)+smoothstep(10.0,10.55,t)))
	else:
		_label(Vector2(480,210),"DISTRESS SIGNAL    /    "+game.callsign(),16,Art.PINK,FACE,true)
		_label(Vector2(480,284),"T  -  06:00",69,PAPER,FACE,true)
		_label(Vector2(480,330),"조난 신호 발신 예정 시각까지 6분",19,Art.PINK,KOREAN,true)
	_skip()
