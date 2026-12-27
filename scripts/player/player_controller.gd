class_name PlayerController
extends CharacterBody3D

enum State { NORMAL, SLIDING, MANTLING }

@export_group("Sync State")
@export var state: int = State.NORMAL

@export_group("Core Movement")
@export var walk_speed: float = 7.2
@export var sprint_speed: float = 9.6
@export var dash_speed: float = 14.5
@export var dash_duration: float = 0.20
@export var ground_accel: float = 13.5
@export var ground_decel: float = 10.5
@export var overspeed_decay: float = 4.2
@export var air_accel: float = 14.0
@export var jump_velocity: float = 8.8
@export var double_jump_velocity: float = 8.2
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export var mouse_sensitivity: float = 0.0022

@export_group("3-Bar Stamina")
@export var max_stamina_bars: float = 3.0
@export var stamina_regen_delay: float = 0.6
@export var stamina_regen_rate: float = 0.62
@export var dash_stamina_cost: float = 1.0

@export_group("Slide & Slide-Jump")
@export var slide_min_speed: float = 4.6
@export var slide_exit_speed: float = 3.0
@export var slide_burst_speed: float = 12.2
@export var slide_cooldown: float = 0.55
@export var slide_friction: float = 2.6
@export var slide_slope_accel: float = 20.0
@export var slide_steer_accel: float = 10.0
@export var slide_max_speed: float = 18.0
@export var slide_jump_boost: float = 1.15

@export_group("Controlled Wall-Jump")
@export var wall_jump_up_velocity: float = 8.6
@export var wall_min_push_off: float = 3.4
@export var wall_jump_steer_speed: float = 8.0
@export var wall_jump_damp: float = 0.85
@export var wall_jump_max_speed: float = 8.0
@export var wall_coyote_time: float = 0.12

@export_group("Two-Phase Mantle")
@export var mantle_lift_time: float = 0.22
@export var mantle_pull_time: float = 0.18
@export var mantle_min_height: float = 0.20
@export var mantle_max_height: float = 2.40
@export var mantle_forward_offset: float = 0.22
@export var mantle_exit_speed: float = 4.6

@export_group("Camera Feel")
@export var base_fov: float = 80.0
@export var fast_fov: float = 91.0

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var head: Node3D = $Head
@onready var camera_arm: SpringArm3D = $Head/CameraArm
@onready var camera: Camera3D = $Head/CameraArm/Camera3D
@onready var visor_mesh: MeshInstance3D = $Head/Visor
@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var waist_ray: RayCast3D = $WaistRay
@onready var wall_ray: RayCast3D = $WallRay
@onready var ledge_ray: RayCast3D = $LedgeRay
@onready var hud: CanvasLayer = $PlayerHud
@onready var state_label: Label = $PlayerHud/TopLeftPanel/VBox/StateLabel
@onready var speed_label: Label = $PlayerHud/TopLeftPanel/VBox/SpeedLabel
@onready var peer_label: Label = $PlayerHud/TopLeftPanel/VBox/PeerLabel
@onready var stamina_bar_1: ProgressBar = $PlayerHud/ReticleAnchor/DeadlockStamina/StaminaRow/Bar1
@onready var stamina_bar_2: ProgressBar = $PlayerHud/ReticleAnchor/DeadlockStamina/StaminaRow/Bar2
@onready var stamina_bar_3: ProgressBar = $PlayerHud/ReticleAnchor/DeadlockStamina/StaminaRow/Bar3
@onready var stamina_hint: Label = $PlayerHud/ReticleAnchor/DeadlockStamina/StaminaHint

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 20.0) as float
var stamina_bars: float = 3.0
var _stamina_delay_timer: float = 0.0
var _stamina_fail_flash: float = 0.0
var _head_pitch: float = -0.10
var _mantle_tween: Tween = null
var _mantle_vault_dip: float = 0.0
var _dash_timer: float = 0.0
var _slide_cd_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _last_wall_normal: Vector3 = Vector3.ZERO
var _double_jump_used: bool = false
var _was_on_floor: bool = false
var _land_dip: float = 0.0

