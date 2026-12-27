class_name GymHud
extends CanvasLayer

@export var player_path: NodePath

var _player: PlayerController

# Top Telemetry Bar
var _hero_badge: Label
var _speed_lbl: Label
var _peak_slide_lbl: Label
var _last_jump_lbl: Label
var _hero_btns: Array[Button] = []

# Center Crosshair & Callouts
var _crosshair_dot: ColorRect
var _hitmarker_box: Control
var _hit_lines: Array[ColorRect] = []
var _callout_panel: PanelContainer
var _callout_lbl: Label
var _dash_win_bar: ProgressBar
var _parry_flash_rect: ColorRect

# Bottom-Left HP & Stamina + Defense/Melee Chips
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _stam_bar: ProgressBar
var _stam_lbl: Label
var _melee_lbl: Label
var _def_lbl: Label
var _shield_bar: ProgressBar

# Bottom-Right Weapon & Ammo + Controls
var _weapon_lbl: Label
var _ammo_lbl: Label
var _controls_lbl: Label

# Slide-out [T] Live Tune Drawer
var _tune_panel: PanelContainer
var _tune_sliders: Array[Dictionary] = []

func _ready() -> void:
	layer = 10
	if not player_path.is_empty():
		_player = get_node_or_null(player_path) as PlayerController
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as PlayerController
	if _player != null:
		_player.hero_changed.connect(_on_hero_changed)
	_build_ui()
	_sync_sliders_from_player()

func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as PlayerController
		if _player != null:
			if not _player.hero_changed.is_connected(_on_hero_changed):
				_player.hero_changed.connect(_on_hero_changed)
			_sync_sliders_from_player()
		return

	_update_telemetry()
	_update_crosshair()
	_update_combat_bars()

	if _tune_panel != null and _tune_panel.visible != _player.tune_open:
		_tune_panel.visible = _player.tune_open
		if _tune_panel.visible:
			_sync_sliders_from_player()

func _on_hero_changed(_new_id: int) -> void:
	_update_hero_buttons()

func _update_hero_buttons() -> void:
	if _player == null:
		return
	for i in range(_hero_btns.size()):
		var btn := _hero_btns[i]
		var active := (i == _player.hero_id)
		btn.modulate = Color(1.0, 0.92, 0.45) if active else Color(0.80, 0.86, 0.94)

func _update_telemetry() -> void:
	var h: Dictionary = _player.hero
	var h_name: String = h.get("name", "HERO")
	var h_role: String = h.get("role", "ROLE")
	var h_col: Color = h.get("color", Color.WHITE)
	_hero_badge.text = "  %s [%s]  " % [h_name, h_role]
	_hero_badge.modulate = h_col

	_speed_lbl.text = "SPD: %4d u/s" % int(roundf(_player.current_speed_u))
	if _player.is_sliding:
		_speed_lbl.modulate = Color(0.28, 0.95, 1.0)
	else:
		_speed_lbl.modulate = Color(0.95, 0.97, 1.0)

	_peak_slide_lbl.text = "PEAK SLIDE: %4d u/s" % int(roundf(_player.peak_slide_u))
	_last_jump_lbl.text = "LAST JUMP: %4du (%s)" % [int(roundf(_player.last_jump_dist_u)), _player.last_jump_kind]

	if _player.callout_timer > 0.0 and not _player.last_callout.is_empty():
		_callout_panel.visible = true
		_callout_lbl.text = _player.last_callout
	else:
		_callout_panel.visible = false

	# Dash-Jump timing window bar
	if _player.dash_jump_avail and _player.since_ground_dash <= _player.dash_jump_win_max:
		_dash_win_bar.visible = true
		_dash_win_bar.max_value = _player.dash_jump_win_max
		_dash_win_bar.value = _player.dash_jump_win_max - _player.since_ground_dash
		var in_sweet := _player.since_ground_dash >= _player.dash_jump_win_min
		_dash_win_bar.modulate = Color(0.25, 1.0, 0.55) if in_sweet else Color(1.0, 0.80, 0.24)
	else:
		_dash_win_bar.visible = false

func _update_crosshair() -> void:
	if _player.hitmarker_timer > 0.0:
		_hitmarker_box.visible = true
		var crit := _player.crit_hitmarker_timer > 0.0
		var c := Color(1.0, 0.42, 0.16) if crit else Color(1.0, 1.0, 1.0)
		for line in _hit_lines:
			line.color = c
	else:
		_hitmarker_box.visible = false

	if _player.parry_flash_timer > 0.0:
		_parry_flash_rect.visible = true
		_parry_flash_rect.color = Color(1.0, 0.88, 0.24, clampf(_player.parry_flash_timer * 1.4, 0.0, 0.28))
	elif _player.parry_window_left > 0.0:
		_parry_flash_rect.visible = true
		_parry_flash_rect.color = Color(1.0, 0.90, 0.35, 0.12)
	else:
		_parry_flash_rect.visible = false

