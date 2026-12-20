extends RefCounted

# Each record plays while its biome is still loaded, before the crossing.
const Art = preload("res://expedition/art.gd")
const DARK := Color("040c15")
const STEEL := Color("24394b")
const DISTRESS := "우현에 불이 붙었다. 여기는 지구 대표단 수송선. 제발, 누가 좀…"
const PILOT := "조종사 이도현"
const MEDIC := "의무관 한수진"
const INTERPRETER := "통역관 류서린"
var lines: Array = []
var title := ""
var index := 0
var time := 0.0

func active() -> bool:
	return not lines.is_empty()

func clear() -> void:
	lines.clear()
	index = 0
	time = 0.0

func begin(game) -> void:
	clear()
	match game.stage:
		game.Stage.FIRST_TRACE:
			title = "01    /    SUIT RECORDER      +      YUN   001"
			var survived: bool = game.recorder.fallen.is_empty()
			lines = [
				["드론  /  개인 녹음", "윤 대원의 헬멧에서 전송하지 않은 음성 편지 한 통을 찾았습니다." if not survived else "윤 대원, 헬멧에 전송하지 않은 음성 편지가 한 통 남아 있습니다."],
				["윤  /  출발 전날", "아버지, 현관 불은 이제 꺼 두세요. 저 눈 감고도 집 찾아가요."],
				["윤  /  출발 전날", "…아, 됐다. 이건 지워 줘. 돌아가서 직접 말할래."],
				[game.callsign(), "그건 어젯밤에 지웠어. 네가 그걸 어떻게…" if survived else "잠깐. 윤 대원 채널에 누가 또 들어왔어."],
				["YUN  /  001     실시간 수신", "아버지. 불 좀 켜 주세요. 집을 못 찾겠어요."]
			]
		game.Stage.WRECK:
			title = "02    /    FLIGHT DECK      +      14:02"
			lines = [
				[MEDIC,"도현 씨, 방금 살려 달라고 한 사람… 목소리가 꼭 도현 씨 같았어요."],
				[PILOT,"조난선, 여기는 지구 대표단. 창밖에 뭐가 보입니까?"],
				["조난 주파수","…창밖에 뭐가 보입니까?"],
				[MEDIC,"우리 말을 그대로 따라 해요. 그래도 내려갈 거예요?"],
				[PILOT,"수진아, 저게 진짜 사람이면? 우린 저 사람을 두고 가는 거야."],
				["이도현  /  14시 08분",DISTRESS]
			]
		game.Stage.SECOND_TRACE:
			title = "03    /    FIELD HOSPITAL      +      02:17"
			lines = [
				[INTERPRETER,"선생님, 제 어깨 잡으세요. 저기 불 켜진 데까지만 같이 가요."],
				[MEDIC,"문 잠가, 서린아. 유리 너머에 누가 있어."],
				["문밖  /  이도현","수진아, 문 좀 열어 줘. 나야. 추워."],
				[MEDIC,"도현 씨 눈은 내가 감겨 줬어. 서린아, 나 좀 봐. 문에서 떨어져."],
				[MEDIC,"뒤로 나가. 눈길에선 그 주황색 목도리 풀지 말고. 내가 찾기 쉽게."],
				[INTERPRETER,"대피소에서 기다릴게요. 문까지 오래 걸려도 괜찮아요."],
				[MEDIC,"서린아, 무전은 믿지 마. 문을 두 번 두드리면 한 번만 답해."]
			]
		_:
			return
	game.radio.cut()
	game.radio.room_tone(game.stage == game.Stage.SECOND_TRACE)
	# Skipping the scene still leaves every recovered line in the field journal.
	for line in lines:
		game.radio.receive(game.stage,line[0],line[1],4.0,false)

func advance(game, skip: bool) -> void:
	game.radio.impact.stop()
	game.radio.receiver.stop()
	index += 1
	if skip or index >= lines.size():
		game.radio.room.stop()
		clear()

