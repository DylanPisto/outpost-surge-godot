class_name PlayerController
extends CharacterBody3D

enum State { NORMAL, SLIDING, MANTLING }

@export_group("Sync State")
@export var state: int = State.NORMAL

@export_group("Core Movement")
@export var walk_speed: float = 6.8
@export var sprint_speed: float = 9.0
@export var dash_speed: float = 14.0
@export var ground_accel: float = 16.0
@export var ground_friction: float = 12.0
@export var air_accel: float = 6.5
@export var jump_velocity: float = 8.6
@export var mouse_sensitivity: float = 0.0022

@export_group("3-Bar Stamina")
@export var max_stamina_bars: float = 3.0
@export var stamina_regen_delay: float = 0.6
@export var stamina_regen_rate: float = 0.85
@export var dash_stamina_cost: float = 1.0

@export_group("Slide & Slide-Jump")
@export var slide_min_speed: float = 5.0
@export var slide_exit_speed: float = 3.0
@export var slide_burst_speed: float = 11.8
@export var slide_friction: float = 2.8
@export var slide_slope_accel: float = 18.0
@export var slide_steer_accel: float = 10.0
@export var slide_max_speed: float = 18.0
@export var slide_jump_boost: float = 1.15

@export_group("Controlled Wall-Jump")
@export var wall_jump_up_velocity: float = 8.4
@export var wall_min_push_off: float = 3.2
@export var wall_jump_steer_speed: float = 7.8
@export var wall_jump_damp: float = 0.85
@export var wall_jump_max_speed: float = 8.0
@export var wall_coyote_time: float = 0.12

@export_group("Two-Phase Mantle")
@export var mantle_lift_time: float = 0.16
@export var mantle_pull_time: float = 0.12
@export var mantle_min_height: float = 0.25
@export var mantle_max_height: float = 2.35
@export var mantle_forward_offset: float = 0.36

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var visor_mesh: MeshInstance3D = $Head/Visor
@onready var body_mesh: MeshInstance3D = $BodyMesh
@onready var wall_ray: RayCast3D = $WallRay
@onready var ledge_ray: RayCast3D = $LedgeRay
@onready var hud: CanvasLayer = $PlayerHud
@onready var state_label: Label = $PlayerHud/Panel/VBox/StateLabel
@onready var speed_label: Label = $PlayerHud/Panel/VBox/SpeedLabel
@onready var stamina_bar_1: ProgressBar = $PlayerHud/Panel/VBox/StaminaRow/Bar1
@onready var stamina_bar_2: ProgressBar = $PlayerHud/Panel/VBox/StaminaRow/Bar2
@onready var stamina_bar_3: ProgressBar = $PlayerHud/Panel/VBox/StaminaRow/Bar3
@onready var peer_label: Label = $PlayerHud/Panel/VBox/PeerLabel

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 20.0) as float
var stamina_bars: float = 3.0
var _stamina_delay_timer: float = 0.0
var _head_pitch: float = 0.0
var _mantle_tween: Tween = null
var _dash_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _last_wall_normal: Vector3 = Vector3.ZERO

func _enter_tree() -> void:
	var peer_id: int = name.to_int()
	if peer_id > 0:
		set_multiplayer_authority(peer_id)

func _ready() -> void:
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	stamina_bars = max_stamina_bars

	if not is_multiplayer_authority():
		camera.current = false
		hud.visible = false
		visor_mesh.visible = true
		wall_ray.enabled = false
		ledge_ray.enabled = false
		return

	camera.current = true
	hud.visible = true
	visor_mesh.visible = false
	wall_ray.enabled = true
	ledge_ray.enabled = true
	_tint_local_body()
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_update_hud()

func _tint_local_body() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.78, 0.96, 1.0)
	mat.roughness = 0.5
	body_mesh.material_override = mat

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
	_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)
	if is_on_wall_only():
		_wall_coyote_timer = wall_coyote_time
		_last_wall_normal = get_wall_normal()
	elif is_on_floor():
		_wall_coyote_timer = 0.0

	if state == State.MANTLING:
		_update_head_height(delta)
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
	if is_on_wall_only():
		_wall_coyote_timer = wall_coyote_time
		_last_wall_normal = get_wall_normal()
	_update_head_height(delta)
	_update_hud()

func consume_stamina(cost: float) -> bool:
	if stamina_bars < cost:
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
	_dash_timer = 0.22
	if state == State.SLIDING:
		state = State.NORMAL

func _process_normal_state(delta: float, wish_dir: Vector3) -> void:
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var horiz_speed: float = horiz_vel.length()

	# Enter Slide if crouched while moving fast on ground
	if is_on_floor() and Input.is_action_pressed("crouch") and horiz_speed >= slide_min_speed:
		_enter_slide(horiz_vel, wish_dir)
		return

	if is_on_floor():
		var target_speed: float = sprint_speed if Input.is_action_pressed("sprint") else walk_speed
		if _dash_timer > 0.0:
			target_speed = maxf(target_speed, dash_speed * 0.9)
		if wish_dir != Vector3.ZERO:
			horiz_vel = horiz_vel.move_toward(wish_dir * target_speed, ground_accel * delta * maxf(1.0, target_speed * 0.35))
		else:
			horiz_vel = horiz_vel.move_toward(Vector3.ZERO, ground_friction * delta * 3.2)
		velocity.x = horiz_vel.x
		velocity.z = horiz_vel.z

		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity
	else:
		velocity.y -= gravity * delta
		if wish_dir != Vector3.ZERO:
			var air_target: Vector3 = wish_dir * maxf(horiz_speed, walk_speed)
			horiz_vel = horiz_vel.lerp(air_target, clampf(air_accel * delta, 0.0, 1.0))
			velocity.x = horiz_vel.x
			velocity.z = horiz_vel.z

		# Smooth Two-Phase Mantle while airborne and holding jump
		if _try_start_mantle():
			return

		# Controlled, Directional Infinite Wall-Jump
		if (is_on_wall_only() or _wall_coyote_timer > 0.0) and Input.is_action_just_pressed("jump"):
			var wn: Vector3 = get_wall_normal() if is_on_wall_only() else _last_wall_normal
			_perform_wall_jump(wish_dir, wn)