var _bar_styles_full: Array[StyleBoxFlat] = []
var _bar_styles_bg: Array[StyleBoxFlat] = []

func _enter_tree() -> void:
	var peer_id: int = name.to_int()
	if peer_id > 0:
		set_multiplayer_authority(peer_id)

func _ready() -> void:
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	stamina_bars = max_stamina_bars
	camera_arm.add_excluded_object(get_rid())
	visor_mesh.visible = true

	if not is_multiplayer_authority():
		camera.current = false
		hud.visible = false
		waist_ray.enabled = false
		wall_ray.enabled = false
		ledge_ray.enabled = false
		return

	camera.current = true
	camera.fov = base_fov
	head.rotation.x = _head_pitch
	hud.visible = true
	waist_ray.enabled = true
	wall_ray.enabled = true
	ledge_ray.enabled = true
	_tint_local_body()
	_setup_deadlock_stamina_styles()
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_update_hud()

func _process(delta: float) -> void:
	# Smooth third-person visual pose on local & remote players from synced state
	var target_scale_y: float = 0.62 if state == State.SLIDING else 1.0
	var target_tilt_x: float = 0.48 if state == State.SLIDING else (-0.22 if state == State.MANTLING else 0.0)
	var target_body_y: float = 0.56 if state == State.SLIDING else 0.90
	body_mesh.scale.y = lerpf(body_mesh.scale.y, target_scale_y, minf(1.0, delta * 14.0))
	body_mesh.position.y = lerpf(body_mesh.position.y, target_body_y, minf(1.0, delta * 14.0))
	body_mesh.rotation.x = lerpf(body_mesh.rotation.x, target_tilt_x, minf(1.0, delta * 14.0))

func _tint_local_body() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.78, 0.96, 1.0)
	mat.roughness = 0.5
	body_mesh.material_override = mat

