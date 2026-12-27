class_name PlayerController
extends CharacterBody3D

const U := 0.025 # 40 Source-2 units = 1.0 meter

signal hero_changed(hero_id: int)

@export_group("Movement Tuning (Units)")
@export var ground_friction_mult: float = 1.00
@export var air_friction_mult: float = 1.00
@export var slide_friction: float = 0.68
@export var slope_accel_u: float = 980.0
@export var jump_vz_u: float = 420.0
@export var double_jump_vz_u: float = 340.0
@export var dash_speed_u: float = 580.0
@export var ground_dash_dur: float = 0.26
@export var air_dash_speed_u: float = 485.0
@export var air_dash_lift_u: float = 120.0
@export var dash_jump_win_min: float = 0.10
@export var dash_jump_win_max: float = 0.42
@export var dash_jump_h_u: float = 540.0
@export var dash_jump_v_u: float = 385.0
@export var wall_kick_up_u: float = 375.0
@export var wall_kick_away_u: float = 320.0
@export var wall_tangent_boost_u: float = 95.0
@export var max_wall_jumps: int = 2
@export var slide_enter_u: float = 215.0
@export var slide_exit_u: float = 130.0
@export var slide_entry_boost_u: float = 125.0
@export var slide_max_u: float = 1020.0
@export var base_fov: float = 76.0
@export var mouse_sensitivity: float = 0.0022

@export_group("Universal Combat (Abilities Spec)")
@export var melee_cd: float = 1.8
@export var melee_lunge_u: float = 150.0
@export var melee_range_u: float = 120.0
@export var melee_arc_deg: float = 60.0
@export var melee_dmg: float = 48.0
@export var parry_window: float = 0.28
@export var parry_stagger_sec: float = 0.8
@export var parry_whiff_cd: float = 3.5

@export_group("Tank Defense & Bash")
@export var shield_meter_max: float = 500.0
@export var block_arc_deg: float = 120.0
@export var shield_regen_rate: float = 60.0
@export var shield_regen_delay: float = 2.0
@export var shield_break_lockout: float = 4.0
@export var max_sprint_speed_u: float = 320.0
@export var bash_max_speed_ratio: float = 1.5
@export var bash_min_radius_u: float = 100.0
@export var bash_max_radius_u: float = 320.0
@export var bash_min_dmg: float = 40.0
@export var bash_max_dmg: float = 110.0

var hero_id: int = 1 # Start on Phantom (DPS) to test Dash/Slide/Melee/Parry right away, F1/F2/F3 switches live!
var hero: Dictionary = {}

var hp: float = 105.0
var max_hp: float = 105.0
var stamina: float = 4.0
var max_stamina: int = 4
var ammo: int = 36
var max_ammo: int = 36
var reloading: bool = false
var reload_left: float = 0.0
var shot_cd: float = 0.0

var is_sliding: bool = false
var dash_left: float = 0.0
var dash_dir: Vector3 = Vector3.FORWARD
var dash_jump_avail: bool = false
var since_ground_dash: float = 10.0
var air_dash_used: bool = false
var double_jump_used: bool = false
var wall_jumps_used: int = 0
var last_wall_normal: Vector3 = Vector3.ZERO
var coyote_timer: float = 0.0
var land_grace: float = 0.0
var was_slide_air: bool = false

var melee_cd_left: float = 0.0
var parry_window_left: float = 0.0
var parry_cd_left: float = 0.0
var is_blocking: bool = false
var shield_meter: float = 500.0
var block_regen_delay_left: float = 0.0
var block_lockout_left: float = 0.0

var yaw: float = 0.0
var pitch: float = -0.14
var cam_dip: float = 0.0
var fov_pulse: float = 0.0
var shake_amt: float = 0.0
var hitstop_left: float = 0.0
var recoil_pitch: float = 0.0

# Telemetry for Gym HUD
var current_speed_u: float = 0.0
var peak_slide_u: float = 0.0
var last_jump_dist_u: float = 0.0
var last_jump_kind: String = "---"
var last_callout: String = ""
var callout_timer: float = 0.0
var hitmarker_timer: float = 0.0
var crit_hitmarker_timer: float = 0.0
var parry_flash_timer: float = 0.0
var tune_open: bool = false

var _air_start_pos: Vector3 = Vector3.ZERO
var _air_tracking: bool = false
var _air_kind: String = ""
var _spawn_pos: Vector3 = Vector3(-25.0, 0.2, 0.0)

var _col_shape: CollisionShape3D
var _visual_root: Node3D
var _block_barrier: MeshInstance3D
var _parry_aura: MeshInstance3D
var _cam_pivot: Node3D
var _camera: Camera3D

