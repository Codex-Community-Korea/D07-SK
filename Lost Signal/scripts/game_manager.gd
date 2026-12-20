extends Node2D

signal run_started(operative_number: int)

const STALKER_SCENE: PackedScene = preload("res://scenes/enemies/stalker.tscn")

@onready var player: Player = $Player
@onready var health_label: Label = $HUD/Health
@onready var status_label: Label = $HUD/Status
@onready var game_over_label: Label = $HUD/GameOver

var run_over: bool = false


func _ready() -> void:
	player.health_changed.connect(_on_player_health_changed)
	player.died.connect(_on_player_died)
	_on_player_health_changed(player.current_health, player.max_health)
	_update_status()
	_spawn_initial_enemies()
	run_started.emit(RunState.operative_number)


func _input(event: InputEvent) -> void:
	if run_over and event.is_action_pressed("redeploy"):
		get_tree().reload_current_scene()


func _on_player_health_changed(current: int, maximum: int) -> void:
	health_label.text = "VITALS %02d / %02d" % [current, maximum]


func _on_player_died() -> void:
	if run_over:
		return
	run_over = true
	var fallen_number: int = RunState.operative_number
	RunState.operative_number += 1
	status_label.text = "SIGNAL TRACE INTERRUPTED // OPERATIVE #%03d KIA" % fallen_number
	game_over_label.text = "OPERATIVE #%03d // KIA\nPRESS R TO DEPLOY #%03d" % [fallen_number, RunState.operative_number]
	game_over_label.visible = true
	for enemy: Node in get_tree().get_nodes_in_group("enemies"):
		enemy.set_physics_process(false)


func _update_status() -> void:
	status_label.text = "OPERATIVE #%03d // SIGNAL TRACE INCOMPLETE" % RunState.operative_number


func _spawn_initial_enemies() -> void:
	var spawn_positions: Array[Vector2] = [
		Vector2(250.0, 140.0),
		Vector2(-300.0, -170.0),
		Vector2(390.0, -240.0),
	]
	for spawn_position: Vector2 in spawn_positions:
		var stalker: EnemyBase = STALKER_SCENE.instantiate() as EnemyBase
		stalker.position = spawn_position
		add_child(stalker)
