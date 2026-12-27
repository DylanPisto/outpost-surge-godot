class_name NetworkManager
extends Node

const DEFAULT_IP: String = "127.0.0.1"
const DEFAULT_PORT: int = 7777
const MAX_CLIENTS: int = 3 # Host + up to 3 clients = 4 players total

func get_cli_mode() -> String:
	var all_args: PackedStringArray = OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for arg: String in all_args:
		if arg == "--host":
			return "host"
		if arg == "--join":
			return "join"
	return "auto"

func parse_cli_ip() -> String:
	var all_args: PackedStringArray = OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for arg: String in all_args:
		if arg.begins_with("--ip="):
			return arg.trim_prefix("--ip=")
	return DEFAULT_IP

func parse_cli_port() -> int:
	var all_args: PackedStringArray = OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for arg: String in all_args:
		if arg.begins_with("--port="):
			var p: int = arg.trim_prefix("--port=").to_int()
			if p > 0:
				return p
	return DEFAULT_PORT

func host_game(port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, MAX_CLIENTS)
	if err == OK:
		multiplayer.multiplayer_peer = peer
	return err

func join_game(ip: String = DEFAULT_IP, port: int = DEFAULT_PORT) -> Error:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(ip, port)
	if err == OK:
		multiplayer.multiplayer_peer = peer
	return err