func _ready() -> void:
	add_to_group("player")
	_spawn_pos = position
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.65
	wall_min_slide_angle = deg_to_rad(15.0)

	_col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.75
	_col_shape.shape = cap
	_col_shape.position = Vector3(0, 0.875, 0)
	add_child(_col_shape)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_block_barrier = MeshInstance3D.new()
	var b_box := BoxMesh.new()
	b_box.size = Vector3(1.5, 1.4, 0.08)
	_block_barrier.mesh = b_box
	var b_mat := StandardMaterial3D.new()
	b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b_mat.albedo_color = Color(0.32, 0.85, 1.0, 0.38)
	b_mat.emission_enabled = true
	b_mat.emission = Color(0.32, 0.85, 1.0)
	b_mat.emission_energy_multiplier = 1.4
	_block_barrier.material_override = b_mat
	_block_barrier.position = Vector3(0, 1.05, -0.82)
	_block_barrier.visible = false
	add_child(_block_barrier)

	_parry_aura = MeshInstance3D.new()
	var p_torus := TorusMesh.new()
	p_torus.inner_radius = 0.72
	p_torus.outer_radius = 0.84
	_parry_aura.mesh = p_torus
	var p_mat := StandardMaterial3D.new()
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mat.albedo_color = Color(1.0, 0.86, 0.25, 0.80)
	p_mat.emission_enabled = true
	p_mat.emission = Color(1.0, 0.86, 0.25)
	p_mat.emission_energy_multiplier = 2.0
	_parry_aura.material_override = p_mat
	_parry_aura.position = Vector3(0, 1.0, 0)
	_parry_aura.rotation_degrees = Vector3(90, 0, 0)
	_parry_aura.visible = false
	add_child(_parry_aura)

	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(0, 1.65, 0)
	add_child(_cam_pivot)

	_camera = Camera3D.new()
	_camera.fov = base_fov
	_camera.current = true
	_cam_pivot.add_child(_camera)

	select_hero(hero_id)
	# Face +X (firing range) downrange from west gym spawn
	yaw = -PI * 0.5
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func select_hero(new_id: int) -> void:
	hero_id = clampi(new_id, 0, HeroRoster.HEROES.size() - 1)
	hero = HeroRoster.get_hero(hero_id)
	max_hp = hero["hp"]
	hp = max_hp
	max_stamina = hero["stam"]
	stamina = float(max_stamina)
	max_ammo = hero["mag"]
	ammo = max_ammo
	reloading = false
	reload_left = 0.0
	is_blocking = false
	shield_meter = shield_meter_max
	block_lockout_left = 0.0
	parry_window_left = 0.0
	parry_cd_left = 0.0
	melee_cd_left = 0.0

	var cap := _col_shape.shape as CapsuleShape3D
	var h_m := float(hero["height_u"]) * U
	var r_m := float(hero["radius_u"]) * U
	cap.radius = r_m
	cap.height = maxf(r_m * 2.1, h_m)
	_col_shape.position = Vector3(0, cap.height * 0.5, 0)

	_rebuild_hero_mesh()
	_trigger_callout("HERO: %s (%s)" % [hero["name"], hero["role"]])
	hero_changed.emit(hero_id)

func _rebuild_hero_mesh() -> void:
	for c in _visual_root.get_children():
		c.queue_free()

	var glb_path: String = hero["glb"]
	var loaded := false
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			inst.scale = Vector3.ONE * 0.92
			inst.rotation.y = PI
			_visual_root.add_child(inst)
			loaded = true

	if not loaded:
		var mi := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = float(hero["radius_u"]) * U
		cap.height = float(hero["height_u"]) * U
		mi.mesh = cap
		mi.position = Vector3(0, cap.height * 0.5, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = hero["color"]
		mi.material_override = mat
		_visual_root.add_child(mi)

func reset_gym_state() -> void:
	position = _spawn_pos
	velocity = Vector3.ZERO
	yaw = -PI * 0.5
	pitch = -0.14
	stamina = float(max_stamina)
	ammo = max_ammo
	reloading = false
	is_sliding = false
	dash_left = 0.0
	dash_jump_avail = false
	air_dash_used = false
	double_jump_used = false
	wall_jumps_used = 0
	shield_meter = shield_meter_max
	block_lockout_left = 0.0
	parry_window_left = 0.0
	parry_cd_left = 0.0
	melee_cd_left = 0.0
	peak_slide_u = 0.0
	last_jump_dist_u = 0.0
	last_jump_kind = "---"
	hp = max_hp
	_trigger_callout("GYM RESET")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			else:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.keycode == KEY_F1:
			select_hero(0)
		elif event.keycode == KEY_F2:
			select_hero(1)
		elif event.keycode == KEY_F3:
			select_hero(2)
		elif event.keycode == KEY_T:
			tune_open = not tune_open
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if tune_open else Input.MOUSE_MODE_CAPTURED)
		elif event.keycode == KEY_B:
			reset_gym_state()

	if tune_open:
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clampf(pitch - event.relative.y * mouse_sensitivity, -1.25, 1.15)

