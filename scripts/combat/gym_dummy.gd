class_name GymDummy
extends CharacterBody3D

@export var dummy_name: String = "STATIC"
@export var max_health: float = 250.0
@export var reset_after_seconds: float = 1.2
@export var patrol_speed: float = 0.0
@export var patrol_amplitude: float = 0.0
@export var patrol_axis: Vector3 = Vector3.RIGHT
@export var is_heavy: bool = false
## When true a subclass AI drives movement: no auto-respawn, no regen, no idle deceleration.
@export var ai_controlled: bool = false

@export_group("Shared Debuffs (Step 1)")
@export var corruption_duration: float = 6.0
@export var corruption_damage_mult: float = 1.25
@export var boss_milestone_chunk: float = 120.0

var health: float = 250.0
var stagger_timer: float = 0.0
var corruption_time_left: float = 0.0
var poison_total_dps: float = 0.0
var blind_time_left: float = 0.0
var aggro_table: Dictionary = {} # int peer_id -> float threat
var top_threat_peer: int = 0

var _origin_pos: Vector3 = Vector3.ZERO
var _patrol_phase: float = 0.0
var _time_since_hit: float = 10.0
var _time_since_depleted: float = 10.0
var _flash_timer: float = 0.0
var _was_crit: bool = false
var _pos_sync_accum: float = 0.0
var _carry_override_timer: float = 0.0
var _carry_vel: Vector3 = Vector3.ZERO
var _poison_stacks: Array[Dictionary] = []
var _poison_tick_accum: float = 0.0
var _boss_milestone_accum: float = 0.0

var _torso_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _hp_label: Label3D
var _weakpoint_y: float = 1.42
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 20.0) as float

func _ready() -> void:
	add_to_group("dummy")
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8
	platform_floor_layers = 1
	_origin_pos = position
	health = max_health
	_build_capsule()

func _build_capsule() -> void:
	var rad: float = 0.56 if is_heavy else 0.44
	var body_h: float = 2.45 if is_heavy else 2.05
	_weakpoint_y = body_h * 0.68

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = rad
	cap.height = body_h
	col.shape = cap
	col.position = Vector3(0.0, body_h * 0.5, 0.0)
	add_child(col)

	var torso: MeshInstance3D = MeshInstance3D.new()
	var torso_mesh: CylinderMesh = CylinderMesh.new()
	torso_mesh.top_radius = rad
	torso_mesh.bottom_radius = rad
	torso_mesh.height = body_h * 0.58
	torso.mesh = torso_mesh
	torso.position = Vector3(0.0, body_h * 0.44, 0.0)
	_torso_mat = StandardMaterial3D.new()
	_torso_mat.albedo_color = Color(0.45, 0.48, 0.53)
	_torso_mat.roughness = 0.72
	torso.material_override = _torso_mat
	add_child(torso)

	var base_cap: MeshInstance3D = MeshInstance3D.new()
	var sph_bot: SphereMesh = SphereMesh.new()
	sph_bot.radius = rad
	sph_bot.height = rad * 2.0
	base_cap.mesh = sph_bot
	base_cap.position = Vector3(0.0, rad, 0.0)
	base_cap.material_override = _torso_mat
	add_child(base_cap)

	var head: MeshInstance3D = MeshInstance3D.new()
	var sph_head: SphereMesh = SphereMesh.new()
	sph_head.radius = rad
	sph_head.height = rad * 2.0
	head.mesh = sph_head
	head.position = Vector3(0.0, body_h - rad, 0.0)
	_head_mat = StandardMaterial3D.new()
	_head_mat.albedo_color = Color(1.0, 0.68, 0.24)
	_head_mat.emission_enabled = true
	_head_mat.emission = Color(1.0, 0.55, 0.15)
	_head_mat.emission_energy_multiplier = 0.45
	head.material_override = _head_mat
	add_child(head)

	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0.0, body_h + 0.45, 0.0)
	_hp_label.font_size = 34
	_hp_label.outline_size = 7
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_hp_label)
	_update_label()

func _is_authority_host() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func apply_corruption(duration: float = -1.0) -> void:
	if not _is_authority_host():
		return
	var dur: float = duration if duration > 0.0 else corruption_duration
	corruption_time_left = maxf(corruption_time_left, dur)
	_broadcast_status()
	_emit_popup(global_position + Vector3(0.0, 2.6, 0.0), "CORRUPTED (+25%)", Color(0.76, 0.34, 1.0))