func _enter_slide(horiz_vel: Vector3, wish_dir: Vector3) -> void:
	state = State.SLIDING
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
		# Apply gentle slope acceleration downhill on ramps
		var floor_n: Vector3 = get_floor_normal()
		if floor_n.y < 0.995:
			var slope_dir: Vector3 = Vector3.DOWN.slide(floor_n)
			slope_dir.y = 0.0
			if slope_dir.length_squared() > 0.0001:
				horiz_vel += slope_dir * slide_slope_accel * delta

		# Subtle steering while sliding
		if wish_dir != Vector3.ZERO and horiz_speed > 0.1:
			var steered_dir: Vector3 = horiz_vel.normalized().lerp(wish_dir, clampf(slide_steer_accel * delta * 0.45, 0.0, 1.0)).normalized()
			horiz_vel = steered_dir * horiz_vel.length()

		# Gentle ground slide friction
		var damped_speed: float = maxf(0.0, horiz_vel.length() - slide_friction * delta)
		damped_speed = minf(damped_speed, slide_max_speed)
		if horiz_vel.length_squared() > 0.0001:
			horiz_vel = horiz_vel.normalized() * damped_speed
	else:
		velocity.y -= gravity * delta

	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	# Slide-Jump: preserve horizontal momentum + apply ~1.15x boost and return cleanly to NORMAL
	if Input.is_action_just_pressed("jump") and is_on_floor():
		var boosted: Vector3 = horiz_vel * slide_jump_boost
		if boosted.length() > slide_max_speed:
			boosted = boosted.normalized() * slide_max_speed
		velocity.x = boosted.x
		velocity.z = boosted.z
		velocity.y = jump_velocity * 1.04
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

	# Combine existing momentum with active steering direction
	var launch_horiz: Vector3 = current_horiz * 0.55 + steer * (wall_jump_steer_speed * 0.55)

	# Project out any inward velocity into the wall
	var into_wall: float = minf(0.0, launch_horiz.dot(wall_normal))
	launch_horiz -= wall_normal * into_wall

	# Ensure minimum push-off along the wall normal so the player clears the wall
	var normal_speed: float = launch_horiz.dot(wall_normal)
	if normal_speed < wall_min_push_off:
		launch_horiz += wall_normal * (wall_min_push_off - normal_speed)

	# Dampen (~0.85x) and cap (~8.0) per wall-jump for controlled infinite chaining
	launch_horiz *= wall_jump_damp
	if launch_horiz.length() > wall_jump_max_speed:
		launch_horiz = launch_horiz.normalized() * wall_jump_max_speed

	velocity.x = launch_horiz.x
	velocity.z = launch_horiz.z
	velocity.y = wall_jump_up_velocity

func _try_start_mantle() -> bool:
	if not Input.is_action_pressed("jump"):
		return false
	wall_ray.force_raycast_update()
	ledge_ray.force_raycast_update()
	if not wall_ray.is_colliding() or not ledge_ray.is_colliding():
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
	velocity = Vector3.ZERO
	if _mantle_tween != null and _mantle_tween.is_running():
		_mantle_tween.kill()

	var lift_pos: Vector3 = Vector3(global_position.x, ledge_point.y + 0.05, global_position.z)
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() > 0.001:
		fwd = fwd.normalized()
	else:
		fwd = Vector3.FORWARD
	var pull_pos: Vector3 = Vector3(ledge_point.x, ledge_point.y + 0.05, ledge_point.z) + fwd * mantle_forward_offset

	_mantle_tween = create_tween()
	_mantle_tween.set_trans(Tween.TRANS_SINE)
	_mantle_tween.set_ease(Tween.EASE_OUT)
	_mantle_tween.tween_property(self, "global_position", lift_pos, mantle_lift_time)
	_mantle_tween.tween_property(self, "global_position", pull_pos, mantle_pull_time)
	_mantle_tween.tween_callback(_finish_mantle)

func _finish_mantle() -> void:
	state = State.NORMAL
	_mantle_tween = null

func _update_head_height(delta: float) -> void:
	var target_y: float = 0.95 if state == State.SLIDING else 1.6
	head.position.y = lerpf(head.position.y, target_y, minf(1.0, delta * 14.0))

func _update_hud() -> void:
	var state_text: String = "NORMAL"
	if state == State.SLIDING:
		state_text = "SLIDING"
	elif state == State.MANTLING:
		state_text = "MANTLING"

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	state_label.text = "STATE: %s" % state_text
	speed_label.text = "SPEED: %.1f m/s" % horiz_speed

	stamina_bar_1.value = clampf(stamina_bars, 0.0, 1.0)
	stamina_bar_2.value = clampf(stamina_bars - 1.0, 0.0, 1.0)
	stamina_bar_3.value = clampf(stamina_bars - 2.0, 0.0, 1.0)

	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var peer_count: int = (multiplayer.get_peers().size() + 1) if multiplayer.has_multiplayer_peer() else 1
	peer_label.text = "PEER #%d | PLAYERS: %d | WASD · SPACE Jump/Wall/Mantle · CTRL/C Slide · SHIFT Dash" % [my_id, peer_count]