func _physics_process(delta: float) -> void:
	if hitstop_left > 0.0:
		hitstop_left = maxf(0.0, hitstop_left - delta)
		_update_camera(delta, true)
		return

	_tick_timers(delta)

	if not tune_open and (Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"):
		_handle_combat_inputs()
		_handle_movement_inputs()

	_step_movement_physics(delta)
	_update_visuals(delta)
	_update_camera(delta, false)

func _tick_timers(delta: float) -> void:
	if stamina < float(max_stamina):
		stamina = minf(float(max_stamina), stamina + (1.0 / 3.2) * delta)
	since_ground_dash += delta
	if dash_jump_avail and since_ground_dash > dash_jump_win_max:
		dash_jump_avail = false
	if land_grace > 0.0:
		land_grace = maxf(0.0, land_grace - delta)
	if melee_cd_left > 0.0:
		melee_cd_left = maxf(0.0, melee_cd_left - delta)
	if parry_cd_left > 0.0:
		parry_cd_left = maxf(0.0, parry_cd_left - delta)
	if parry_window_left > 0.0:
		parry_window_left -= delta
		if parry_window_left <= 0.0:
			parry_window_left = 0.0
			parry_cd_left = parry_whiff_cd
			_trigger_callout("PARRY WHIFF (3.5s CD)")
			VfxManager.spawn_popup(get_parent(), global_position + Vector3(0, 2.2, 0), "PARRY WHIFF", Color(0.58, 0.64, 0.72))

	if block_lockout_left > 0.0:
		block_lockout_left = maxf(0.0, block_lockout_left - delta)
	elif not is_blocking and shield_meter < shield_meter_max:
		if block_regen_delay_left > 0.0:
			block_regen_delay_left = maxf(0.0, block_regen_delay_left - delta)
		else:
			shield_meter = minf(shield_meter_max, shield_meter + shield_regen_rate * delta)

	if reloading:
		reload_left -= delta
		if reload_left <= 0.0:
			reloading = false
			ammo = max_ammo
	if shot_cd > 0.0:
		shot_cd = maxf(0.0, shot_cd - delta)
	if callout_timer > 0.0:
		callout_timer = maxf(0.0, callout_timer - delta)
	if hitmarker_timer > 0.0:
		hitmarker_timer = maxf(0.0, hitmarker_timer - delta)
	if crit_hitmarker_timer > 0.0:
		crit_hitmarker_timer = maxf(0.0, crit_hitmarker_timer - delta)
	if parry_flash_timer > 0.0:
		parry_flash_timer = maxf(0.0, parry_flash_timer - delta)

func _get_forward_flat() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()

func _get_right_flat() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw)).normalized()

func _get_wish_dir() -> Vector3:
	var fw := Input.get_axis("move_back", "move_forward")
	var rt := Input.get_axis("move_left", "move_right")
	var dir := _get_forward_flat() * fw + _get_right_flat() * rt
	return dir.normalized() if dir.length_squared() > 0.01 else Vector3.ZERO

func _handle_movement_inputs() -> void:
	if Input.is_action_just_pressed("dash"):
		_try_dash()
	if Input.is_action_just_pressed("jump"):
		_try_jump()

func _handle_combat_inputs() -> void:
	# 1. Cooldown Melee [X / MMB] — cancels reload
	if Input.is_action_just_pressed("melee") and melee_cd_left <= 0.01:
		_perform_melee()

	# 2. Class Defense [RMB] — Heavy Block (Tank) or Perfect Parry (DPS/Healer)
	if hero["defense"] == "block":
		var wants := Input.is_action_pressed("defense") and block_lockout_left <= 0.01 and shield_meter > 0.5 and not is_sliding
		if is_blocking and not wants:
			block_regen_delay_left = shield_regen_delay
		is_blocking = wants
		if is_blocking:
			block_regen_delay_left = shield_regen_delay
	else:
		is_blocking = false
		if Input.is_action_just_pressed("defense") and parry_cd_left <= 0.01 and parry_window_left <= 0.01:
			parry_window_left = parry_window
			VfxManager.spawn_burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.36, 0.95, 1.0), 0.25, 1.5, 0.18)

	# 3. Weapon Fire & Reload (great for testing dummies + Melee reload cancel)
	if Input.is_action_just_pressed("reload") and not reloading and ammo < max_ammo:
		_start_reload()
	if Input.is_action_pressed("fire") and not is_blocking and not reloading and shot_cd <= 0.0:
		_fire_weapon()