func tick(game, delta: float) -> void:
	time += delta
	var before: float = game.elapsed-delta
	if before < 0.18 and game.elapsed >= 0.18:
		if _intercepted(game):
			game.radio.echo()
		elif index == 0:
			game.radio.play_signature()

func _intercepted(game) -> bool:
	return (game.stage == game.Stage.FIRST_TRACE and index == 4) or (game.stage in [game.Stage.WRECK,game.Stage.SECOND_TRACE] and index == 2)

func draw(hud) -> void:
	var game = hud.game
	var age: float = game.elapsed
	var tint := Art.GOLD
	var label := title
	hud.draw_rect(hud.SCREEN,DARK)
	match game.stage:
		game.Stage.FIRST_TRACE:
			_suit(hud,age)
		game.Stage.WRECK:
			tint = Art.MINT
			var bank := 0.0
			var fire := 0.0
			if index == 4:
				bank = smoothstep(0.0,3.1,age)
			elif index == 5:
				label = "02    /    FLIGHT DECK      +      14:08"
				bank = 1.0
				fire = smoothstep(0.0,0.54,age)
				tint = Art.PINK
			cockpit(hud,time,bank,fire)
			if index in [1,4]:
				portrait(hud,1,smoothstep(0.0,4.0,age))
		game.Stage.SECOND_TRACE:
			tint = Art.MINT
			_infirmary(hud,age)
	if _intercepted(game):
		tint = Art.PINK
		var noise := 1.0-smoothstep(0.0,0.8,age)
		for i in 19:
			var x := fposmod(98.0*i+floorf(age*18)*113.0,940.0)
			hud.draw_rect(Rect2(x,68+i*17,38+17*(i%7),1+i%4),Color(tint,noise*0.63))
	hud.draw_rect(Rect2(0,0,960,59),hud.INK)
	hud.draw_rect(Rect2(0,413,960,127),hud.INK)
	hud._label(Vector2(42,38),label,15,tint)
	hud._segments(Vector2(0,413),960,lines.size(),index,tint)
	hud._label(Vector2(42,458),lines[index][0],16,tint,hud.KOREAN)
	hud._label(Vector2(42,496),lines[index][1],19,hud.PAPER,hud.KOREAN)
	hud._next_page(tint,false)
	hud._skip()
	hud.draw_rect(hud.SCREEN,Color(DARK,1.0-smoothstep(0.0,0.35,time)))

# A soft edge on the portrait keeps the cabin or the ward in view.
static func portrait(hud, cell: int, drift: float, top := 41.0) -> void:
	var x := -56.0+drift*12.0
	var size := 445.0+drift*11.0
	var src := hud.CREW.get_size() as Vector2
	var rect := Rect2(Vector2(cell*src.x/3,0),Vector2(src.x/3,src.y)).grow(-2)
	hud.draw_texture_rect_region(hud.CREW,Rect2(x,top,size,size),rect,Color("c8dce5"))
	for i in 24:
		var a := float(i)/24.0
		hud.draw_rect(Rect2(x+size-144+6*i,top,6.5,size),Color(DARK,a*a))
		hud.draw_rect(Rect2(x+size+6*i-0.5,top,6.5,size),Color(DARK,(1.0-a)*(1.0-a)))