func _setup_deadlock_stamina_styles() -> void:
	var bars: Array[ProgressBar] = [stamina_bar_1, stamina_bar_2, stamina_bar_3]
	_bar_styles_full.clear()
	_bar_styles_bg.clear()
	for bar: ProgressBar in bars:
		var bg: StyleBoxFlat = StyleBoxFlat.new()
		bg.bg_color = Color(0.08, 0.11, 0.16, 0.85)
		bg.border_color = Color(0.22, 0.32, 0.45, 0.95)
		bg.set_border_width_all(1)
		bg.set_corner_radius_all(3)
		bg.skew = Vector2(0.22, 0.0)

		var fg: StyleBoxFlat = StyleBoxFlat.new()
		fg.bg_color = Color(0.20, 0.88, 1.0, 0.96)
		fg.set_corner_radius_all(3)
		fg.skew = Vector2(0.22, 0.0)

		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		_bar_styles_bg.append(bg)
		_bar_styles_full.append(fg)

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_ESCAPE:
			if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			else:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if event is InputEventMouseButton:
		var mb_ev: InputEventMouseButton = event as InputEventMouseButton
		if mb_ev.pressed and mb_ev.button_index == MOUSE_BUTTON_LEFT:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		rotate_y(-motion.relative.x * mouse_sensitivity)
		_head_pitch = clampf(_head_pitch - motion.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))
		head.rotation.x = _head_pitch

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	_tick_stamina(delta)
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_slide_cd_timer = maxf(0.0, _slide_cd_timer - delta)
	_stamina_fail_flash = maxf(0.0, _stamina_fail_flash - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if is_on_floor():
		_coyote_timer = coyote_time
		_double_jump_used = false
		_wall_coyote_timer = 0.0
		if not _was_on_floor:
			_land_dip = clampf(absf(velocity.y) * 0.016, 0.0, 0.18)
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)
		if is_on_wall_only():
			_wall_coyote_timer = wall_coyote_time
			_last_wall_normal = get_wall_normal()
	_was_on_floor = is_on_floor()

	if state == State.MANTLING:
		_update_camera_feel(delta)
		_update_hud()
		return

	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_dir: Vector3 = (global_transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	wish_dir.y = 0.0
	if wish_dir.length_squared() > 0.001:
		wish_dir = wish_dir.normalized()
	else:
		wish_dir = Vector3.ZERO

	if Input.is_action_just_pressed("sprint") and state != State.MANTLING:
		_try_sprint_dash(wish_dir)

	match state:
		State.NORMAL:
			_process_normal_state(delta, wish_dir)
		State.SLIDING:
			_process_sliding_state(delta, wish_dir)

	move_and_slide()
	if not is_on_floor() and is_on_wall_only():
		_wall_coyote_timer = wall_coyote_time
		_last_wall_normal = get_wall_normal()

	_update_camera_feel(delta)
	_update_hud()

func consume_stamina(cost: float) -> bool:
	if stamina_bars < cost:
		_stamina_fail_flash = 0.28
		return false
	stamina_bars = maxf(0.0, stamina_bars - cost)
	_stamina_delay_timer = stamina_regen_delay
	return true

func _tick_stamina(delta: float) -> void:
	if _stamina_delay_timer > 0.0:
		_stamina_delay_timer = maxf(0.0, _stamina_delay_timer - delta)
		return
	if stamina_bars < max_stamina_bars:
		stamina_bars = minf(max_stamina_bars, stamina_bars + stamina_regen_rate * delta)

func _try_sprint_dash(wish_dir: Vector3) -> void:
	if not consume_stamina(dash_stamina_cost):
		return
	var dash_dir: Vector3 = wish_dir
	if dash_dir == Vector3.ZERO:
		dash_dir = -global_transform.basis.z
		dash_dir.y = 0.0
		dash_dir = dash_dir.normalized()
	var current_h: float = Vector2(velocity.x, velocity.z).length()
	var target_h: float = maxf(current_h, dash_speed)
	velocity.x = dash_dir.x * target_h
	velocity.z = dash_dir.z * target_h
	# Air-dash suspends fall briefly for clean Deadlock gap clearing
	if not is_on_floor():
		velocity.y = maxf(velocity.y, 1.8)
	_dash_timer = dash_duration
	if state == State.SLIDING:
		state = State.NORMAL

func _process_normal_state(delta: float, wish_dir: Vector3) -> void:
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var horiz_speed: float = horiz_vel.length()

	# Enter Slide if crouched while moving fast on ground (off cooldown)
	if is_on_floor() and _slide_cd_timer <= 0.0 and Input.is_action_pressed("crouch") and horiz_speed >= slide_min_speed:
		_enter_slide(horiz_vel, wish_dir)
		return

	if is_on_floor() or _coyote_timer > 0.0:
		var target_speed: float = sprint_speed if Input.is_action_pressed("sprint") else walk_speed
		if _dash_timer > 0.0:
			target_speed = maxf(target_speed, dash_speed * 0.92)

		if is_on_floor():
			if wish_dir != Vector3.ZERO:
				if horiz_speed > target_speed and horiz_vel.normalized().dot(wish_dir) > 0.25:
					# Preserve over-speed smoothly (slide-hops / dash-jumps flow without brick-walling)
					var decayed_spd: float = maxf(target_speed, horiz_speed - overspeed_decay * delta)
					var steered: Vector3 = horiz_vel.normalized().lerp(wish_dir, clampf(ground_accel * delta * 0.4, 0.0, 1.0)).normalized()
					horiz_vel = steered * decayed_spd
				else:
					horiz_vel = horiz_vel.lerp(wish_dir * target_speed, clampf(ground_accel * delta, 0.0, 1.0))
			else:
				horiz_vel = horiz_vel.lerp(Vector3.ZERO, clampf(ground_decel * delta, 0.0, 1.0))
			velocity.x = horiz_vel.x
			velocity.z = horiz_vel.z
		else:
			velocity.y -= gravity * delta

		if _jump_buffer_timer > 0.0:
			_jump_buffer_timer = 0.0
			_coyote_timer = 0.0
			if _dash_timer > 0.0:
				# Deadlock Dash-Jump: horizontal burst leap
				var d_dir: Vector3 = horiz_vel.normalized() if horiz_speed > 0.2 else -global_transform.basis.z
				d_dir.y = 0.0
				d_dir = d_dir.normalized()
				var dj_speed: float = maxf(horiz_speed, dash_speed * 0.94)
				velocity.x = d_dir.x * dj_speed
				velocity.z = d_dir.z * dj_speed
				velocity.y = jump_velocity * 0.96
			else:
				velocity.y = jump_velocity
			return
	else:
		# Gravity suspended briefly during active air-dash
		if _dash_timer <= 0.0:
			velocity.y -= gravity * delta
		else:
			velocity.y = lerpf(velocity.y, 0.0, minf(1.0, delta * 10.0))

		if wish_dir != Vector3.ZERO:
			# Crisp Source/Deadlock air strafe: steer smoothly while keeping existing high-speed arc
			var desired_air: Vector3 = wish_dir * maxf(horiz_speed, walk_speed)
			horiz_vel = horiz_vel.lerp(desired_air, clampf(air_accel * delta * 0.48, 0.0, 1.0))
			velocity.x = horiz_vel.x
			velocity.z = horiz_vel.z

		# 1. Smooth Two-Phase Mantle while airborne and holding jump
		if _try_start_mantle():
			return

		# 2. Controlled, Directional Infinite Wall-Jump (refreshes double-jump)
		if (is_on_wall_only() or _wall_coyote_timer > 0.0) and _jump_buffer_timer > 0.0:
			_jump_buffer_timer = 0.0
			_double_jump_used = false
			var wn: Vector3 = get_wall_normal() if is_on_wall_only() else _last_wall_normal
			_perform_wall_jump(wish_dir, wn)
			return

		# 3. Free Deadlock-style Double Jump mid-air (once per air/wall chain)
		if not _double_jump_used and _jump_buffer_timer > 0.0:
			_jump_buffer_timer = 0.0
			_double_jump_used = true
			velocity.y = double_jump_velocity
			if wish_dir != Vector3.ZERO and horiz_speed < walk_speed:
				velocity.x = wish_dir.x * walk_speed
				velocity.z = wish_dir.z * walk_speed

func _enter_slide(horiz_vel: Vector3, wish_dir: Vector3) -> void:
	state = State.SLIDING
	_slide_cd_timer = slide_cooldown
	var dir: Vector3 = horiz_vel.normalized() if horiz_vel.length_squared() > 0.001 else wish_dir
	if dir == Vector3.ZERO:
		dir = -global_transform.basis.z
		dir.y = 0.0
		dir = dir.normalized()
	var burst_speed: float = clampf(maxf(horiz_vel.length() * 1.25, slide_burst_speed), slide_min_speed, slide_max_speed)
	velocity.x = dir.x * burst_speed
	velocity.z = dir.z * burst_speed

func _process_sliding_state(delta: float, wish_dir: Vector3) -> void:
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var horiz_speed: float = horiz_vel.length()

	if is_on_floor():
		var floor_n: Vector3 = get_floor_normal()
		if floor_n.y < 0.995:
			var slope_dir: Vector3 = Vector3.DOWN.slide(floor_n)
			slope_dir.y = 0.0
			if slope_dir.length_squared() > 0.0001:
				horiz_vel += slope_dir * slide_slope_accel * delta

		if wish_dir != Vector3.ZERO and horiz_speed > 0.1:
			var steered_dir: Vector3 = horiz_vel.normalized().lerp(wish_dir, clampf(slide_steer_accel * delta * 0.48, 0.0, 1.0)).normalized()
			horiz_vel = steered_dir * horiz_vel.length()

		var damped_speed: float = maxf(0.0, horiz_vel.length() - slide_friction * delta)
		damped_speed = minf(damped_speed, slide_max_speed)
		if horiz_vel.length_squared() > 0.0001:
			horiz_vel = horiz_vel.normalized() * damped_speed
	else:
		velocity.y -= gravity * delta

	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	# Slide-Jump: preserve horizontal momentum + apply 1.15x boost and return cleanly to NORMAL
	if _jump_buffer_timer > 0.0 and (is_on_floor() or _coyote_timer > 0.0):
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		var boosted: Vector3 = horiz_vel * slide_jump_boost
		if boosted.length() > slide_max_speed:
			boosted = boosted.normalized() * slide_max_speed
		velocity.x = boosted.x
		velocity.z = boosted.z
		velocity.y = jump_velocity * 1.05
		state = State.NORMAL
		return

	if not Input.is_action_pressed("crouch") or horiz_vel.length() < slide_exit_speed:
		state = State.NORMAL

func _perform_wall_jump(wish_dir: Vector3, raw_wall_normal: Vector3) -> void:
	_wall_coyote_timer = 0.0
	var wall_normal: Vector3 = raw_wall_normal
	wall_normal.y = 0.0
	if wall_normal.length_squared() > 0.0001:
		wall_normal = wall_normal.normalized()
	else:
		wall_normal = -global_transform.basis.z
		wall_normal.y = 0.0
		wall_normal = wall_normal.normalized()

	var current_horiz: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var steer: Vector3 = wish_dir
	if steer == Vector3.ZERO:
		steer = wall_normal

	var launch_horiz: Vector3 = current_horiz * 0.55 + steer * (wall_jump_steer_speed * 0.55)

	var into_wall: float = minf(0.0, launch_horiz.dot(wall_normal))
	launch_horiz -= wall_normal * into_wall

	var normal_speed: float = launch_horiz.dot(wall_normal)
	if normal_speed < wall_min_push_off:
		launch_horiz += wall_normal * (wall_min_push_off - normal_speed)

	launch_horiz *= wall_jump_damp
	if launch_horiz.length() > wall_jump_max_speed:
		launch_horiz = launch_horiz.normalized() * wall_jump_max_speed

	velocity.x = launch_horiz.x
	velocity.z = launch_horiz.z
	velocity.y = wall_jump_up_velocity

func _try_start_mantle() -> bool:
	if not Input.is_action_pressed("jump"):
		return false
	waist_ray.force_raycast_update()
	wall_ray.force_raycast_update()
	ledge_ray.force_raycast_update()

	var facing_wall: bool = wall_ray.is_colliding() or waist_ray.is_colliding()
	if not facing_wall or not ledge_ray.is_colliding():
		return false

	var ledge_normal: Vector3 = ledge_ray.get_collision_normal()
	if ledge_normal.y < 0.70:
		return false

	var ledge_point: Vector3 = ledge_ray.get_collision_point()
	var height_diff: float = ledge_point.y - global_position.y
	if height_diff < mantle_min_height or height_diff > mantle_max_height:
		return false

	_start_mantle_tween(ledge_point)
	return true

func _start_mantle_tween(ledge_point: Vector3) -> void:
	state = State.MANTLING
	_jump_buffer_timer = 0.0
	_double_jump_used = false
	velocity = Vector3.ZERO
	collision_shape.disabled = true

	if _mantle_tween != null and _mantle_tween.is_running():
		_mantle_tween.kill()

	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() > 0.001:
		fwd = fwd.normalized()
	else:
		fwd = Vector3.FORWARD

	# Smooth curved two-phase vault: blend slightly forward while lifting vertically, then pull onto ledge
	var lift_pos: Vector3 = Vector3(global_position.x, ledge_point.y + 0.04, global_position.z) + fwd * 0.14
	var pull_pos: Vector3 = Vector3(ledge_point.x, ledge_point.y + 0.02, ledge_point.z) + fwd * mantle_forward_offset

	_mantle_tween = create_tween()
	_mantle_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_mantle_tween.set_trans(Tween.TRANS_SINE)
	_mantle_tween.set_ease(Tween.EASE_IN_OUT)
	_mantle_tween.tween_property(self, "global_position", lift_pos, mantle_lift_time)
	_mantle_tween.parallel().tween_property(self, "_mantle_vault_dip", -0.18, mantle_lift_time * 0.75)
	_mantle_tween.tween_property(self, "global_position", pull_pos, mantle_pull_time).set_ease(Tween.EASE_OUT)
	_mantle_tween.parallel().tween_property(self, "_mantle_vault_dip", 0.0, mantle_pull_time)
	_mantle_tween.tween_callback(_finish_mantle)

func _finish_mantle() -> void:
	collision_shape.disabled = false
	_mantle_vault_dip = 0.0
	state = State.NORMAL
	_mantle_tween = null
	# Carry clean forward exit velocity if moving forward so vaulting flows seamlessly
	if Input.is_action_pressed("move_forward"):
		var fwd: Vector3 = -global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.001:
			fwd = fwd.normalized()
			velocity.x = fwd.x * mantle_exit_speed
			velocity.z = fwd.z * mantle_exit_speed

func _update_camera_feel(delta: float) -> void:
	_land_dip = lerpf(_land_dip, 0.0, minf(1.0, delta * 14.0))
	var base_head_y: float = 0.88 if state == State.SLIDING else 1.60
	var target_head_y: float = base_head_y + _mantle_vault_dip - _land_dip
	head.position.y = lerpf(head.position.y, target_head_y, minf(1.0, delta * 16.0))

	# Subtle slide tilt & vault roll
	var right_axis: Vector3 = global_transform.basis.x
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var lat_speed: float = horiz_vel.dot(right_axis)
	var target_roll: float = 0.0
	if state == State.SLIDING:
		target_roll = deg_to_rad(-2.8)
	elif state == State.MANTLING:
		target_roll = deg_to_rad(-2.2)
	else:
		target_roll = clampf(-lat_speed * 0.0035, -0.04, 0.04)
	head.rotation.z = lerpf(head.rotation.z, target_roll, minf(1.0, delta * 12.0))

	# Speed-reactive FOV punch & third-person shoulder pull-back on Dash & Slide
	var speed_ratio: float = clampf((horiz_vel.length() - walk_speed) / maxf(1.0, dash_speed - walk_speed), 0.0, 1.0)
	var target_fov: float = lerpf(base_fov, fast_fov, speed_ratio)
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 10.0))
	camera_arm.spring_length = lerpf(camera_arm.spring_length, lerpf(3.6, 4.25, speed_ratio), minf(1.0, delta * 8.0))