func _update_combat_bars() -> void:
	_hp_bar.max_value = _player.max_hp
	_hp_bar.value = _player.hp
	_hp_lbl.text = "HP %d / %d" % [int(ceilf(_player.hp)), int(_player.max_hp)]

	_stam_bar.max_value = float(_player.max_stamina)
	_stam_bar.value = _player.stamina
	_stam_lbl.text = "STAMINA %d / %d" % [int(floorf(_player.stamina)), _player.max_stamina]

	if _player.melee_cd_left <= 0.0:
		_melee_lbl.text = "[X/MMB] MELEE: READY"
		_melee_lbl.modulate = Color(0.45, 0.96, 0.56)
	else:
		_melee_lbl.text = "[X/MMB] MELEE: %.1fs" % _player.melee_cd_left
		_melee_lbl.modulate = Color(0.75, 0.78, 0.84)

	var def_type: String = _player.hero.get("defense", "parry")
	if def_type == "block":
		_shield_bar.visible = true
		_shield_bar.max_value = _player.shield_meter_max
		_shield_bar.value = _player.shield_meter
		if _player.block_lockout_left > 0.0:
			_def_lbl.text = "[RMB] SHIELD BROKEN (%.1fs)" % _player.block_lockout_left
			_def_lbl.modulate = Color(1.0, 0.38, 0.32)
		elif _player.is_blocking:
			_def_lbl.text = "[RMB] BLOCKING (%d)" % int(_player.shield_meter)
			_def_lbl.modulate = Color(0.32, 0.88, 1.0)
		else:
			_def_lbl.text = "[RMB] HEAVY BLOCK (%d/%d)" % [int(_player.shield_meter), int(_player.shield_meter_max)]
			_def_lbl.modulate = Color(0.86, 0.92, 1.0)
	else:
		_shield_bar.visible = false
		if _player.parry_window_left > 0.0:
			_def_lbl.text = "[RMB] PARRY ACTIVE!"
			_def_lbl.modulate = Color(1.0, 0.90, 0.25)
		elif _player.parry_cd_left > 0.0:
			_def_lbl.text = "[RMB] PARRY LOCKED (%.1fs)" % _player.parry_cd_left
			_def_lbl.modulate = Color(1.0, 0.45, 0.38)
		else:
			_def_lbl.text = "[RMB] PERFECT PARRY READY"
			_def_lbl.modulate = Color(0.45, 0.96, 0.56)

	var wname: String = _player.hero.get("weapon_name", "WEAPON")
	if _player.is_sliding:
		_weapon_lbl.text = "%s (ENDLESS SLIDE)" % wname
		_weapon_lbl.modulate = Color(0.28, 0.94, 1.0)
		_ammo_lbl.text = "∞ / %d" % _player.max_ammo
	elif _player.reloading:
		_weapon_lbl.text = "%s (RELOADING...)" % wname
		_weapon_lbl.modulate = Color(1.0, 0.78, 0.30)
		_ammo_lbl.text = "%d / %d" % [_player.ammo, _player.max_ammo]
	else:
		_weapon_lbl.text = wname
		_weapon_lbl.modulate = Color(0.95, 0.97, 1.0)
		_ammo_lbl.text = "%d / %d" % [_player.ammo, _player.max_ammo]

