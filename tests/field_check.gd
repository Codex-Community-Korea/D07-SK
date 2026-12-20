extends Node

# Run after importing the project with godot --headless res://tests/field_check.tscn.
const Mission = preload("res://expedition/mission.tscn")
const Regions = preload("res://expedition/regions.gd")
var failures := 0
var game

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
	else:
		print("PASS ",label)

func _ready() -> void:
	game = Mission.instantiate()
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	call_deferred("_run")

func _run() -> void:
	check(get_tree().paused, "title waits for player")
	game.advance_intro()
	for chapter in 4:
		check(game.state == game.State.STORY and game.chapter == chapter, "prologue %d" % (chapter+1))
		game.tick_intro(game.CHAPTER_LENGTH)
	check(game.state == game.State.LANDING and not game.player.visible, "landing starts after the prologue")
	game.tick_intro(game.LANDING_LENGTH)
	check(game.state == game.State.GUIDE and get_tree().paused and game.player.visible, "first contact waits for guide dismissal")
	var display = game.get_node("HUD/Display")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_H
	key.pressed = true
	display._input(key)
	check(game.state == game.State.ACTIVE and not get_tree().paused, "guide closes")
	display._input(key)
	check(get_tree().paused and game.state == game.State.GUIDE and not game.first_contact, "H opens regional guide safely")
	display._input(key)
	game.state = game.State.PAUSED
	get_tree().paused = true
	display._input(key)
	display._input(key)
	check(game.state == game.State.PAUSED and get_tree().paused, "guide preserves previous pause")
	game.begin()
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(_reachable(), "all interactables reachable from spawn")
	check(game.player.current_health == 5, "full health")
	var enemies := get_tree().get_nodes_in_group("enemies")
	print("Active map has ", enemies.size(), " creatures")
	var carriers := enemies.filter(func(e): return e.carrier)
	var stalkers := enemies.filter(func(e): return e.region == Regions.FOREST and not e.carrier)
	check(not carriers.is_empty() and not stalkers.is_empty(), "both forest species spawn")
	if failures:
		get_tree().quit(failures)
		return
	var carrier = carriers[0]
	var stalker = stalkers[0]
	carrier.position = Vector2(160,0)
	stalker.position = Vector2(70,0)
	carrier.take_damage(3)
	check(game.clouds.size() == 1,"carrier leaves a single cloud")
	Input.action_press("gravity_burst")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("gravity_burst")
	for i in 20:
		await get_tree().physics_frame
	check(game.burst_cd > 2 and stalker.position.x > 90, "burst pushes the stalker")
	check(stalker.current_health == 1, "spore damage on enemy")
	game.player.immunity = 0
	game.player.position = Vector2(160,0)
	game._update_clouds(1.0)
	check(game.player.current_health == 4,"spore damage on player")
	game._update_clouds(6.0)
	check(game.clouds.is_empty(), "cloud expires")
	game._interact(Vector2(-385,194))
	check(game.player.current_health == 5, "medkit restores health")
	game._interact(Vector2(124,76))
	check(game.drone,"drone link")
	game._interact(Vector2(265,137))
	check(game.player.boost > 0, "pulse overcharge")
	game._interact(game.RELAY)
	check(game.state == game.State.ACTIVE,"early relay stays locked")
	game.player.position = game.LOG_A
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	check(game.logs.size() == 1 and game.objective() == game.LOG_B, "E recovers first log")
	game.player.immunity = 0
	game.player.take_damage(5)
	check(get_tree().paused and game.state == game.State.KIA, "KIA stops run")
	game.redeploy()
	await get_tree().process_frame
	check(game.player.current_health == 5 and RunState.operative_number == 2, "new operative")
	check(not game.drone and game.player.boost == 0 and game.clouds.is_empty(), "temporary equipment resets")
	check(game.logs.size() == 1 and game.LOG_A not in game.sites, "log persists exactly once")
	_verify_regions()
	game._interact(game.LOG_B)
	check(game.objective() == game.RELAY, "both logs reveal the relay")
	game._interact(game.RELAY)
	check(game.state == game.State.COMPLETE and get_tree().paused, "mission accomplished")
	get_tree().quit(failures)

func _verify_regions() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	for region in 4:
		var local := enemies.filter(func(e): return e.region == region and not e.is_queued_for_deletion())
		check(not local.is_empty(), "population in " + Regions.NAMES[region])
		if local.is_empty():
			continue
		var beast = local[0]
		game.player.position = beast.position + Vector2.RIGHT*150
		beast.phase = 0
		var move: Vector2 = beast._hunt(0.01,150)
		match region:
			Regions.ARCTIC:
				beast._hunt(0.7,150)
				check(beast._hunt(0.01,150).x > 500, "wolf telegraphs and charges")
			Regions.DESERT:
				game.player.immunity = 0
				game.player.position.y += 90
				beast._hunt(1.0,175)
				check(beast.impact > 0 and game.player.current_health == 5, "scorpion strikes old position")
			Regions.JUNGLE:
				check(absf(move.y) > 90, "mantis flanks")
		var sign_x := 1 if region % 2 else -1
		var sign_y := 1 if region >= 2 else -1
		beast.position = Regions.CENTER + Vector2(sign_x,sign_y)*31
		game.player.position = Regions.CENTER - Vector2(sign_x,sign_y)*45
		beast.awake = true
		beast.windup = 0.3
		beast.apply_knockback(Vector2(-sign_x,-sign_y).normalized(),4500)
		beast._physics_process(1.0/60)
		check(Regions.at(beast.position) == region and not beast.awake and beast.windup == 0 and beast.rush == 0, "border stops chase, attack and knockback in " + Regions.NAMES[region])

# Flood-fill a grid with a clearance larger than the player's collision radius.
func _reachable() -> bool:
	var blocked := {}
	for body in game.get_node("Forest").get_children():
		if not body is StaticBody2D:
			continue
		var half: Vector2 = body.get_child(0).shape.size / 2
		var low: Vector2 = ((body.position-half-Vector2(18,18))/16).ceil()
		var high: Vector2 = ((body.position+half+Vector2(18,18))/16).floor()
		for x in range(low.x,high.x+1):
			for y in range(low.y,high.y+1):
				blocked[Vector2i(x,y)] = true
	var cells := [Vector2i.ZERO]
	var reached := {Vector2i.ZERO:true}
	while cells.size():
		var current: Vector2i = cells.pop_back()
		for dir in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = current + dir
			if next not in blocked and next not in reached and Regions.WORLD.has_point(Vector2(next)*16.0):
				cells.append(next)
				reached[next] = true
	for point in game.sites:
		if Vector2i((point / 16).round()) not in reached:
			print("Blocked ",point)
			return false
	return true