func apply_poison_dot(dps: float, duration: float, attacker_peer: int = 0) -> void:
	if not _is_authority_host() or dps <= 0.0 or duration <= 0.0:
		return
	_poison_stacks.append({"dps": dps, "left": duration, "peer": attacker_peer})
	_time_since_hit = 0.0
	_recompute_poison_dps()
	_broadcast_status()
	_emit_popup(global_position + Vector3(0.0, 2.35, 0.0), "POISON +%.0f/s" % dps, Color(0.32, 0.94, 0.42))

func apply_blind(duration: float) -> void:
	if not _is_authority_host() or duration <= 0.0:
		return
	var was_blind: bool = blind_time_left > 0.05
	blind_time_left = maxf(blind_time_left, duration)
	if not was_blind:
		_broadcast_status()
		_emit_popup(global_position + Vector3(0.0, 2.8, 0.0), "BLINDED!", Color(0.62, 0.68, 0.78))

func is_blinded() -> bool:
	return blind_time_left > 0.0

func _recompute_poison_dps() -> void:
	var sum_dps: float = 0.0
	for entry: Dictionary in _poison_stacks:
		sum_dps += float(entry.get("dps", 0.0))
	poison_total_dps = sum_dps

func add_threat(peer_id: int, amount: float) -> void:
	if not _is_authority_host() or peer_id <= 0 or amount <= 0.0:
		return
	var prev: float = float(aggro_table.get(peer_id, 0.0))
	aggro_table[peer_id] = prev + amount
	var next_top: int = get_highest_threat_peer()
	if next_top != top_threat_peer:
		top_threat_peer = next_top
		_broadcast_status()

func get_highest_threat_peer() -> int:
	var best_peer: int = 0
	var best_val: float = -1.0
	for key: Variant in aggro_table.keys():
		var pid: int = int(key)
		var val: float = float(aggro_table[key])
		if val > best_val:
			best_val = val
			best_peer = pid
	return best_peer

func reset_aggro() -> void:
	aggro_table.clear()
	top_threat_peer = 0

func take_damage(amount: float, impulse: Vector3 = Vector3.ZERO, is_crit: bool = false, stagger_sec: float = 0.0, hit_pos: Vector3 = Vector3.ZERO, attacker_peer: int = 0) -> void:
	if not _is_authority_host():
		return
	var final_dmg: float = amount * (1.5 if is_crit else 1.0)
	if corruption_time_left > 0.0:
		final_dmg *= corruption_damage_mult

	var was_alive: bool = health > 0.01
	health = maxf(0.0, health - final_dmg)
	_time_since_hit = 0.0
	_flash_timer = 0.10
	_was_crit = is_crit
	var killed_now: bool = was_alive and health <= 0.01
	if killed_now:
		_time_since_depleted = 0.0
	if stagger_sec > stagger_timer:
		stagger_timer = stagger_sec
	velocity += impulse * (0.45 if is_heavy else 1.0)

	if attacker_peer > 0 and final_dmg > 0.0:
		add_threat(attacker_peer, final_dmg)
		_notify_attacker_momentum(attacker_peer, final_dmg, killed_now)

	var pop_pos: Vector3 = hit_pos if hit_pos != Vector3.ZERO else (global_position + Vector3(0.0, 1.8, 0.0))
	var pop_col: Color = Color(0.82, 0.42, 1.0) if corruption_time_left > 0.0 else (Color(1.0, 0.45, 0.15) if is_crit else Color(0.95, 0.98, 1.0))
	var pop_txt: String = "%d!" % roundi(final_dmg) if is_crit else "%d" % roundi(final_dmg)
	if final_dmg > 0.1:
		_emit_popup(pop_pos, pop_txt, pop_col)
	if stagger_sec > 0.4:
		_emit_popup(global_position + Vector3(0.0, 2.35, 0.0), "STAGGERED!", Color(1.0, 0.85, 0.25))

	_broadcast_status()

func _find_player_by_peer(peer_id: int) -> Node:
	if peer_id <= 0:
		return null
	for p_node: Node in get_tree().get_nodes_in_group("player"):
		if p_node != null and is_instance_valid(p_node) and p_node.get_multiplayer_authority() == peer_id:
			return p_node
	return null