func _build_ui() -> void:
	# Parry screen flash overlay
	_parry_flash_rect = ColorRect.new()
	_parry_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_parry_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parry_flash_rect.visible = false
	add_child(_parry_flash_rect)

	# Top telemetry bar
	var top_panel := PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_left = 14
	top_panel.offset_right = -14
	top_panel.offset_top = 10
	top_panel.offset_bottom = 56
	add_child(top_panel)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 14)
	top_panel.add_child(top_hbox)

	_hero_badge = Label.new()
	_hero_badge.text = "PHANTOM [DPS]"
	top_hbox.add_child(_hero_badge)

	_speed_lbl = Label.new()
	_speed_lbl.text = "SPD: 0 u/s"
	top_hbox.add_child(_speed_lbl)

	_peak_slide_lbl = Label.new()
	_peak_slide_lbl.text = "PEAK SLIDE: 0 u/s"
	top_hbox.add_child(_peak_slide_lbl)

	_last_jump_lbl = Label.new()
	_last_jump_lbl.text = "LAST JUMP: 0u (---)"
	top_hbox.add_child(_last_jump_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(spacer)

	var hero_labels := ["F1 VANGUARD", "F2 PHANTOM", "F3 AEGIS"]
	for i in range(hero_labels.size()):
		var btn := Button.new()
		btn.text = hero_labels[i]
		btn.focus_mode = Control.FOCUS_NONE
		var hid := i
		btn.pressed.connect(func() -> void:
			if _player != null:
				_player.select_hero(hid)
		)
		top_hbox.add_child(btn)
		_hero_btns.append(btn)
	_update_hero_buttons()

	var tune_btn := Button.new()
	tune_btn.text = "[T] TUNE"
	tune_btn.focus_mode = Control.FOCUS_NONE
	tune_btn.pressed.connect(func() -> void:
		if _player != null:
			_player.tune_open = not _player.tune_open
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if _player.tune_open else Input.MOUSE_MODE_CAPTURED)
	)
	top_hbox.add_child(tune_btn)

	var reset_btn := Button.new()
	reset_btn.text = "[B] RESET"
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(func() -> void:
		if _player != null:
			_player.reset_gym_state()
	)
	top_hbox.add_child(reset_btn)

	# Center Crosshair + Hitmarker + Callout
	var center_ctrl := Control.new()
	center_ctrl.set_anchors_preset(Control.PRESET_CENTER)
	center_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_ctrl)

	_crosshair_dot = ColorRect.new()
	_crosshair_dot.size = Vector2(4, 4)
	_crosshair_dot.position = Vector2(-2, -2)
	_crosshair_dot.color = Color(0.95, 0.98, 1.0, 0.90)
	_crosshair_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_ctrl.add_child(_crosshair_dot)

	_hitmarker_box = Control.new()
	_hitmarker_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hitmarker_box.visible = false
	center_ctrl.add_child(_hitmarker_box)
	var tick_offsets := [
		Vector2(-10, -10), Vector2(6, -10),
		Vector2(-10, 6), Vector2(6, 6)
	]
	for off in tick_offsets:
		var r := ColorRect.new()
		r.size = Vector2(4, 4)
		r.position = off
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hitmarker_box.add_child(r)
		_hit_lines.append(r)

	_dash_win_bar = ProgressBar.new()
	_dash_win_bar.position = Vector2(-70, 24)
	_dash_win_bar.size = Vector2(140, 8)
	_dash_win_bar.show_percentage = false
	_dash_win_bar.visible = false
	center_ctrl.add_child(_dash_win_bar)

	_callout_panel = PanelContainer.new()
	_callout_panel.position = Vector2(-150, -76)
	_callout_panel.custom_minimum_size = Vector2(300, 32)
	_callout_panel.visible = false
	_callout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_ctrl.add_child(_callout_panel)

	_callout_lbl = Label.new()
	_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_lbl.modulate = Color(1.0, 0.90, 0.35)
	_callout_panel.add_child(_callout_lbl)

	# Bottom-Left Combat & Defense Panel
	var bl_panel := PanelContainer.new()
	bl_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl_panel.offset_left = 18
	bl_panel.offset_bottom = -18
	bl_panel.offset_right = 360
	bl_panel.offset_top = -175
	add_child(bl_panel)

	var bl_vbox := VBoxContainer.new()
	bl_vbox.add_theme_constant_override("separation", 5)
	bl_panel.add_child(bl_vbox)

	_hp_lbl = Label.new()
	bl_vbox.add_child(_hp_lbl)
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 16)
	_hp_bar.show_percentage = false
	_hp_bar.modulate = Color(0.28, 0.92, 0.50)
	bl_vbox.add_child(_hp_bar)

	_stam_lbl = Label.new()
	bl_vbox.add_child(_stam_lbl)
	_stam_bar = ProgressBar.new()
	_stam_bar.custom_minimum_size = Vector2(0, 12)
	_stam_bar.show_percentage = false
	_stam_bar.modulate = Color(0.24, 0.84, 1.0)
	bl_vbox.add_child(_stam_bar)

	_melee_lbl = Label.new()
	bl_vbox.add_child(_melee_lbl)

	_def_lbl = Label.new()
	bl_vbox.add_child(_def_lbl)

	_shield_bar = ProgressBar.new()
	_shield_bar.custom_minimum_size = Vector2(0, 10)
	_shield_bar.show_percentage = false
	_shield_bar.modulate = Color(0.32, 0.85, 1.0)
	_shield_bar.visible = false
	bl_vbox.add_child(_shield_bar)

	# Bottom-Right Weapon & Controls
	var br_panel := PanelContainer.new()
	br_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br_panel.offset_right = -18
	br_panel.offset_bottom = -18
	br_panel.offset_left = -380
	br_panel.offset_top = -148
	add_child(br_panel)

	var br_vbox := VBoxContainer.new()
	br_vbox.add_theme_constant_override("separation", 4)
	br_panel.add_child(br_vbox)

	_weapon_lbl = Label.new()
	_weapon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	br_vbox.add_child(_weapon_lbl)

	_ammo_lbl = Label.new()
	_ammo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	br_vbox.add_child(_ammo_lbl)

	_controls_lbl = Label.new()
	_controls_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_controls_lbl.modulate = Color(0.74, 0.80, 0.88)
	_controls_lbl.text = "WASD Move | SHIFT Dash | SPACE Jump/Wall/Mantle\nCTRL Slide | LMB Fire | R Reload | X/MMB Melee\nRMB Parry (DPS/Heal) or Block (Tank) | ESC Mouse"
	br_vbox.add_child(_controls_lbl)

	# Slide-Out [T] Live Tuning Drawer
	_build_tune_drawer()

