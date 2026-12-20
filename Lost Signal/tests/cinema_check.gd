extends SceneTree

# Run with godot --headless --script tests/cinema_check.gd after the first import.
var game
var hud
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error(message)
		failures += 1

func key(code: Key, repeat := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.echo = repeat
	hud._input(event)

func click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = hud.get_global_transform_with_canvas()*at
	event.pressed = true
	hud._input(event)

func _run() -> void:
	game = load("res://expedition/mission.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	hud = game.get_node("HUD/Display")
	await process_frame
	key(KEY_ENTER)
	for section in [game.State.STORY,game.State.BRIEFING]:
		var pages: Array = hud.STORY if section == game.State.STORY else hud.BRIEFING
		for page in pages.size():
			check(game.state==section and game.chapter==page,"Advance one page per deliberate input")
			game.tick_intro(120.0)
			key(KEY_ESCAPE)
			key(KEY_SPACE)
			key(KEY_ENTER,true)
			click(Vector2(380,225))
			click(hud.SKIP.get_center())
			check(game.state==section and game.chapter==page and paused,"No timer, skip, key repeat or unrelated click")
			if page%2 == 0:
				click(hud.NEXT.get_center())
			else:
				key(KEY_ENTER)
	check(game.state==game.State.LANDING and not game.player.visible,"Landing follows final confirmation")
	game.tick_intro(game.LANDING_LENGTH)
	check(game.state==game.State.ACTIVE and not paused and game.player.visible,"Landing completes")
	for stage in [game.Stage.FIRST_TRACE,game.Stage.WRECK,game.Stage.SECOND_TRACE]:
		game._open_stage(stage)
		game.step_index = game.STAGES[stage].steps.size()-1
		game._set_step()
		var history: int = game.radio.history.size()
		var time: float = game.play_time
		game._finish_step()
		check(game.recording.active() and paused,"Playback before crossing")
		var count: int = game.recording.lines.size()
		check(count>=5 and game.radio.history.size()>=history+count,"Recovered lines in journal")
		game.tick_intro(72.0)
		game.arrive()
		check(game.stage==stage and game.recording.index==0 and game.play_time==time,"Read indefinitely with simulation stopped")
		click(hud.NEXT.get_center())
		check(game.recording.index==1,"Next advances one subtitle")
		if stage == game.Stage.WRECK:
			key(KEY_ESCAPE)
		else:
			for i in range(1,count):
				key(KEY_ENTER)
		check(not game.recording.active() and game.state==game.State.TRANSIT and paused,"Resume biome crossing")
		game.tick_intro(game.BIOME_CROSSING)
		check(game.state==game.State.ACTIVE and game.stage==stage+1 and not paused,"Crossing ends on next stage")
		check(not game.radio.room.playing,"Room tone stops with playback")
	for outcome in [game.Shelter.Outcome.RESCUED,game.Shelter.Outcome.DECEIVED,game.Shelter.Outcome.ALONE]:
		game.state = game.State.DEPARTURE
		game.shelter.outcome = outcome
		game.elapsed = 0.0
		paused = true
		game.tick_intro(game.CODA_START+1.0)
		check(game.state==game.State.DEPARTURE and game.radio.room.playing,"Epilogue before report")
		if outcome==game.Shelter.Outcome.ALONE:
			key(KEY_ESCAPE)
		else:
			game.tick_intro(game.DEPARTURE_LENGTH-game.CODA_START)
		check(game.state==game.State.COMPLETE and not game.radio.room.playing,"Report keeps ending and stops ambience")
	paused = false
	game.queue_free()
	await process_frame
	OS.delay_msec(240)
	print("Cinema checks ",checks," failed ",failures)
	quit(1 if failures else 0)