func _notify_attacker_momentum(attacker_peer: int, dealt_dmg: float, killed: bool) -> void:
	var p_node: Node = _find_player_by_peer(attacker_peer)
	if p_node == null:
		return
	if is_heavy and dealt_dmg > 0.0 and boss_milestone_chunk > 1.0:
		_boss_milestone_accum += dealt_dmg
		while _boss_milestone_accum >= boss_milestone_chunk:
			_boss_milestone_accum -= boss_milestone_chunk
			if p_node.has_method("on_server_boss_milestone"):
				p_node.call("on_server_boss_milestone", self)
	if killed and p_node.has_method("on_server_enemy_killed"):
		p_node.call("on_server_enemy_killed", self)

func _emit_popup(pos: Vector3, text: String, color: Color) -> void:
	if multiplayer.has_multiplayer_peer():
		_spawn_popup_rpc.rpc(pos, text, color)
	else:
		_spawn_popup_rpc(pos, text, color)

func set_carry_velocity(target_vel: Vector3, duration: float = 0.12) -> void:
	if not _is_authority_host():
		return
	_carry_vel = target_vel
	_carry_override_timer = maxf(_carry_override_timer, duration)

func is_point_crit(world_hit_pos: Vector3) -> bool:
	return (world_hit_pos.y - global_position.y) >= _weakpoint_y

func _physics_process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_torso_mat.albedo_color = Color(1.0, 0.55, 0.22) if _was_crit else Color(0.95, 0.96, 0.98)
	elif poison_total_dps > 0.0:
		_torso_mat.albedo_color = Color(0.28, 0.78, 0.36)
	elif blind_time_left > 0.0:
		_torso_mat.albedo_color = Color(0.32, 0.35, 0.42)
	elif corruption_time_left > 0.0:
		_torso_mat.albedo_color = Color(0.56, 0.26, 0.78)
	elif stagger_timer > 0.0:
		_torso_mat.albedo_color = Color(1.0, 0.80, 0.22)
	elif health <= 0.01:
		_torso_mat.albedo_color = Color(0.24, 0.26, 0.30)
	else:
		_torso_mat.albedo_color = Color(0.54, 0.46, 0.38) if is_heavy else Color(0.45, 0.48, 0.53)

	if not _is_authority_host():
		return

	var status_dirty: bool = false
	_time_since_hit += delta
	if corruption_time_left > 0.0:
		corruption_time_left = maxf(0.0, corruption_time_left - delta)
		if corruption_time_left <= 0.0:
			status_dirty = true

	if blind_time_left > 0.0:
		blind_time_left = maxf(0.0, blind_time_left - delta)
		if blind_time_left <= 0.0:
			status_dirty = true

	if not _poison_stacks.is_empty():
		var dot_peer: int = 0
		for i: int in range(_poison_stacks.size() - 1, -1, -1):
			var st: Dictionary = _poison_stacks[i]
			if dot_peer == 0:
				dot_peer = int(st.get("peer", 0))
			var left: float = float(st.get("left", 0.0)) - delta
			if left <= 0.0:
				_poison_stacks.remove_at(i)
				status_dirty = true
			else:
				st["left"] = left
		_recompute_poison_dps()
		_poison_tick_accum += delta
		if _poison_tick_accum >= 0.25 and poison_total_dps > 0.0 and health > 0.01:
			var tick_dmg: float = poison_total_dps * _poison_tick_accum
			if corruption_time_left > 0.0:
				tick_dmg *= corruption_damage_mult
			_poison_tick_accum = 0.0
			var was_alive_dot: bool = health > 0.01
			health = maxf(0.0, health - tick_dmg)
			_time_since_hit = 0.0
			var dot_killed: bool = was_alive_dot and health <= 0.01
			if dot_killed:
				_time_since_depleted = 0.0
			if dot_peer > 0:
				_notify_attacker_momentum(dot_peer, tick_dmg, dot_killed)
			status_dirty = true
	else:
		_poison_tick_accum = 0.0

	if health <= 0.01:
		_time_since_depleted += delta
		if _time_since_depleted >= reset_after_seconds and not ai_controlled:
			health = max_health
			position = _origin_pos
			velocity = Vector3.ZERO
			corruption_time_left = 0.0
			stagger_timer = 0.0
			blind_time_left = 0.0
			_poison_stacks.clear()
			poison_total_dps = 0.0
			_carry_override_timer = 0.0
			_boss_milestone_accum = 0.0
			reset_aggro()
			status_dirty = true
	elif _time_since_hit >= 2.8 and health < max_health and not ai_controlled:
		health = minf(max_health, health + max_health * 0.9 * delta)
		status_dirty = true

	if stagger_timer > 0.0:
		stagger_timer = maxf(0.0, stagger_timer - delta)
		if stagger_timer <= 0.0:
			status_dirty = true

	if status_dirty:
		_broadcast_status()

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if _carry_override_timer > 0.0:
		_carry_override_timer = maxf(0.0, _carry_override_timer - delta)
		velocity.x = _carry_vel.x
		velocity.z = _carry_vel.z
	elif blind_time_left > 0.0 and stagger_timer <= 0.0 and health > 0.01:
		var ang_b: float = Time.get_ticks_msec() * 0.006 + float(get_instance_id() % 17)
		velocity.x = cos(ang_b) * 1.4
		velocity.z = sin(ang_b) * 1.4
	elif patrol_amplitude > 0.1 and patrol_speed > 0.1 and stagger_timer <= 0.0 and health > 0.01:
		var ang: float = patrol_speed / patrol_amplitude
		_patrol_phase += ang * delta
		var axis_dir: Vector3 = patrol_axis.normalized()
		var desired_offset: Vector3 = axis_dir * (sin(_patrol_phase) * patrol_amplitude)
		var target_xz: Vector3 = Vector3(_origin_pos.x + desired_offset.x, global_position.y, _origin_pos.z + desired_offset.z)
		var diff: Vector3 = target_xz - global_position
		velocity.x = lerpf(velocity.x, diff.x * 8.0, minf(1.0, delta * 10.0))
		velocity.z = lerpf(velocity.z, diff.z * 8.0, minf(1.0, delta * 10.0))
	elif not ai_controlled:
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 7.5))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 7.5))

	move_and_slide()

	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		_pos_sync_accum += delta
		if _pos_sync_accum >= 0.05:
			_pos_sync_accum = 0.0
			_sync_transform_rpc.rpc(position)