func _try_dash() -> void:
	if stamina < 1.0:
		return
	var wish := _get_wish_dir()
	var dir := wish if wish.length_squared() > 0.01 else _get_forward_flat()

	if is_on_floor():
		stamina -= 1.0
		is_sliding = false
		dash_dir = dir
		dash_left = ground_dash_dur
		dash_jump_avail = true
		since_ground_dash = 0.0
		fov_pulse = maxf(fov_pulse, 4.5)
		var spd := dash_speed_u * U * float(hero["spd"])
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		_trigger_callout("DASH (PRESS SPACE TO DASH-JUMP)")
		VfxManager.spawn_burst(get_parent(), global_position + Vector3(0, 0.65, 0), Color(0.25, 0.88, 1.0), 0.25, 1.15, 0.22)
	elif not air_dash_used:
		stamina -= 1.0
		air_dash_used = true
		dash_dir = dir
		dash_left = 0.16
		dash_jump_avail = false
		was_slide_air = false
		fov_pulse = maxf(fov_pulse, 4.0)
		var spd := air_dash_speed_u * U * float(hero["spd"])
		velocity = dir * spd + Vector3(0, air_dash_lift_u * U, 0)
		_trigger_callout("AIR DASH")
		VfxManager.spawn_burst(get_parent(), global_position + Vector3(0, 0.85, 0), Color(0.40, 0.92, 1.0), 0.25, 1.2, 0.22)

func _try_jump() -> void:
	var h_vel := Vector3(velocity.x, 0.0, velocity.z)
	var h_spd_u := h_vel.length() / U

	# 1. Dash-Jump
	if dash_jump_avail and since_ground_dash >= dash_jump_win_min and since_ground_dash <= dash_jump_win_max and stamina >= 1.0:
		stamina -= 1.0
		dash_jump_avail = false
		dash_left = 0.0
		is_sliding = false
		fov_pulse = maxf(fov_pulse, 6.5)
		var wish := _get_wish_dir()
		var dir := wish if wish.length_squared() > 0.01 else _get_forward_flat()
		velocity = dir * (dash_jump_h_u * U) + Vector3(0, dash_jump_v_u * U, 0)
		_start_air_measure("DASH-JUMP")
		_trigger_callout("DASH-JUMP!")
		VfxManager.spawn_burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.30, 1.0, 0.68), 0.25, 1.6, 0.24)
		return

	# 2. Slide-Hop
	if is_sliding and is_on_floor():
		var dir := h_vel.normalized() if h_vel.length_squared() > 0.01 else _get_forward_flat()
		var spd_u := minf(slide_max_u, maxf(440.0, h_spd_u * 1.05))
		is_sliding = false
		was_slide_air = true
		velocity = dir * (spd_u * U) + Vector3(0, jump_vz_u * 1.06 * U, 0)
		_start_air_measure("SLIDE-HOP")
		_trigger_callout("SLIDE-HOP!")
		return

	# 3. Ground Jump
	if is_on_floor() or coyote_timer > 0.0:
		coyote_timer = 0.0
		dash_jump_avail = false
		velocity.y = jump_vz_u * U
		_start_air_measure("JUMP")
		return

	# 4. Airborne Ledge Mantle (0 Stamina)
	if _try_ledge_mantle():
		return

	# 5. Airborne Wall-Jump (0 Stamina)
	if wall_jumps_used < max_wall_jumps:
		var wall_n := _find_nearby_wall()
		if wall_n.length_squared() > 0.1:
			wall_jumps_used += 1
			last_wall_normal = wall_n
			dash_left = 0.0
			dash_jump_avail = false
			var tangent := h_vel - wall_n * h_vel.dot(wall_n)
			var wish := _get_wish_dir()
			var wish_t := wish - wall_n * wish.dot(wall_n)
			if wish_t.length_squared() > 0.01:
				wish_t = wish_t.normalized()
				var keep_spd := maxf(tangent.length(), 280.0 * U)
				tangent = tangent.lerp(wish_t * keep_spd, 0.65)
			else:
				tangent = (tangent.normalized() if tangent.length_squared() > 0.01 else Vector3.ZERO) * maxf(tangent.length(), 240.0 * U)
			velocity = tangent + wish_t * (wall_tangent_boost_u * U) + wall_n * (wall_kick_away_u * U) + Vector3(0, wall_kick_up_u * U, 0)
			_start_air_measure("WALL-JUMP")
			_trigger_callout("WALL-JUMP (0 STAM)")
			VfxManager.spawn_burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color(0.55, 0.90, 1.0), 0.2, 1.2, 0.20)
			return

	# 6. Double Jump
	if not double_jump_used:
		double_jump_used = true
		was_slide_air = false
		velocity.y = double_jump_vz_u * U
		_start_air_measure("DOUBLE JUMP")
		_trigger_callout("DOUBLE JUMP")

