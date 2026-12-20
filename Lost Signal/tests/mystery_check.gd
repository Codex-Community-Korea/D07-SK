extends SceneTree

# Run from the project root with godot --headless --script tests/mystery_check.gd
var game
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func _run() -> void:
	for route in ["ALONE","DECEIVED","RESCUED","RECONSIDER"]:
		root.get_node("RunState").operative_number = 1
		root.get_node("RunState").recovered_logs = 0
		game = load("res://expedition/mission.tscn").instantiate()
		root.add_child(game)
		current_scene = game
		game.begin()
		game._interact(game.SURVEY_SITE)
		game.arrive()
		game._interact(game.LOG_A)
		check(game.incursion.active and game.logs.size()==1,"First search starts the swarm")
		if route == "RECONSIDER":
			_handover()
		else:
			game._update_task(game.incursion.countdown+0.1)
			check(game.state==game.State.TRANSIT and game.recorder.fallen.is_empty(),"Survival advances without a forced KIA")
		_extract(route)
		paused = false
		game.queue_free()
		await process_frame
	OS.delay_msec(240)
	print("Mystery checks ",checks," failed ",failures)
	quit(1 if failures else 0)

func _handover() -> void:
	var recorder = game.recorder
	var radio = game.radio
	var location := Vector2(193,-148)
	var first: String = game.callsign()
	game.player.position = location
	game.player.immunity = 0.0
	game.player.take_damage(99)
	game.redeploy()
	check(not game.incursion.active and game.objective()==location and not game.sites.has(game.task.pos),"Recover the actual casualty first")
	radio.tick(0.1)
	check(radio.current.source==first and game.callsign()!=first,"New operative hears their predecessor")
	game.player.position = location
	recorder.tick(game,0.1)
	check(game.can_recover(),"Body can be searched")
	recorder.recover(game)
	recorder.recover(game)
	check(game.player.parts==1 and game.sites.has(game.task.pos),"Recovery grants one part and restores the task")
	radio.tick(5.0)
	check(radio.current.line.contains("전원 분리"),"Transmitter disconnected")
	radio.tick(5.0)
	check(radio.current.source==first and radio.current.cue==radio.Cue.DISTRESS,"Call continues after disconnect")
	var second: String = game.callsign()
	game._fallen()
	game.redeploy()
	check(game.logs.size()==1 and recorder.first_signal.is_empty() and not game.incursion.active,"No second swarm")
	for caller in [first,second]:
		radio.cut()
		game.play_time += 12.0
		recorder.tick(game,0.1)
		radio.tick(0.1)
		check(radio.current.get("source")==caller,"Different KIA senders")

func _extract(route: String) -> void:
	var door: Vector2 = game.Shelter.DOOR
	var ship: Vector2 = game.Shelter.SHIP
	var contact: Vector2 = game.Shelter.CONTACT
	game._open_stage(game.Stage.RELAY_DEFENSE)
	game.player.position = game.RELAY
	game._interact(game.RELAY)
	check(not game.task_running and not game.sites.has(ship),"Two records required")
	game.logs.append(game.LOG_B)
	game._interact(game.RELAY)
	game._update_task(36.1)
	check(game.objective()==contact and game.sites.has(door) and game.sites.has(ship),"Relay unlocks investigation")
	game.player.position = ship
	game._interact(ship)
	check(game.state==game.State.ACTIVE,"Solo departure requires confirmation")
	if route == "ALONE":
		game._interact(ship)
	else:
		game.player.position = contact
		game.shelter.tick(game,0.1)
		check(game.shelter.confirm_time==0.0,"Leaving cancels confirmation")
		if route != "RESCUED":
			game._interact(contact)
			game._interact(ship)
			check(game.state==game.State.ACTIVE and game.shelter.decoy,"A distant passenger cannot board")
		if route != "DECEIVED":
			game.player.position = door
			game._interact(door)
			check(game.state==game.State.ACTIVE and game.shelter.taps==1,"First knock waits for another input")
			game._interact(door)
			check(game.state==game.State.KNOCK and game.shelter.taps==2,"Second knock starts reply")
			game.tick_intro(2.2)
			check(game.shelter.taps==3,"Single reply")
			game.finish_scene()
			check(game.shelter.answered and not game.shelter.decoy and not game.sites.has(door),"Only the actual survivor follows")
			if route == "RECONSIDER":
				game._fallen()
				game.redeploy()
				check(game.shelter.answered and game.objective()==ship,"Escort checkpoint survives KIA")
		game.player.position = ship
		for i in 90:
			game.shelter.tick(game,0.05)
		game._interact(ship)
	var expected := "RESCUED" if route=="RECONSIDER" else route
	check(game.state==game.State.DEPARTURE and game.Shelter.Outcome.keys()[game.shelter.outcome]==expected,route+" outcome")
	game.finish_scene()
	check(game.state==game.State.COMPLETE,route+" reaches the report")