func _build_tune_drawer() -> void:
	_tune_panel = PanelContainer.new()
	_tune_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_tune_panel.offset_right = -16
	_tune_panel.offset_left = -360
	_tune_panel.offset_top = -250
	_tune_panel.offset_bottom = 250
	_tune_panel.visible = false
	add_child(_tune_panel)

	var scroll := ScrollContainer.new()
	_tune_panel.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(315, 0)
	vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(vbox)

	var header := Label.new()
	header.text = "LIVE GYM TUNING ([T] TO CLOSE)"
	header.modulate = Color(0.32, 0.90, 1.0)
	vbox.add_child(header)

	var specs := [
		{"prop": "ground_friction_mult", "label": "Ground Friction Mult", "min": 0.4, "max": 2.2, "step": 0.05},
		{"prop": "air_friction_mult", "label": "Air Friction Mult", "min": 0.2, "max": 2.2, "step": 0.05},
		{"prop": "slide_friction", "label": "Slide Friction", "min": 0.15, "max": 1.6, "step": 0.02},
		{"prop": "slope_accel_u", "label": "Slope Accel (u/s²)", "min": 300.0, "max": 1600.0, "step": 20.0},
		{"prop": "jump_vz_u", "label": "Jump Vel (u/s)", "min": 280.0, "max": 580.0, "step": 10.0},
		{"prop": "dash_speed_u", "label": "Dash Speed (u/s)", "min": 380.0, "max": 850.0, "step": 10.0},
		{"prop": "dash_jump_h_u", "label": "Dash-Jump Horiz", "min": 360.0, "max": 820.0, "step": 10.0},
		{"prop": "dash_jump_v_u", "label": "Dash-Jump Vert", "min": 250.0, "max": 560.0, "step": 10.0},
		{"prop": "wall_kick_up_u", "label": "Wall-Jump Up", "min": 220.0, "max": 540.0, "step": 10.0},
		{"prop": "melee_cd", "label": "Melee Cooldown (s)", "min": 0.5, "max": 3.5, "step": 0.1},
		{"prop": "melee_lunge_u", "label": "Melee Lunge (u)", "min": 60.0, "max": 280.0, "step": 10.0},
		{"prop": "parry_window", "label": "Parry Window (s)", "min": 0.12, "max": 0.60, "step": 0.02},
		{"prop": "parry_whiff_cd", "label": "Parry Whiff CD (s)", "min": 1.0, "max": 6.0, "step": 0.1},
		{"prop": "shield_meter_max", "label": "Tank Shield Pool", "min": 200.0, "max": 1000.0, "step": 25.0},
	]

	for spec in specs:
		var lbl := Label.new()
		vbox.add_child(lbl)

		var slider := HSlider.new()
		slider.min_value = spec["min"]
		slider.max_value = spec["max"]
		slider.step = spec["step"]
		slider.focus_mode = Control.FOCUS_NONE
		var prop_name: String = spec["prop"]
		var base_txt: String = spec["label"]
		slider.value_changed.connect(func(v: float) -> void:
			lbl.text = "%s: %.2f" % [base_txt, v]
			if _player != null:
				_player.set(prop_name, v)
				if prop_name == "shield_meter_max":
					_player.shield_meter = minf(_player.shield_meter, v)
		)
		vbox.add_child(slider)
		_tune_sliders.append({"prop": prop_name, "label": base_txt, "lbl": lbl, "slider": slider})

func _sync_sliders_from_player() -> void:
	if _player == null:
		return
	for item in _tune_sliders:
		var prop_name: String = item["prop"]
		var val: float = float(_player.get(prop_name))
		var slider: HSlider = item["slider"]
		var lbl: Label = item["lbl"]
		var base_txt: String = item["label"]
		slider.set_value_no_signal(val)
		lbl.text = "%s: %.2f" % [base_txt, val]