func _suit(hud, age: float) -> void:
	var live := index == 4
	var tint := Art.PINK if live else Art.MINT
	portrait(hud,0,smoothstep(0.0,13.0,time))
	var origin := Vector2(643,242)
	Art.glow(hud,origin,211,tint,0.17)
	for i in range(-5,6):
		hud.draw_line(origin+Vector2(-188,i*16),origin+Vector2(188,i*16),Color(tint,0.085))
	for i in range(-11,12):
		hud.draw_line(origin+Vector2(i*16,-80),origin+Vector2(i*16,80),Color(tint,0.085))
	hud._label(origin-Vector2(188,106),"YUN   /   001",17,hud.PAPER)
	hud._label(origin+Vector2(106,-106),"LIVE" if live else "LOCAL",16,tint)
	var silence := index == 3
	for i in 125:
		var amp := absf(sin(0.055*i)*sin(i*0.29+age*2.5)*sin(i*0.85-age*3.8))
		var h := 1.0 if silence else 2.0+70.0*amp
		var x := origin.x-186.0+3.0*i
		hud.draw_line(Vector2(x,242-h),Vector2(x,242+h),Color(tint,0.9 if not silence else 0.22),1.7)
	var cursor := origin.x-188+fmod(age*95.0,376.0)
	hud.draw_line(Vector2(cursor,162),Vector2(cursor,322),Color(hud.PAPER,0.55),1.2)
	hud._label(origin+Vector2(-188,114),"발신 위치 미상" if live else "개인 보관함    /    전송 이력 없음",15,tint,hud.KOREAN)
	if live:
		for i in 9:
			var y := 80+fposmod(i*71+floorf(time*10)*27,309.0)
			hud.draw_rect(Rect2(0,y,362,2+i%3),Color(tint,0.13))

# The distress call in the prologue and the last seconds of flight share this view.
static func cockpit(hud, t: float, bank: float, fire: float) -> void:
	hud.draw_rect(hud.SCREEN,DARK)
	var shake := Vector2(sin(t*43),cos(t*36))*3.8*fire
	hud.draw_set_transform(Vector2(480,178)+shake,bank*0.32)
	for n in 164:
		var pos := Vector2(fposmod(n*293.1-t*(1+n%4),1240)-620,fposmod(n*n*21.39,790)-430)
		hud.draw_circle(pos,0.45+0.27*(n%4),Color(hud.PAPER,0.53+0.29*sin(t+n)))
	var planet := Vector2(-70,1026-bank*92)
	for i in range(14,0,-1):
		hud.draw_circle(planet,982+i*3,Color("62dfff",0.012+0.035*(1-i/14.0)))
	hud.draw_circle(planet,982,Color("80dcf7"))
	hud.draw_circle(planet+Vector2(0,4),982,Color("38798f"))
	hud.draw_circle(planet+Vector2(0,12),982,Color("194058"))
	hud.draw_circle(planet+Vector2(0,42),982,Color("102639"))
	for i in 170:
		var arc := fposmod(i*0.581+t*0.008,1.28)-2.19
		var radius := 974.0-fposmod(i*91.57,184.0)
		hud.draw_arc(planet,radius,arc,arc+0.016+(i%8)*0.008,10,Color("a3e2ff",0.06+(i%4)*0.028),1+i%7,true)
	hud.draw_set_transform(Vector2.ZERO)
	var sun := Vector2(669,160-34*bank)
	Art.glow(hud,sun,99,Art.GOLD,0.87)
	Art.glow(hud,sun,43,hud.PAPER,0.75)
	hud.draw_circle(sun,10,Color("fff4ca"))
	hud.draw_line(sun-Vector2(111,0),sun+Vector2(111,0),Color(Art.GOLD,0.43),1.6)
	if fire > 0.0:
		Art.glow(hud,Vector2(852,287),315,Color("ff5528"),fire*1.28)
		for i in 58:
			var age := fposmod(i*0.011+t,0.7)
			var base := Vector2(776+i%7*23,354)
			var pos := base+Vector2(-age*(45+i*3),-age*(410+i*4)+315*age*age)
			hud.draw_line(pos,pos+Vector2(8,14),Color(Art.GOLD,fire*(1.0-age/0.7)),1+i%3,true)
	# Two window ribs, reflected navigation marks and a recessed instrument panel.
	for side in [-1,1]:
		var top := Vector2(480+side*217,-5)
		var foot := Vector2(480+side*335,365)
		hud.draw_line(top,foot,DARK,47,true)
		hud.draw_line(top+Vector2(side*22,0),foot+Vector2(side*22,0),STEEL,5,true)
		hud.draw_line(top-Vector2(side*20,0),foot-Vector2(side*20,0),Color("548597"),3,true)
		for n in 9:
			hud.draw_circle(top.lerp(foot,0.14+n*0.096),3.2,STEEL)
		for n in 6:
			var at := Vector2(480+side*155,132+21*n)
			hud.draw_line(at,at+Vector2(side*(9 if n%2 else 17),0),Color(Art.MINT,0.6),1.5)
	var dash := PackedVector2Array([Vector2(0,273),Vector2(243,320),Vector2(320,289),Vector2(640,289),Vector2(717,320),Vector2(960,273),Vector2(960,540),Vector2(0,540)])
	hud.draw_colored_polygon(dash,DARK)
	hud.draw_polyline(dash,STEEL,7,true)
	var accent := Art.MINT.lerp(Art.PINK,fire)
	var center := Vector2(480,192)
	hud.draw_arc(center,44,0,TAU,68,Color(accent,0.38),1.5,true)
	hud.draw_arc(center,33,0,TAU,62,Color(accent,0.67),1.0,true)
	hud.draw_circle(center,3,accent)
	for side in [-1,1]:
		hud.draw_line(center+Vector2(side*24,0),center+Vector2(side*106,0),accent,1.6)
		for i in 9:
			var pos := Vector2(480+side*162+i*side*26,345-2*i)
			hud.draw_rect(Rect2(pos,Vector2(16,28)),STEEL)
			hud.draw_rect(Rect2(pos,Vector2(16,3)),accent if i<5 else Art.GOLD)
	for i in 51:
		var h := absf(sin(i*1.22+t*6)*cos(i*0.17+t))*14.0
		hud.draw_line(Vector2(380+i*4,325-h),Vector2(380+i*4,325+h),accent,2)
	hud._label(Vector2(480,383),"ENGINE  02    /    FIRE" if fire>0 else "DISTRESS    /    RX",16,accent,hud.FACE,true)