func _find_nearby_wall() -> Vector3:
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0, 0.95, 0)
	var reach := 1.25
	var best_n := Vector3.ZERO
	var best_d := reach + 1.0
	for i in 8:
		var ang := (float(i) / 8.0) * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * reach)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var n: Vector3 = hit["normal"]
			n.y = 0.0
			if n.length_squared() < 0.25:
				continue
			n = n.normalized()
			if last_wall_normal.length_squared() > 0.1 and n.dot(last_wall_normal) > 0.85:
				continue
			var d := origin.distance_to(hit["position"])
			if d < best_d:
				best_d = d
				best_n = n
	return best_n

func _try_ledge_mantle() -> bool:
	var fwd := _get_forward_flat()
	var space := get_world_3d().direct_space_state
	var r_m := float(hero["radius_u"]) * U
	var probe_xz := global_position + fwd * (r_m + 0.65)
	var down_start := probe_xz + Vector3(0, 1.55, 0)
	var down_end := probe_xz + Vector3(0, 0.15, 0)
	var q := PhysicsRayQueryParameters3D.create(down_start, down_end)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	var top_y: float = hit["position"].y
	var diff := top_y - global_position.y
	if diff >= 0.20 and diff <= 1.50 and hit["normal"].y > 0.7:
		global_position = Vector3(probe_xz.x, top_y + 0.05, probe_xz.z)
		velocity = fwd * maxf(velocity.length(), 9.0) + Vector3(0, 5.2, 0)
		wall_jumps_used = maxi(0, wall_jumps_used - 1)
		_trigger_callout("LEDGE MANTLE (0 STAM)")
		VfxManager.spawn_burst(get_parent(), global_position, Color(0.43, 0.91, 1.0), 0.2, 1.1, 0.20)
		return true
	return false

func _start_air_measure(kind: String) -> void:
	_air_start_pos = global_position
	_air_tracking = true
	_air_kind = kind

func _step_movement_physics(delta: float) -> void:
	var was_grounded := is_on_floor()
	var wish := _get_wish_dir()
	var want_slide := Input.is_action_pressed("slide")
	var spd_mult := float(hero["spd"])

	if dash_left > 0.0:
		dash_left = maxf(0.0, dash_left - delta)
		var tgt_u := (dash_speed_u if was_grounded else air_dash_speed_u) * spd_mult
		var tgt := dash_dir * (tgt_u * U)
		velocity.x = lerpf(velocity.x, tgt.x, minf(1.0, delta * 16.0))
		velocity.z = lerpf(velocity.z, tgt.z, minf(1.0, delta * 16.0))
		if was_grounded and want_slide and dash_left < 0.14:
			_begin_slide()
	elif was_grounded:
		coyote_timer = 0.15
		var h_vel := Vector3(velocity.x, 0.0, velocity.z)
		var h_spd_u := h_vel.length() / U
		var floor_n := get_floor_normal()
		var on_slope := floor_n.y < 0.988

		if not is_sliding and want_slide and (h_spd_u >= slide_enter_u or on_slope):
			_begin_slide()
		elif is_sliding:
			if not want_slide or h_spd_u < slide_exit_u:
				is_sliding = false
			else:
				var dir := h_vel.normalized() if h_vel.length_squared() > 0.001 else _get_forward_flat()
				if wish.length_squared() > 0.01:
					dir = dir.lerp(wish, minf(1.0, delta * 2.8)).normalized()
				var new_spd_u := h_spd_u
				if on_slope:
					var slope_dir := Vector3(floor_n.x, 0.0, floor_n.z)
					if slope_dir.length_squared() > 0.0001:
						slope_dir = slope_dir.normalized()
						var steep := sqrt(maxf(0.0, 1.0 - floor_n.y * floor_n.y))
						var align := dir.dot(slope_dir)
						if align > 0.12:
							new_spd_u += slope_accel_u * steep * align * delta
						else:
							new_spd_u -= (1.2 + 1.8 * steep) * new_spd_u * delta
				else:
					new_spd_u -= slide_friction * new_spd_u * delta

				new_spd_u = clampf(new_spd_u, 0.0, slide_max_u)
				velocity.x = dir.x * (new_spd_u * U)
				velocity.z = dir.z * (new_spd_u * U)
				if new_spd_u > peak_slide_u:
					peak_slide_u = new_spd_u
		else:
			was_slide_air = false
			var run_u := 295.0 * spd_mult
			if wish.length_squared() > 0.01:
				var dot := h_vel.normalized().dot(wish) if h_spd_u > 20.0 else 1.0
				var turn_boost := 1.35 if dot < 0.35 else 1.0
				var accel := float(hero["ground_accel"]) * ground_friction_mult * turn_boost
				velocity.x = lerpf(velocity.x, wish.x * run_u * U, minf(1.0, delta * accel))
				velocity.z = lerpf(velocity.z, wish.z * run_u * U, minf(1.0, delta * accel))
			else:
				var drag := exp(-float(hero["ground_stop"]) * ground_friction_mult * delta)
				velocity.x *= drag
				velocity.z *= drag
				if Vector2(velocity.x, velocity.z).length() < 0.2:
					velocity.x = 0.0
					velocity.z = 0.0
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)
		is_sliding = false
		if Input.is_action_pressed("jump") and Input.is_action_pressed("move_forward"):
			_try_ledge_mantle()

		# Weight-tuned aerodynamic air friction
		var air_drag_factor := exp(-(float(hero["air_drag"]) * air_friction_mult) * delta)
		velocity.x *= air_drag_factor
		velocity.z *= air_drag_factor

		if wish.length_squared() > 0.01:
			var cur_dot_u := (velocity.x * wish.x + velocity.z * wish.z) / U
			var wish_cap_u := (420.0 if was_slide_air else 335.0) * spd_mult * float(hero["air_spd"])
			var add_u := wish_cap_u - cur_dot_u
			if add_u > 0.0:
				var accel_u := minf(add_u, float(hero["air_steer"]) * spd_mult * delta)
				velocity.x += wish.x * accel_u * U
				velocity.z += wish.z * accel_u * U

		var h_u := Vector2(velocity.x, velocity.z).length() / U
		var ceiling_u := 390.0 * spd_mult * float(hero["air_spd"])
		if not was_slide_air and h_u > ceiling_u:
			var bleed := maxf(ceiling_u, h_u - (h_u - ceiling_u) * minf(1.0, delta * 2.4))
			var ratio := bleed / h_u
			velocity.x *= ratio
			velocity.z *= ratio

	# Gravity & floor snap toggle cleanly when upward velocity > 0
	floor_snap_length = 0.0 if velocity.y > 0.5 else 0.65
	if not is_on_floor():
		velocity.y -= 24.0 * float(hero["grav_mult"]) * delta

	move_and_slide()

	if is_on_floor() and not was_grounded:
		air_dash_used = false
		double_jump_used = false
		wall_jumps_used = 0
		last_wall_normal = Vector3.ZERO
		if _air_tracking:
			_air_tracking = false
			var diff_xz := Vector2(global_position.x - _air_start_pos.x, global_position.z - _air_start_pos.z)
			last_jump_dist_u = diff_xz.length() / U
			last_jump_kind = _air_kind
		var land_u := Vector2(velocity.x, velocity.z).length() / U
		if want_slide and land_u >= slide_enter_u:
			_begin_slide()

	current_speed_u = Vector2(velocity.x, velocity.z).length() / U

