extends Node

# Run after importing the project with godot --headless res://tests/field_check.tscn.
const Mission = preload("res://expedition/mission.tscn")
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
	game.begin()
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(_reachable(), "all interactables reachable from spawn")
	check(game.player.current_health == 5, "full health")
	var enemies := get_tree().get_nodes_in_group("enemies")
	print("Active map has ", enemies.size(), " creatures")
	var carriers := enemies.filter(func(e): return e.carrier)
	var stalkers := enemies.filter(func(e): return not e.carrier)
	check(not carriers.is_empty() and not stalkers.is_empty(), "both species spawn")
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
	game._interact(game.LOG_B)
	check(game.objective() == game.RELAY, "both logs reveal the relay")
	game._interact(game.RELAY)
	check(game.state == game.State.COMPLETE and get_tree().paused, "mission accomplished")
	get_tree().quit(failures)

# Flood-fill a grid with a clearance larger than the player's collision radius.
func _reachable() -> bool:
	var blocked := {}
	for body in game.get_node("Forest").get_children():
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
			if next not in blocked and next not in reached and absi(next.x)<108 and absi(next.y)<72:
				cells.append(next)
				reached[next] = true
	for point in game.sites:
		if Vector2i((point / 16).round()) not in reached:
			print("Blocked ",point)
			return false
	return true
