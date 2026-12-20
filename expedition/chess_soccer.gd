extends Control

const DARK := Color("10202d")
const LIGHT := Color("d7caa9")
const GOLD := Color("ffc56b")
var board: Array = []
var ball := Vector2i(3,3)
var holder := -1
var kick_piece := Vector2i(-1,-1)
var selected := Vector2i(-1,-1)
var turn := 0 # white player, black wizard
var phase := "move"
var trajectory: Array[Vector2i] = []
var status := "네 차례 · 말을 선택해 움직이세요"
var rng := RandomNumberGenerator.new()
const ORIGIN := Vector2(236,72)
const TILE := 57.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	start_game()

func start_game() -> void:
	board.clear()
	for y in 8:
		var row:Array=[]
		for x in 8:row.append("")
		board.append(row)
	var back := ["r","n","b","q","k","b","n","r"]
	for x in 8:
		board[0][x]=back[x];board[1][x]="p"
		board[6][x]="P";board[7][x]=back[x].to_upper()
	ball=Vector2i(3,3);holder=-1;turn=0;phase="move";trajectory.clear()
	status="네 차례 · 말을 선택해 움직이세요"
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("07111c",0.97))
	draw_string(ThemeDB.fallback_font,Vector2(235,39),"CHESS SOCCER   /   THE WIZARD'S CHALLENGE",HORIZONTAL_ALIGNMENT_LEFT,-1,21,GOLD)
	draw_string(ThemeDB.fallback_font,Vector2(236,548),status,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("e2edf1"))
	for y in 8:
		for x in 8:
			var cell:=Vector2i(x,y);var rect:=Rect2(ORIGIN+Vector2(x,y)*TILE,Vector2.ONE*TILE)
			draw_rect(rect,LIGHT if (x+y)%2==0 else Color("60756f"))
			if y==0 and x in [3,4]:draw_rect(rect,Color("e5b95c",0.35))
			if y==7 and x in [3,4]:draw_rect(rect,Color("63d9c5",0.32))
			if cell in trajectory:draw_rect(rect,Color("ffdb70",0.4))
			if cell==selected:draw_rect(rect,Color("66ffdc",0.4))
			if cell==ball:
				draw_circle(rect.get_center(),10,Color("f8fbff"));draw_arc(rect.get_center(),12,0,TAU,20,Color("15252b"),2)
			var piece:String=board[y][x]
			if piece!="":
				var col:=Color("f2e7cc") if piece==piece.to_upper() else Color("342849")
				draw_circle(rect.get_center(),20,col);draw_arc(rect.get_center(),20,0,TAU,24,Color("101a25"),2)
				draw_string(ThemeDB.fallback_font,rect.get_center()+Vector2(-9,7),piece.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("101820") if piece == piece.to_upper() else Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(730,112),"마법사",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("ce9cff"))
	draw_string(ThemeDB.fallback_font,Vector2(730,152),"클릭으로 말 이동",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("d3e1e8"))
	draw_string(ThemeDB.fallback_font,Vector2(730,180),"공을 가진 말은 한 번 더",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("d3e1e8"))
	draw_string(ThemeDB.fallback_font,Vector2(730,208),"클릭한 방향으로 킥",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("d3e1e8"))
	draw_string(ThemeDB.fallback_font,Vector2(730,236),"공 없는 턴엔 인터셉트 시도",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("d3e1e8"))
	draw_string(ThemeDB.fallback_font,Vector2(730,278),"뒤쪽 두 골 칸에 공을 넣으면 승리",HORIZONTAL_ALIGNMENT_LEFT,-1,14,GOLD)
	draw_string(ThemeDB.fallback_font,Vector2(236,570),"클릭 순서 · 말 선택 → 이동 → (보유 시 공의 진행 방향 선택) → 턴 종료",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("a6bbc6"))
	_draw_button(Rect2(730,500,150,46),"TURN END")
	_draw_button(Rect2(30,500,150,46),"EXIT  ·  ESC")

func _draw_button(r:Rect2,t:String)->void:
	draw_rect(r,Color("1b3844"));draw_rect(r,Color("62f0d2"),false,1)
	draw_string(ThemeDB.fallback_font,r.position+Vector2(12,29),t,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("eff9fa"))

