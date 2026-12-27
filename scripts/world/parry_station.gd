class_name ParryStation
extends Node3D

@export var emitter_dummy_path: NodePath
@export var fire_interval: float = 1.8
@export var windup_duration: float = 0.45
@export var orb_speed: float = 9.0

@onready var pad_area: Area3D = $PadArea
@onready var pad_mesh: CSGBox3D = $PadVisual
@onready var charge_orb: MeshInstance3D = $ChargeOrb

var _active_player: PlayerController = null
var _cycle_timer: float = 0.0
var _windup_timer: float = 0.0
var _winding_up: bool = false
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

	pad_area.body_entered.connect(_on_pad_entered)
	pad_area.body_exited.connect(_on_pad_exited)

func _physics_process(delta: float) -> void:
	if _active_player == null or not is_instance_valid(_active_player):
		_winding_up = false
		charge_orb.visible = false
		return

	if _winding_up:
		_windup_timer -= delta
		charge_orb.visible = true
		var frac: float = clampf(1.0 - (_windup_timer / maxf(0.01, windup_duration)), 0.0, 1.0)
		charge_orb.scale = Vector3.ONE * lerpf(0.25, 1.15, frac)
		if _windup_timer <= 0.0:
			_winding_up = false
			charge_orb.visible = false
			_fire_orb()
			_cycle_timer = fire_interval
	else:
		_cycle_timer -= delta
		if _cycle_timer <= 0.0:
			_winding_up = true
			_windup_timer = windup_duration

func _fire_orb() -> void:
	if _active_player == null or not is_instance_valid(_active_player):
		return
	var origin: Vector3 = charge_orb.global_position
	var target: Vector3 = _active_player.global_position + Vector3(0.0, 1.05, 0.0)
	var dir: Vector3 = (target - origin).normalized()
	var orb: EnemyOrb = EnemyOrb.new()
	var owner_ref: Node = _emitter_target if _emitter_target != null else self
	orb.setup(origin + dir * 0.6, dir * orb_speed, 24.0, Color(1.0, 0.74, 0.22), owner_ref, false)
	get_parent().add_child(orb)
	VfxManager.spawn_burst(get_parent(), origin + dir * 0.4, Color(1.0, 0.76, 0.25), 0.22, 0.85, 0.16)

func _on_pad_entered(body: Node3D) -> void:
	if body is PlayerController and (body as PlayerController).is_multiplayer_authority():
		_active_player = body as PlayerController
		_cycle_timer = 0.45
		_pad_mat.albedo_color = Color(0.24, 0.95, 0.56)
		_pad_mat.emission = Color(0.24, 0.95, 0.56)

func _on_pad_exited(body: Node3D) -> void:
	if body == _active_player:
		_active_player = null
		_winding_up = false
		charge_orb.visible = false
		_pad_mat.albedo_color = Color(0.95, 0.72, 0.18)
		_pad_mat.emission = Color(0.95, 0.72, 0.18)
