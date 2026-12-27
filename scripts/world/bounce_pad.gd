class_name BouncePad
extends Area3D

@export var launch_velocity: Vector3 = Vector3(0.0, 15.5, 0.0)
@export var pad_color: Color = Color(0.18, 0.94, 0.72)

var _cooldowns: Dictionary = {}

func _ready() -> void:
	collision_mask = 3
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	var keys: Array = _cooldowns.keys()
	for k: Variant in keys:
		var t: float = float(_cooldowns[k]) - delta
		if t <= 0.0:
			_cooldowns.erase(k)
		else:
			_cooldowns[k] = t

func _on_body_entered(body: Node3D) -> void:
	if not (body is PlayerController):
		return
	var player: PlayerController = body as PlayerController
	if not player.is_multiplayer_authority():
		return
	var key: int = player.get_instance_id()
	if _cooldowns.has(key):
		return
	_cooldowns[key] = 0.35
	player.apply_bounce_impulse(launch_velocity)
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 0.3, 0.0), pad_color, 0.4, 2.0, 0.26)