func _infirmary(hud, age: float) -> void:
	var light := Color("76e6c0")
	var door_x := 659
	hud.draw_rect(Rect2(0,0,960,430),Color("0d1c26"))
	# Rain on the far side of a sealed airlock. A figure only appears after the warning.
	hud.draw_rect(Rect2(469,61,380,339),Color("123944"))
	for i in 5:
		Art.sprite(hud,26 if i%2 else 25,Vector2(480+i*97,208+cos(i)*58),297,Color("386874"))
	Art.glow(hud,Vector2(door_x,167),240,light,0.68)
	var seen := 0.0
	if index == 1:
		seen = smoothstep(0.6,2.2,age)
	elif index >= 2:
		seen = 1.0
	if seen > 0:
		var size := 231.0+seen*80.0+sin(time)*1.8
		Art.sprite(hud,2,Vector2(door_x,340-seen*36),size,Color(0.028,0.094,0.12,seen))
	for n in 108:
		var x := 474+fposmod(193.1*n-21*time,367)
		var y := 64+fposmod(76.3*n+time*(176+n%6*30),333)
		hud.draw_line(Vector2(x,y),Vector2(x-2,y+11),Color(light,0.3),1.3)
	hud.draw_rect(Rect2(865,59,95,354),Color("0d1c26"))
	hud.draw_rect(Rect2(446,62,426,343),DARK,false,25)
	hud.draw_rect(Rect2(468,84,382,305),STEEL,false,9)
	hud.draw_rect(Rect2(447,327,423,90),DARK)
	for n in 3:
		hud.draw_rect(Rect2(619+32*n,358,19,5),Art.GOLD if index<2 else Art.PINK)
	hud.draw_rect(Rect2(493,98,332,215),Color(light,0.18),false,1.8)
	for i in 8:
		hud.draw_line(Vector2(885,118+i*15),Vector2(974,118+i*15),STEEL,6)
	if index == 2:
		Art.glow(hud,Vector2(652,199),206,Art.PINK,0.29)
	portrait(hud,2,smoothstep(0.0,10.0,time))
