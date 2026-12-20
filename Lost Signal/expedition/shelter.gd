extends RefCounted

const Art = preload("res://expedition/art.gd")
const DOOR := Vector2(-120,-65)
const CONTACT := Vector2(80,135)
enum Outcome { NONE, DECEIVED, ALONE, RESCUED }

const SHIP := Vector2(-390,190)
const BEATS := [0.45,0.88,2.95]
const LENGTH := 10.8
var answered := false
var decoy := false
var outcome := Outcome.NONE
var confirm_time := 0.0
var pulse_age := 1.0
var hint_time := 2.5
var guest := DOOR
var taps := 0
var stride := 0.0
var facing := 1.0
var side := 1.0
var path: Array[Vector2] = []

func waiting(game) -> bool:
	return game.stage == game.Stage.RELAY_DEFENSE and game.step_index > 0 and not answered

func tick(game, delta: float) -> void:
	follow(game.player.position,delta)
	if not waiting(game):
		return
	if game.player.position.distance_to(SHIP) >= 72.0:
		confirm_time = 0.0
	else:
		confirm_time = maxf(0.0,confirm_time-delta)
	pulse_age += delta
	if taps > 0:
		return
	hint_time -= delta
	if hint_time <= 0.0:
		hint_time = 5.0
		pulse_age = 0.0
		if game.player.position.distance_to(DOOR) < 275.0:
			game.radio.knock(true)
			game.radio.impact.volume_db = -18.0

func recruit(game) -> void:
	decoy = true
	guest = CONTACT
	path = [game.player.position]

func open(game) -> void:
	decoy = false
	answered = true
	guest = DOOR+Vector2(32*side,8)
	facing = -side
	path = [game.player.position]

# Travel along the rescuer's footsteps, including any detour around the ice.
func follow(player: Vector2, delta: float) -> void:
	if not (answered or decoy):
		return
	if path.is_empty() or path.back().distance_to(player) >= 13:
		path.append(player)
	if guest.distance_to(player) < 42:
		path.clear()
		return
	var last := guest
	guest = guest.move_toward(path.front(),235.0*delta)
	if guest == path.front():
		path.pop_front()
	stride += guest.distance_to(last)/11.0
	if absf(guest.x-last.x)>0.1:
		facing = signf(guest.x-last.x)

