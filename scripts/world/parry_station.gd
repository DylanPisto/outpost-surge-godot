class_name ParryStation
extends Node3D

@export var emitter_dummy_path: NodePath
@export var fire_interval: float = 1.8
@export var windup_duration: float = 0.45
@export var orb_speed: float = 9.0

@onready var pad_area: Area3D = $PadArea
@onready var pad_mesh: CSGBox3D = $PadVisual
@onready var charge_orb: MeshInstance3D = $ChargeOrb

var _players_on_pad: Array[PlayerController] = []
var _cycle_timer: float = 0.0
var _windup_timer: float = 0.0
var _winding_up: bool = false
var _orb_seq: int = 0
var _emitter_target: Node3D = null
var _pad_mat: StandardMaterial3D

func _ready() -> void:
	if not emitter_dummy_path.is_empty():
		_emitter_target = get_node_or_null(emitter_dummy_path) as Node3D
	_pad_mat = StandardMaterial3D.new()
	_pad_mat.albedo_color = Color(0.95, 0.72, 0.18)
	_pad_mat.emission_enabled = true
	_pad_mat.emission = Color(0.95, 0.72, 0.18)
	_pad_mat.emission_energy_multiplier = 1.2
	pad_mesh.material = _pad_mat
	charge_orb.visible = false

	pad_area.collision_mask = 3
	pad_area.body_entered.connect(_on_pad_entered)
	pad_area.body_exited.connect(_on_pad_exited)

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _physics_process(delta: float) -> void:
	if not _is_server_or_solo():
		return

	_prune_invalid_players()
	if _players_on_pad.is_empty():
		if _winding_up:
			_winding_up = false
			_set_windup_visual(false, 0.0)
		return

	if _winding_up:
		_windup_timer -= delta
		var frac: float = clampf(1.0 - (_windup_timer / maxf(0.01, windup_duration)), 0.0, 1.0)
		_set_windup_visual(true, lerpf(0.25, 1.15, frac))
		if _windup_timer <= 0.0:
			_winding_up = false
			_set_windup_visual(false, 0.0)
			_fire_orb()
			_cycle_timer = fire_interval
	else:
		_cycle_timer -= delta
		if _cycle_timer <= 0.0:
			_winding_up = true
			_windup_timer = windup_duration

func _prune_invalid_players() -> void:
	for i: int in range(_players_on_pad.size() - 1, -1, -1):
		if not is_instance_valid(_players_on_pad[i]):
			_players_on_pad.remove_at(i)

func _fire_orb() -> void:
	if _players_on_pad.is_empty():
		return
	var target_player: PlayerController = null
	for cand: PlayerController in _players_on_pad:
		if cand != null and is_instance_valid(cand) and not cand.is_wraith_smoke:
			target_player = cand
			break
	if target_player == null:
		return
	var origin: Vector3 = charge_orb.global_position
	var target: Vector3 = target_player.global_position + Vector3(0.0, 1.05, 0.0)
	var dir: Vector3 = (target - origin).normalized()
	if _emitter_target != null and is_instance_valid(_emitter_target) and _emitter_target.has_method("is_blinded") and bool(_emitter_target.call("is_blinded")):
		dir = dir.rotated(Vector3.UP, randf_range(-0.62, 0.62)).rotated(Vector3.RIGHT, randf_range(-0.35, 0.35)).normalized()
	_orb_seq += 1
	var orb_name: String = "Orb_%d" % _orb_seq
	var spawn_pos: Vector3 = origin + dir * 0.6
	var vel: Vector3 = dir * orb_speed
	if multiplayer.has_multiplayer_peer():
		_spawn_orb_rpc.rpc(orb_name, spawn_pos, vel)
	else:
		_spawn_orb_rpc(orb_name, spawn_pos, vel)

func _set_windup_visual(vis: bool, scl: float) -> void:
	if multiplayer.has_multiplayer_peer():
		_sync_windup_rpc.rpc(vis, scl)
	else:
		_sync_windup_rpc(vis, scl)

@rpc("authority", "call_local", "unreliable")
func _sync_windup_rpc(vis: bool, scl: float) -> void:
	charge_orb.visible = vis
	if vis:
		charge_orb.scale = Vector3.ONE * scl

@rpc("authority", "call_local", "reliable")
func _spawn_orb_rpc(orb_name: String, spawn_pos: Vector3, vel: Vector3) -> void:
	var orb: EnemyOrb = EnemyOrb.new()
	orb.name = orb_name
	var owner_ref: Node = _emitter_target if _emitter_target != null else self
	orb.setup(spawn_pos, vel, 24.0, Color(1.0, 0.74, 0.22), owner_ref, false)
	get_parent().add_child(orb)
	VfxManager.spawn_burst(get_parent(), spawn_pos, Color(1.0, 0.76, 0.25), 0.22, 0.85, 0.16)

@rpc("authority", "call_local", "reliable")
func _set_pad_active_rpc(active: bool) -> void:
	if active:
		_pad_mat.albedo_color = Color(0.24, 0.95, 0.56)
		_pad_mat.emission = Color(0.24, 0.95, 0.56)
	else:
		_pad_mat.albedo_color = Color(0.95, 0.72, 0.18)
		_pad_mat.emission = Color(0.95, 0.72, 0.18)

func _on_pad_entered(body: Node3D) -> void:
	if not _is_server_or_solo():
		return
	if body is PlayerController:
		var p: PlayerController = body as PlayerController
		if not _players_on_pad.has(p):
			_players_on_pad.append(p)
		_cycle_timer = 0.45
		if multiplayer.has_multiplayer_peer():
			_set_pad_active_rpc.rpc(true)
		else:
			_set_pad_active_rpc(true)

func _on_pad_exited(body: Node3D) -> void:
	if not _is_server_or_solo():
		return
	if body is PlayerController:
		_players_on_pad.erase(body as PlayerController)
		if _players_on_pad.is_empty():
			_winding_up = false
			_set_windup_visual(false, 0.0)
			if multiplayer.has_multiplayer_peer():
				_set_pad_active_rpc.rpc(false)
			else:
				_set_pad_active_rpc(false)