func _begin_slide() -> void:
	is_sliding = true
	dash_left = 0.0
	var h_vel := Vector3(velocity.x, 0.0, velocity.z)
	var dir := h_vel.normalized() if h_vel.length_squared() > 0.01 else _get_forward_flat()
	var spd_u := minf(slide_max_u, maxf(slide_enter_u + 110.0, h_vel.length() / U + slide_entry_boost_u))
	velocity.x = dir.x * (spd_u * U)
	velocity.z = dir.z * (spd_u * U)
	if spd_u > peak_slide_u:
		peak_slide_u = spd_u
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0, 0.25, 0), Color(1.0, 0.85, 0.35), 0.18, 0.9, 0.18)

func _perform_melee() -> void:
	# Cancels active reload & triggers [150u] forward lunge + FOV punch
	reloading = false
	melee_cd_left = melee_cd
	var fwd := _get_forward_flat()
	var cur_u := Vector2(velocity.x, velocity.z).length() / U
	var lunge_u := maxf(cur_u, melee_lunge_u * 3.8)
	velocity.x = fwd.x * lunge_u * U
	velocity.z = fwd.z * lunge_u * U
	fov_pulse = maxf(fov_pulse, 3.2)

	var is_bash := (hero_id == 0) and (is_blocking or dash_left > 0.0 or is_sliding or cur_u >= 260.0)
	var speed_ratio := clampf(cur_u / maxf(1.0, max_sprint_speed_u), 0.0, bash_max_speed_ratio)
	var cone_u := lerpf(bash_min_radius_u, bash_max_radius_u, speed_ratio) if is_bash else melee_range_u
	var dmg := lerpf(bash_min_dmg, bash_max_dmg, speed_ratio) if is_bash else melee_dmg
	var min_dot := cos(deg_to_rad(melee_arc_deg * 0.5))
	if is_bash:
		min_dot *= 0.65

	var hits := 0
	for d in get_tree().get_nodes_in_group("dummy"):
		if not is_instance_valid(d):
			continue
		var dpos := (d as Node3D).global_position
		var to_d := Vector3(dpos.x - global_position.x, 0.0, dpos.z - global_position.z)
		var dist_u := to_d.length() / U
		if dist_u > cone_u + 24.0:
			continue
		if absf(dpos.y - global_position.y) > 2.8:
			continue
		var dot := to_d.normalized().dot(fwd) if to_d.length() > 0.05 else 1.0
		if dist_u > 44.0 and dot < min_dot:
			continue
		var kb_dir := (to_d.normalized() if to_d.length() > 0.05 else fwd)
		var kb_spd := (14.5 + 8.0 * speed_ratio) if is_bash else 12.0
		d.take_damage(dmg, kb_dir * kb_spd + Vector3(0, 3.2, 0), false, 1.2 if is_bash else 0.35, dpos + Vector3(0, 1.1, 0))
		hits += 1

	var col: Color = Color(1.0, 0.68, 0.20) if is_bash else (Color(1.0, 0.88, 0.32) if hits > 0 else hero["color"])
	VfxManager.spawn_cone_arc(get_parent(), global_position + Vector3(0, 1.05, 0), fwd, cone_u * U, melee_arc_deg, col, 0.22)
	if is_bash:
		_trigger_callout("SHIELD BASH (%du · %d DMG)" % [roundi(cone_u), roundi(dmg)])
	elif hits > 0:
		_trigger_callout("MELEE HIT x%d!" % hits)
	if hits > 0:
		hitstop_left = 0.045
		shake_amt = maxf(shake_amt, 0.28)
		hitmarker_timer = 0.14