func _input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		visible=false;get_tree().paused=false;get_viewport().set_input_as_handled();return
	if not (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):return
	var m:=get_local_mouse_position()
	if Rect2(30,500,150,46).has_point(m):visible=false;get_tree().paused=false;return
	if Rect2(730,500,150,46).has_point(m):_finish_turn();return
	var x:=int((m.x-ORIGIN.x)/TILE);var y:=int((m.y-ORIGIN.y)/TILE)
	if x<0 or x>7 or y<0 or y>7:return
	var c:=Vector2i(x,y)
	if phase=="kick":_kick(c);return
	if phase=="intercept":
		if selected.x<0:
			if board[y][x]!="" and board[y][x]==board[y][x].to_upper():selected=c
		else:_intercept(c)
		queue_redraw();return
	if selected.x<0:
		if board[y][x]!="" and board[y][x] == board[y][x].to_upper() and turn==0 or board[y][x]!="" and board[y][x] == board[y][x].to_lower() and turn==1:selected=c
	else:
		if c==selected:selected=Vector2i(-1,-1)
		elif _legal(selected,c):_move(selected,c)
		elif board[y][x]!="" and ((turn==0 and board[y][x] == board[y][x].to_upper()) or (turn==1 and board[y][x] == board[y][x].to_lower())):selected=c
	queue_redraw()

func _legal(a:Vector2i,b:Vector2i)->bool:
	var p:String=board[a.y][a.x];var dx=b.x-a.x;var dy=b.y-a.y;var ax=absi(dx);var ay=absi(dy)
	if a==b or ((board[b.y][b.x]!="") and ((turn==0 and board[b.y][b.x] == board[b.y][b.x].to_upper()) or (turn==1 and board[b.y][b.x] == board[b.y][b.x].to_lower()))):return false
	match p.to_lower():
		"n":return ax*ay==2
		"k":return max(ax,ay)==1
		"p":return ax==0 and absi(dy)==1 and board[b.y][b.x]==""
		"r":if dx!=0 and dy!=0:return false
		"b":if ax!=ay:return false
		"q":if dx!=0 and dy!=0 and ax!=ay:return false
	return _path_clear(a,b)

func _path_clear(a:Vector2i,b:Vector2i)->bool:
	var dx=signi(b.x-a.x);var dy=signi(b.y-a.y);var p=a+Vector2i(dx,dy)
	while p!=b:
		if board[p.y][p.x]!="":return false
		p+=Vector2i(dx,dy)
	return true

func _move(a:Vector2i,b:Vector2i)->void:
	if board[b.y][b.x]!="":
		var pushed:=_nearest_blank(b,a)
		if pushed.x>=0:board[pushed.y][pushed.x]=board[b.y][b.x]
		if ball==b:holder=-1
	board[b.y][b.x]=board[a.y][a.x];board[a.y][a.x]=""
	if ball==b:holder=turn
	if ball==a:ball=b
	selected=Vector2i(-1,-1)
	if holder==turn:kick_piece=b;phase="kick";status="공을 잡았다 · 킥 방향을 클릭하거나 TURN END"
	else:phase="finish";status="말 이동 완료 · TURN END"
	queue_redraw()

func _nearest_blank(origin:Vector2i,avoid:Vector2i)->Vector2i:
	var q:Array[Vector2i]=[origin];var seen={origin:true}
	while not q.is_empty():
		var c=q.pop_front()
		for d in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var n=c+d
			if n.x<0 or n.x>7 or n.y<0 or n.y>7 or n in seen:continue
			seen[n]=true
			if board[n.y][n.x]=="" and n!=ball:return n
			q.append(n)
	return Vector2i(-1,-1)