func _broadcast_status() -> void:
	if multiplayer.has_multiplayer_peer():
		_sync_status_rpc.rpc(health, stagger_timer, corruption_time_left, poison_total_dps, blind_time_left, top_threat_peer, _flash_timer > 0.0, _was_crit)
	else:
		_update_label()

@rpc("authority", "call_local", "reliable")
func _sync_status_rpc(new_hp: float, new_stagger: float, new_corruption: float, new_poison_dps: float, new_blind: float, new_top_peer: int, hit_flash: bool, crit_flash: bool) -> void:
	health = new_hp
	stagger_timer = new_stagger
	corruption_time_left = new_corruption
	poison_total_dps = new_poison_dps
	blind_time_left = new_blind
	top_threat_peer = new_top_peer
	if hit_flash:
		_flash_timer = 0.10
		_was_crit = crit_flash
	_update_label()

@rpc("authority", "call_remote", "unreliable_ordered")
func _sync_transform_rpc(new_pos: Vector3) -> void:
	position = new_pos

@rpc("authority", "call_local", "reliable")
func _spawn_popup_rpc(pos: Vector3, text: String, color: Color) -> void:
	VfxManager.spawn_popup(get_parent(), pos, text, color)

func _update_label() -> void:
	if _hp_label == null:
		return
	var tags: String = ""
	if stagger_timer > 0.0:
		tags += " [STAGGER]"
	if corruption_time_left > 0.0:
		tags += " [CORRUPT %.1fs]" % corruption_time_left
	if poison_total_dps > 0.0:
		tags += " [POISON %.0f/s]" % poison_total_dps
	if blind_time_left > 0.0:
		tags += " [BLIND %.1fs]" % blind_time_left
	if top_threat_peer > 0:
		tags += " [AGGRO P#%d]" % top_threat_peer
	_hp_label.text = "%s\n%d / %d%s" % [dummy_name, roundi(health), roundi(max_health), tags]
	if poison_total_dps > 0.0:
		_hp_label.modulate = Color(0.36, 0.96, 0.45)
	elif corruption_time_left > 0.0:
		_hp_label.modulate = Color(0.84, 0.50, 1.0)
	elif stagger_timer > 0.0:
		_hp_label.modulate = Color(1.0, 0.85, 0.25)
	elif blind_time_left > 0.0:
		_hp_label.modulate = Color(0.68, 0.72, 0.80)
	else:
		_hp_label.modulate = Color(0.92, 0.96, 1.0)