func _start_reload() -> void:
	reloading = true
	reload_left = float(hero["reload"])

func _fire_weapon() -> void:
	if ammo <= 0 and not is_sliding:
		_start_reload()
		return
	shot_cd = float(hero["fire_interval"])
	if not is_sliding:
		ammo -= 1
	recoil_pitch = minf(0.10, recoil_pitch + (0.028 if hero_id == 0 else 0.008))
	shake_amt = maxf(shake_amt, 0.12 if hero_id == 0 else 0.04)

	var space := get_world_3d().direct_space_state
	var cam_from := _camera.global_position
	var cam_dir := -_camera.global_transform.basis.z
	var cam_q := PhysicsRayQueryParameters3D.create(cam_from, cam_from + cam_dir * 85.0)
	cam_q.exclude = [get_rid()]
	var cam_hit := space.intersect_ray(cam_q)
	var aim_pt: Vector3 = cam_hit["position"] if not cam_hit.is_empty() else (cam_from + cam_dir * 60.0)
	var muzzle := global_position + Vector3(0, 0.72 if is_sliding else 1.25, 0) + _get_right_flat() * 0.35
	var base_dir: Vector3 = (aim_pt - muzzle).normalized()

	var pellets: int = hero["pellets"]
	var half_rad := deg_to_rad(float(hero["spread_deg"]) * (0.75 if is_sliding else 1.0) * 0.5)
	for i in pellets:
		var spread_dir: Vector3 = base_dir.rotated(Vector3.UP, randf_range(-half_rad, half_rad)).rotated(_get_right_flat(), randf_range(-half_rad, half_rad)).normalized()
		var q := PhysicsRayQueryParameters3D.create(muzzle, muzzle + spread_dir * 45.0)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		var end_pt: Vector3 = hit["position"] if not hit.is_empty() else (muzzle + spread_dir * 40.0)
		VfxManager.spawn_tracer(get_parent(), muzzle, end_pt, hero["color"], 0.04, 0.075)
		if not hit.is_empty():
			var col: Object = hit["collider"]
			if col != null and col.has_method("take_damage"):
				var is_crit: bool = col.has_method("is_point_crit") and col.is_point_crit(end_pt)
				col.take_damage(float(hero["dmg"]), spread_dir * (3.5 if hero_id == 0 else 1.0), is_crit, 0.0, end_pt)
				hitmarker_timer = 0.14
				if is_crit:
					crit_hitmarker_timer = 0.20
			else:
				VfxManager.spawn_burst(get_parent(), end_pt, Color(0.8, 0.85, 0.92), 0.10, 0.35, 0.12)
	if ammo <= 0 and not is_sliding:
		_start_reload()

