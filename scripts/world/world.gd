class_name WorldGym
extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

@onready var players_container: Node3D = $Players
@onready var spawner: MultiplayerSpawner = $MultiplayerSpawner
@onready var network_manager: NetworkManager = $NetworkManager

var _spawn_slots: Array[Vector3] = [
	Vector3(0.0, 0.2, 6.0),
	Vector3(-2.5, 0.2, 6.0),
	Vector3(2.5, 0.2, 6.0),
	Vector3(0.0, 0.2, 8.5),
]
var _spawn_counter: int = 0

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_on_connection_failed)

	var mode: String = network_manager.get_cli_mode()
	var ip: String = network_manager.parse_cli_ip()
	var port: int = network_manager.parse_cli_port()

	if mode == "host":
		var err: Error = network_manager.host_game(port)
		if err == OK:
			_spawn_player(1)
		else:
			push_error("Failed to host ENet server on port %d: %s" % [port, error_string(err)])
	elif mode == "join":
		var err: Error = network_manager.join_game(ip, port)
		if err != OK:
			push_error("Failed to join %s:%d: %s" % [ip, port, error_string(err)])
	else:
		# Standalone F5 / .exe launch: auto-host, or auto-join if localhost:7777 is already running
		var host_err: Error = network_manager.host_game(port)
		if host_err == OK:
			_spawn_player(1)
		else:
			var join_err: Error = network_manager.join_game(ip, port)
			if join_err != OK:
				push_error("Auto host/join failed on port %d: %s" % [port, error_string(join_err)])

func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_spawn_player(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var node: Node = players_container.get_node_or_null(str(peer_id))
	if node != null:
		node.queue_free()

func _on_connection_failed() -> void:
	push_warning("Connection to host failed.")

func _spawn_player(peer_id: int) -> void:
	if players_container.get_node_or_null(str(peer_id)) != null:
		return
	var player_instance: CharacterBody3D = PLAYER_SCENE.instantiate() as CharacterBody3D
	player_instance.name = str(peer_id)
	player_instance.position = _spawn_slots[_spawn_counter % _spawn_slots.size()]
	_spawn_counter += 1
	players_container.add_child(player_instance, true)