func _update_hud() -> void:
	var state_text: String = "NORMAL"
	if state == State.SLIDING:
		state_text = "SLIDING"
	elif state == State.MANTLING:
		state_text = "MANTLING"

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	state_label.text = "STATE: %s" % state_text
	speed_label.text = "SPEED: %.1f m/s" % horiz_speed

	var bars: Array[ProgressBar] = [stamina_bar_1, stamina_bar_2, stamina_bar_3]
	for i: int in range(3):
		var bar_val: float = clampf(stamina_bars - float(i), 0.0, 1.0)
		bars[i].value = bar_val
		if i < _bar_styles_full.size():
			var fg: StyleBoxFlat = _bar_styles_full[i]
			var bg: StyleBoxFlat = _bar_styles_bg[i]
			if _stamina_fail_flash > 0.0 and bar_val < 1.0:
				bg.border_color = Color(1.0, 0.35, 0.32, 0.98)
			else:
				bg.border_color = Color(0.22, 0.32, 0.45, 0.95)
			if bar_val >= 0.999:
				fg.bg_color = Color(0.20, 0.90, 1.0, 0.98)
			else:
				fg.bg_color = Color(0.95, 0.72, 0.25, 0.88)

	stamina_hint.text = "STAMINA  %d / 3" % int(floorf(stamina_bars + 0.001))

	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var peer_count: int = (multiplayer.get_peers().size() + 1) if multiplayer.has_multiplayer_peer() else 1
	peer_label.text = "PEER #%d | PLAYERS: %d | WASD · SPACE Jump/Wall/Mantle · CTRL/C Slide · SHIFT Dash" % [my_id, peer_count]