func receive_hit(amount: float, attacker: Node = null, src_pos: Vector3 = Vector3.ZERO, is_projectile: bool = false) -> String:
	# Perfect Parry (DPS & Healer): 0.28s window negates 100%, deflects orbs / staggers 0.8s, refunds 1 Dash + resets Melee CD
	if hero["defense"] == "parry" and parry_window_left > 0.0:
		parry_window_left = 0.0
		parry_cd_left = 0.25
		stamina = minf(float(max_stamina), stamina + 1.0)
		air_dash_used = false
		melee_cd_left = 0.0
		if not is_projectile and attacker != null and attacker.has_method("take_damage"):
			attacker.take_damage(0.0, Vector3.ZERO, false, parry_stagger_sec, global_position)
		hitstop_left = 0.055
		shake_amt = maxf(shake_amt, 0.36)
		fov_pulse = maxf(fov_pulse, 5.0)
		parry_flash_timer = 0.35
		_trigger_callout("PROJECTILE DEFLECTED! (+1 DASH · MELEE RESET)" if is_projectile else "PERFECT PARRY! (+1 DASH · MELEE RESET)")
		VfxManager.spawn_burst(get_parent(), global_position + Vector3(0, 1.05, 0), Color(1.0, 0.86, 0.25), 0.35, 2.2, 0.28)
		VfxManager.spawn_popup(get_parent(), global_position + Vector3(0, 2.2, 0), "PARRY!", Color(1.0, 0.86, 0.25))
		return "parried"

	# Tank Heavy Block: 120 deg frontal arc absorbs 100%, drains 500 ShieldMeter (4.0s lockout if broken)
	if hero["defense"] == "block" and is_blocking and block_lockout_left <= 0.01 and shield_meter > 0.5:
		var fwd := _get_forward_flat()
		var to_src := Vector3(src_pos.x - global_position.x, 0.0, src_pos.z - global_position.z)
		var min_dot := cos(deg_to_rad(block_arc_deg * 0.5))
		var is_frontal := to_src.length_squared() < 0.05 or to_src.normalized().dot(fwd) >= min_dot
		if is_frontal:
			var absorbed := minf(shield_meter, amount)
			shield_meter = maxf(0.0, shield_meter - amount)
			amount = maxf(0.0, amount - absorbed)
			block_regen_delay_left = shield_regen_delay
			if shield_meter <= 0.01:
				shield_meter = 0.0
				is_blocking = false
				block_lockout_left = shield_break_lockout
				_trigger_callout("SHIELD BROKEN! LOCKED %.1fs" % shield_break_lockout)
			else:
				_trigger_callout("BLOCKED! (%d / %d)" % [roundi(shield_meter), roundi(shield_meter_max)])
			VfxManager.spawn_burst(get_parent(), global_position + fwd * 0.8 + Vector3(0, 1.05, 0), Color(0.45, 0.88, 1.0), 0.25, 1.5, 0.22)
			if amount <= 0.01:
				return "blocked"

	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		hp = max_hp
		_trigger_callout("GYM AUTO-RESPAWN")
	shake_amt = maxf(shake_amt, 0.25)
	return "hit"

func _update_visuals(delta: float) -> void:
	_visual_root.rotation.y = yaw
	var tilt := -0.35 if is_sliding else (0.14 if is_blocking else 0.0)
	_visual_root.rotation.x = lerpf(_visual_root.rotation.x, tilt, minf(1.0, delta * 14.0))
	_visual_root.position.y = lerpf(_visual_root.position.y, -0.42 if is_sliding else 0.0, minf(1.0, delta * 14.0))

	_block_barrier.visible = is_blocking
	_block_barrier.rotation.y = yaw
	_block_barrier.position = Vector3(-sin(yaw), 0.0, -cos(yaw)) * 0.82 + Vector3(0, 1.05, 0)

	_parry_aura.visible = parry_window_left > 0.0
	if _parry_aura.visible:
		_parry_aura.rotate_z(delta * 10.0)

func _update_camera(delta: float, in_hitstop: bool) -> void:
	recoil_pitch = lerpf(recoil_pitch, 0.0, minf(1.0, delta * 14.0))
	fov_pulse = maxf(0.0, fov_pulse - delta * 16.0)
	shake_amt = maxf(0.0, shake_amt - delta * 1.4)
	cam_dip = lerpf(cam_dip, 0.58 if is_sliding else 0.0, minf(1.0, delta * 12.0))

	_cam_pivot.position = Vector3(0, 1.68 - cam_dip, 0)
	_cam_pivot.rotation = Vector3(pitch + recoil_pitch, yaw, 0.0)

	var desired_local := Vector3(0.85, 0.24, 4.9)
	var pivot_pos := _cam_pivot.global_position
	var world_cam := _cam_pivot.to_global(desired_local)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pivot_pos, world_cam)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var safe_t := clampf(pivot_pos.distance_to(hit["position"]) - 0.35, 1.2, desired_local.length())
		_camera.position = desired_local.normalized() * safe_t
	else:
		_camera.position = desired_local

	if shake_amt > 0.01:
		var t := Time.get_ticks_msec() * 0.06
		_camera.position += Vector3(sin(t * 1.7), cos(t * 2.3), 0.0) * shake_amt * 0.25

	var spd_factor := clampf((current_speed_u - 320.0) / 480.0, 0.0, 1.0)
	var hitstop_fov := -3.5 if in_hitstop else 0.0
	var target_fov := base_fov + spd_factor * 14.0 + fov_pulse + hitstop_fov
	_camera.fov = lerpf(_camera.fov, target_fov, minf(1.0, delta * (24.0 if in_hitstop else 10.0)))

func _trigger_callout(msg: String) -> void:
	last_callout = msg
	callout_timer = 1.6
