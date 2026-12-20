extends RefCounted

# Only the first operative faces the swarm. All damage still comes from creatures.
const CONTACTS := 47
const LENGTH := 22.0
const INTERVAL := 0.30
var active := false
var countdown := 0.0
var spawned := 0
var next_entry := 0.0
var announced := 0
var drops := 0

func start(game) -> void:
	active = true
	countdown = LENGTH + game.radio.remaining + 0.35
	for packet in game.radio.pending:
		countdown += packet.seconds
	game.sites.erase(game.task.pos)
	game.get_node("Forest").trace(game.player.position,game.player.position,0)
	game.task_running = true

func tick(game, delta: float) -> void:
	countdown -= delta
	if countdown > LENGTH:
		return
	var elapsed := LENGTH-countdown
	if announced == 0:
		announced = 12
		game.say("드론","열둘… 아니, 아직 늘어납니다.",2.4)
		game.rustle.position = game.player.position
		game.rustle.volume_db = -7.0
		game.rustle.play()
	elif announced == 12 and elapsed >= 2.6:
		announced = 24
		game.say("관제소","스물넷. 윤 대원, 당장 철수해! 반복한다. 당장…",3.0)
	elif announced == 24 and elapsed >= 5.8:
		announced = CONTACTS
		game.say("드론","마흔일곱. 퇴로가 막혔습니다.",2.3)
	if countdown <= 0.0:
		active = false
		game.say("드론","접촉이 끊겼습니다. 지금 빠져나가세요.",3.0)
		game._finish_step()
		return
	# Keep a short, visible ring of entry warnings ahead of the next pack.
	if game.pending_spawns.size() < 4 and spawned+game.pending_spawns.size() < CONTACTS:
		var incoming: Array = game._entry_points(5)
		for pos: Vector2 in incoming:
			if spawned+game.pending_spawns.size() >= CONTACTS:
				break
			game.pending_spawns.append(pos)
	if elapsed < 1.85 or game.pending_spawns.is_empty():
		return
	next_entry -= delta
	if next_entry > 0.0:
		return
	var pos: Vector2 = game.pending_spawns.pop_front()
	# Never spawn a creature under a player who dashed into its warning.
	if pos.distance_to(game.player.position) < 145.0:
		return
	spawned += 1
	game._add_enemy(pos,spawned%9 == 0)
	next_entry += INTERVAL

func status() -> String:
	if announced == 0:
		return ""
	return "접근 신호  %02d     /     통신 복구까지  %d초" % [announced,ceili(countdown)]