func _kick(target:Vector2i)->void:
	var piece:String=board[kick_piece.y][kick_piece.x] if kick_piece.x>=0 else ""
	var dx=target.x-ball.x;var dy=target.y-ball.y
	if piece=="":
		status="킥할 말을 선택하세요";return
	var type=piece.to_lower();var ax=absi(dx);var ay=absi(dy)
	if (type=="r" and dx!=0 and dy!=0) or (type=="b" and ax!=ay) or (type=="q" and dx!=0 and dy!=0 and ax!=ay) or (type=="n" and ax*ay!=2) or (type=="k" and max(ax,ay)>1) or (type=="p" and (dx!=0 or ay>1)):
		status="이 말의 이동선으로 공을 차세요";return
	var step:=Vector2i(signi(dx),signi(dy));var c:=ball+step;trajectory.clear()
	while c.x>=0 and c.x<8 and c.y>=0 and c.y<8 and board[c.y][c.x]=="":trajectory.append(c);c+=step
	if trajectory.is_empty():status="공이 막혔어요";return
	ball=trajectory.back();holder=0
	var scorer:=0 if piece==piece.to_upper() else 1
	if (scorer==0 and ball.y==0 and ball.x in [3,4]) or (scorer==1 and ball.y==7 and ball.x in [3,4]):status="골!"
	elif scorer==0:status="킥 완료 · 턴 종료를 눌러 마법사 차례로";turn=0;phase="finish"
	else:phase="intercept";turn=0;status="마법사가 찼습니다 · 궤적 위 말을 선택해 인터셉트하거나 TURN END"
	queue_redraw()

func _finish_turn()->void:
	if turn==0 and phase=="intercept":
		ball=trajectory.back();holder=1;trajectory.clear();phase="move";status="인터셉트 종료 · 마법사가 공을 가졌습니다"
		queue_redraw();return
	if turn==0:
		if phase=="move" and holder!=0:status="말을 먼저 움직이세요";return
		turn=1;phase="move";status="마법사가 생각 중…";queue_redraw();await get_tree().create_timer(0.35).timeout;_wizard_turn()
	else:turn=0;phase="move";status="네 차례 · 말을 선택해 움직이세요"
	queue_redraw()

func _wizard_turn()->void:
	var moves:Array=[]
	for y in 8:
		for x in 8:
			if board[y][x] == board[y][x].to_lower():
				for yy in 8:
					for xx in 8:
						var a=Vector2i(x,y);var b=Vector2i(xx,yy)
						if _legal(a,b):moves.append([a,b])
	if moves.is_empty():status="마법사가 수를 찾지 못했습니다";turn=0;return
	moves.sort_custom(func(a,b):return _score(a[0],a[1])>_score(b[0],b[1]))
	var choice=moves[0];_move(choice[0],choice[1])
	if phase=="kick":
		kick_piece=choice[1]
		var dirs=[Vector2i(0,1),Vector2i(1,0),Vector2i(0,-1),Vector2i(-1,0),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]
		var best:Vector2i=ball
		for d in dirs:
			var c=ball+d
			while c.x>=0 and c.x<8 and c.y>=0 and c.y<8 and board[c.y][c.x]=="":
				if c.y==7 and c.x in [3,4]:best=c
				c+=d
		if best!=ball:_kick(best)
	if phase!="intercept":phase="move"
	turn=0
	if ball.y==7 and ball.x in [3,4]:status="마법사 득점!"
	elif phase!="intercept":status="마법사가 움직였습니다 · 네 차례"
	queue_redraw()

func _score(a:Vector2i,b:Vector2i)->float:
	var s:=rng.randf();if b==ball:s+=100
	if ball.y>4 and b.y>4:s+=float(b.y)*2
	if board[b.y][b.x]!="":s+=8
	return s

func _intercept(c:Vector2i)->void:
	if c not in trajectory:status="인터셉트 위치는 공의 궤적 위여야 합니다";return
	var distance:=trajectory.find(c)+1;var chance:=clampf(0.20+distance*0.10,0.2,0.85)
	if not _legal(selected,c):status="선택한 말이 그 칸으로 이동할 수 없습니다";return
	board[c.y][c.x]=board[selected.y][selected.x];board[selected.y][selected.x]=""
	if rng.randf()<chance:ball=c;holder=0;status="인터셉트 성공!"
	else:ball=trajectory.back();holder=1;status="인터셉트 실패 · 마법사가 공을 가졌습니다"
	phase="finish";turn=0;trajectory.clear();queue_redraw()