func draw(game) -> void:
	var time: float = game.elapsed if game.state == game.State.KNOCK else 0.0
	var fraction := 1.0 if answered else smoothstep(3.35,4.65,time)
	var steel := Color("48647b")
	var ink := Color("081b2a")
	var ice := Color("bde2ee")
	var lamp := Art.MINT if fraction > 0 else Art.GOLD
	var center := DOOR-Vector2(0,48)
	Art.shadow(game,DOOR,99)
	for side in [-1,1]:
		Art.sprite(game,17,DOOR+Vector2(side*75,-29),88,Color("91b5c9"))
	game.draw_set_transform(center)
	var hull := PackedVector2Array([Vector2(-77,46),Vector2(-66,-31),Vector2(-40,-56),
		Vector2(40,-56),Vector2(66,-31),Vector2(77,46)])
	game.draw_colored_polygon(hull,ink)
	game.draw_polyline(hull,steel,5,true)
	for side in [-1,1]:
		game.draw_line(Vector2(68*side,42),Vector2(58*side,-27),steel,7)
		for i in 4:
			game.draw_line(Vector2(47*side,10+i*6),Vector2(58*side,10+i*6),steel,2)
		game.draw_line(Vector2(52*side,-13),Vector2(52*side,0),lamp,3)
		Art.glow(game,Vector2(52*side,-6),16,lamp,0.42)
	game.draw_polyline(PackedVector2Array([Vector2(-64,-31),Vector2(-40,-55),Vector2(40,-55),Vector2(64,-31)]),ice,8,true)
	game.draw_rect(Rect2(-40,-31,80,77),steel)
	game.draw_rect(Rect2(-35,-27,70,72),ink)
	if fraction>0.0:
		Art.glow(game,Vector2(0,17),55,Art.GOLD,0.85*fraction)
		game.draw_colored_polygon(PackedVector2Array([Vector2(-31,41),Vector2(31,41),Vector2(55,78),Vector2(-55,78)]),Color(Art.GOLD,0.19*fraction))
	for side in [-1,1]:
		var x: float = side*(17+16*fraction)
		game.draw_rect(Rect2(x-16*(1-fraction),-25,32*(1-fraction),68),Color("344658"))
		game.draw_line(Vector2(x,-17),Vector2(x,34),steel,3)
	if game.step_index == 0:
		# Frost retreats as the power plant heats the sealed door.
		var frost: float = 1.0-game.task_progress()
		game.draw_rect(Rect2(-33,-25,66,68),Color(ice,0.33*frost))
		for i in 9:
			var x := -29+i*7
			var length := (18+((i*17)%29))*frost
			game.draw_colored_polygon(PackedVector2Array([Vector2(x-5,-25),Vector2(x+6,-25),Vector2(x,-25+length)]),Color(ice,0.84*frost))
	for i in 3:
		var color := Art.MINT if i==2 else Art.GOLD
		game.draw_circle(Vector2((i-1)*14,-41),3,color if i<taps else steel)
	game.draw_set_transform(Vector2.ZERO)
	for i in taps:
		var age: float = time-BEATS[i]
		if age>=0 and age<0.64:
			var tint := Art.MINT if i==2 else Art.GOLD
			game.draw_arc(center,8+106*age,0,TAU,56,Color(tint,1.0-age/0.64),2,true)
	if waiting(game) and game.state != game.State.KNOCK:
		if pulse_age < 0.8:
			game.draw_arc(center,8+84*pulse_age,0,TAU,52,Color(Art.GOLD,0.85-pulse_age),2,true)
		var contact := guest if decoy else CONTACT
		_person(game,contact,facing,sin(stride)*1.35,1.0,false)
		if fmod(game.signal_phase,3.2)<0.14:
			game.draw_line(contact-Vector2(16,31),contact+Vector2(20,-31),Color(Art.PINK,0.8),2)
	if fraction <= 0.35:
		return
	var emergence := smoothstep(4.1,5.3,time)
	var feet := guest if answered else DOOR+Vector2(32*side*emergence,-20+28*emergence)
	var bob := sin(stride)*1.35 if answered else 0.0
	_person(game,feet,facing if answered else -side,bob,fraction,true)

func _person(game, feet: Vector2, direction: float, bob: float, fraction: float, scarf: bool) -> void:
	Art.shadow(game,feet,18)
	game.draw_set_transform(feet+Vector2(0,bob),0,Vector2(direction,1))
	Art.sprite(game,3,Vector2(0,-25),60,Color(0.78,0.93,1.35,fraction))
	if not scarf:
		game.draw_set_transform(Vector2.ZERO)
		return
	# A saffron scarf matches the strip of cloth left by the power cells.
	var tail := Vector2(-16,-27+sin(game.signal_phase*4.0)*2)
	game.draw_polyline(PackedVector2Array([tail,Vector2(-6,-38),Vector2(1,-36),Vector2(7,-38)]),Color("d26b24"),3.6,true)
	game.draw_line(Vector2(-6,-39),Vector2(3,-37),Art.GOLD,3,true)
	game.draw_set_transform(Vector2.ZERO)
	Art.glow(game,feet-Vector2(0,20),19,Art.GOLD,0.18)

static func tracks(game, origin: Vector2, destination: Vector2, steps: int) -> void:
	var tangent := origin.direction_to(destination)
	for i in steps:
		var foot := origin.lerp(destination,float(i)/steps) + tangent.orthogonal()*3*(1 if i%2==0 else -1)
		game.draw_line(foot,foot+tangent*6,Color("24394aa0"),3.2,true)
	var cloth := PackedVector2Array([origin-Vector2(8,1),origin+Vector2(0,3),origin+Vector2(11,-3)])
	game.draw_polyline(cloth,Color("dd7631"),4,true)
