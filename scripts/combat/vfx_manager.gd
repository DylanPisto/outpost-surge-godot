class_name VfxManager
extends RefCounted

static func spawn_burst(parent: Node, pos: Vector3, color: Color, r0: float = 0.25, r1: float = 1.6, life: float = 0.22) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	mi.mesh = sphere

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.82)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.8
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3.ONE * r0
	parent.add_child(mi)

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * r1, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)

static func spawn_tracer(parent: Node, from_pos: Vector3, to_pos: Vector3, color: Color, width: float = 0.06, life: float = 0.09) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var diff: Vector3 = to_pos - from_pos
	var dist: float = diff.length()
	if dist < 0.05:
		return

	var mi: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width, width, dist)
	mi.mesh = box

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	mi.material_override = mat
	mi.position = (from_pos + to_pos) * 0.5
	parent.add_child(mi)
	var up_vec: Vector3 = Vector3.UP if absf(diff.normalized().y) < 0.98 else Vector3.FORWARD
	mi.look_at(to_pos, up_vec)

	var tw: Tween = parent.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.tween_callback(mi.queue_free)

static func spawn_cone_arc(parent: Node, origin: Vector3, forward: Vector3, radius: float, arc_deg: float, color: Color, life: float = 0.22) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fwd: Vector3 = Vector3(forward.x, 0.0, forward.z).normalized()
	if fwd.length_squared() < 0.01:
		fwd = Vector3.FORWARD
	var half_rad: float = deg_to_rad(arc_deg * 0.5)
	var left_dir: Vector3 = fwd.rotated(Vector3.UP, half_rad)
	var right_dir: Vector3 = fwd.rotated(Vector3.UP, -half_rad)
	spawn_tracer(parent, origin, origin + left_dir * radius, color, 0.09, life)
	spawn_tracer(parent, origin, origin + right_dir * radius, color, 0.09, life)
	spawn_tracer(parent, origin + left_dir * radius, origin + fwd * radius, color, 0.11, life)
	spawn_tracer(parent, origin + fwd * radius, origin + right_dir * radius, color, 0.11, life)
	spawn_burst(parent, origin + fwd * (radius * 0.5), color, 0.35, radius * 0.55, life)

static func spawn_popup(parent: Node, pos: Vector3, text: String, color: Color) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.modulate = color
	lbl.outline_modulate = Color(0.05, 0.07, 0.11, 0.95)
	lbl.outline_size = 8
	lbl.font_size = 38
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = pos
	parent.add_child(lbl)

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y + 1.15, 0.72).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.20)
	tw.chain().tween_callback(lbl.queue_free)

static func spawn_dart_tracer(parent: Node, from_pos: Vector3, to_pos: Vector3, color: Color, life: float = 0.12) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var diff: Vector3 = to_pos - from_pos
	var dist: float = diff.length()
	if dist < 0.08:
		return
	var mid: Vector3 = (from_pos + to_pos) * 0.5
	var up_vec: Vector3 = Vector3.UP if absf(diff.normalized().y) < 0.98 else Vector3.FORWARD

	# Crisp white-hot inner needle core
	var core: MeshInstance3D = MeshInstance3D.new()
	var cbox: BoxMesh = BoxMesh.new()
	cbox.size = Vector3(0.022, 0.022, dist)
	core.mesh = cbox
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(0.88, 0.98, 1.0, 0.95)
	cmat.emission_enabled = true
	cmat.emission = Color(0.75, 0.96, 1.0)
	cmat.emission_energy_multiplier = 3.2
	core.material_override = cmat
	core.position = mid
	parent.add_child(core)
	core.look_at(to_pos, up_vec)

	# Glowing colored dart slipstream ribbon
	var halo: MeshInstance3D = MeshInstance3D.new()
	var hbox: BoxMesh = BoxMesh.new()
	hbox.size = Vector3(0.062, 0.062, dist)
	halo.mesh = hbox
	var hmat: StandardMaterial3D = StandardMaterial3D.new()
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	hmat.emission_enabled = true
	hmat.emission = color
	hmat.emission_energy_multiplier = 2.4
	halo.material_override = hmat
	halo.position = mid
	parent.add_child(halo)
	halo.look_at(to_pos, up_vec)

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(cmat, "albedo_color:a", 0.0, life)
	tw.tween_property(hmat, "albedo_color:a", 0.0, life * 1.15)
	tw.tween_property(halo, "scale:x", 0.25, life)
	tw.tween_property(halo, "scale:y", 0.25, life)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(core): core.queue_free()
		if is_instance_valid(halo): halo.queue_free()
	)

static func spawn_muzzle_flash(parent: Node, pos: Vector3, dir: Vector3, color: Color, scale_mult: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var norm_d: Vector3 = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	spawn_burst(parent, pos, color, 0.08 * scale_mult, 0.34 * scale_mult, 0.075)
	spawn_tracer(parent, pos, pos + norm_d * (0.45 * scale_mult), Color(0.95, 0.98, 1.0).lerp(color, 0.45), 0.045 * scale_mult, 0.06)

static func spawn_air_dash_fx(parent: Node, pos: Vector3, dash_dir: Vector3, color: Color) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var d: Vector3 = dash_dir.normalized() if dash_dir.length_squared() > 0.001 else Vector3.FORWARD
	var up_vec: Vector3 = Vector3.UP if absf(d.y) < 0.96 else Vector3.RIGHT
	var right_v: Vector3 = d.cross(up_vec).normalized()
	var true_up: Vector3 = right_v.cross(d).normalized()

	# Crisp expanding air-burst ring behind the dashing hero
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.46
	torus.rings = 16
	torus.ring_segments = 8
	ring.mesh = torus
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	rmat.emission_enabled = true
	rmat.emission = color
	rmat.emission_energy_multiplier = 2.4
	ring.material_override = rmat
	ring.position = pos - d * 0.25
	parent.add_child(ring)
	ring.look_at(ring.position + d, up_vec)
	ring.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	ring.scale = Vector3.ONE * 0.55

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * 2.15, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "position", pos - d * 1.15, 0.22)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(ring.queue_free)

	# 4 sleek directional wind slipstreams trailing opposite to dash direction
	var offsets: Array[Vector3] = [
		right_v * 0.42 + true_up * 0.28,
		-right_v * 0.42 + true_up * 0.28,
		right_v * 0.34 - true_up * 0.30,
		-right_v * 0.34 - true_up * 0.30,
	]
	for off: Vector3 in offsets:
		var p0: Vector3 = pos + off
		var p1: Vector3 = p0 - d * 2.4
		spawn_tracer(parent, p0, p1, Color(0.82, 0.96, 1.0).lerp(color, 0.55), 0.038, 0.18)

static func spawn_purple_gas_puff(parent: Node, pos: Vector3, drift_vel: Vector3 = Vector3(0.0, 0.6, 0.0), r0: float = 0.16, r1: float = 0.72, life: float = 0.34) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 10
	sph.rings = 6
	mi.mesh = sph

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.56, 0.16, 0.94, 0.58)
	mat.emission_enabled = true
	mat.emission = Color(0.68, 0.22, 1.0)
	mat.emission_energy_multiplier = 1.9
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3.ONE * r0
	parent.add_child(mi)

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "position", pos + drift_vel * life, life).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "scale", Vector3.ONE * r1, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)

static func spawn_shotgun_blast_fx(parent: Node, pos: Vector3, dir: Vector3, color: Color) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var d: Vector3 = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
	var up_vec: Vector3 = Vector3.UP if absf(d.y) < 0.96 else Vector3.RIGHT

	# Explosive fiery muzzle flash + expanding concussive shockwave ring
	spawn_burst(parent, pos + d * 0.12, Color(1.0, 0.90, 0.65), 0.16, 0.62, 0.09)
	spawn_burst(parent, pos + d * 0.24, color, 0.20, 0.85, 0.14)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.18
	torus.outer_radius = 0.26
	torus.rings = 16
	torus.ring_segments = 8
	ring.mesh = torus
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(1.0, 0.66, 0.22, 0.92)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.56, 0.14)
	rmat.emission_energy_multiplier = 3.0
	ring.material_override = rmat
	ring.position = pos + d * 0.22
	parent.add_child(ring)
	ring.look_at(ring.position + d, up_vec)
	ring.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	ring.scale = Vector3.ONE * 0.45

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * 2.1, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "position", pos + d * 0.95, 0.14)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(ring.queue_free)

# --------------------------------------------------------------------------------------------
# Elemental Damage Effects: Smoke, Melting Wax, Glowing Green Ooze, Stone & Metal Chunks
# --------------------------------------------------------------------------------------------

class _ElementalDebris extends Node3D:
	var vel: Vector3 = Vector3.ZERO
	var ang_vel: Vector3 = Vector3.ZERO
	var floor_y: float = 0.04
	var age: float = 0.0
	var max_life: float = 1.8
	var bounces: int = 0
	var restitution: float = 0.34
	var splat_on_floor: bool = false
	var splatted: bool = false
	var base_scale: Vector3 = Vector3.ONE
	var splat_scale: Vector3 = Vector3(2.3, 0.14, 2.3)

	func _process(delta: float) -> void:
		age += delta
		if age >= max_life:
			queue_free()
			return
		if not splatted:
			vel.y -= 20.5 * delta
			global_position += vel * delta
			if not splat_on_floor:
				rotate_x(ang_vel.x * delta)
				rotate_y(ang_vel.y * delta)
				rotate_z(ang_vel.z * delta)
			else:
				# Stretch molten wax / green ooze globs subtly along fall arc
				var spd: float = clampf(vel.length() * 0.08, 0.0, 0.45)
				scale = Vector3(base_scale.x * (1.0 - spd * 0.35), base_scale.y * (1.0 + spd), base_scale.z * (1.0 - spd * 0.35))
			if global_position.y <= floor_y:
				global_position.y = floor_y
				if splat_on_floor:
					splatted = true
					vel = Vector3.ZERO
					rotation = Vector3(0.0, randf() * TAU, 0.0)
					scale = Vector3(base_scale.x * splat_scale.x, base_scale.y * splat_scale.y, base_scale.z * splat_scale.z)
				elif absf(vel.y) > 1.1 and bounces < 3:
					vel.y = absf(vel.y) * restitution
					vel.x *= 0.62
					vel.z *= 0.62
					ang_vel *= 0.56
					bounces += 1
				else:
					vel.y = 0.0
					vel.x = lerpf(vel.x, 0.0, clampf(delta * 9.0, 0.0, 1.0))
					vel.z = lerpf(vel.z, 0.0, clampf(delta * 9.0, 0.0, 1.0))
					ang_vel = ang_vel.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))
		if age > max_life * 0.66:
			var t: float = clampf((age - max_life * 0.66) / (max_life * 0.34), 0.0, 1.0)
			var target_s: Vector3 = Vector3(base_scale.x * splat_scale.x, base_scale.y * splat_scale.y, base_scale.z * splat_scale.z) if splatted else base_scale
			scale = target_s * maxf(0.01, 1.0 - t)

static func spawn_smoke_plume(parent: Node, pos: Vector3, color: Color = Color(0.24, 0.22, 0.20), count: int = 3, radius_scale: float = 1.0, rise_speed: float = 1.8, life: float = 0.85, glow_color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var n: int = clampi(count, 1, 8)
	for i: int in range(n):
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.name = "SmokePuff_%d" % i
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 0.42
		sph.height = 0.84
		sph.radial_segments = 10
		sph.rings = 6
		mi.mesh = sph

		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var shade_jit: float = randf_range(0.88, 1.14)
		mat.albedo_color = Color(clampf(color.r * shade_jit, 0.0, 1.0), clampf(color.g * shade_jit, 0.0, 1.0), clampf(color.b * shade_jit, 0.0, 1.0), randf_range(0.46, 0.68))
		if glow_color.a > 0.01:
			mat.emission_enabled = true
			mat.emission = Color(glow_color.r, glow_color.g, glow_color.b)
			mat.emission_energy_multiplier = glow_color.a * 1.4
		mi.material_override = mat

		var off: Vector3 = Vector3(randf_range(-0.28, 0.28), randf_range(-0.12, 0.22), randf_range(-0.28, 0.28)) * radius_scale
		mi.position = pos + off
		var s0: float = randf_range(0.24, 0.42) * radius_scale
		var s1: float = randf_range(0.95, 1.55) * radius_scale
		mi.scale = Vector3.ONE * s0
		parent.add_child(mi, true)

		var drift: Vector3 = Vector3(randf_range(-0.65, 0.65), rise_speed * randf_range(0.8, 1.35), randf_range(-0.65, 0.65))
		var p_life: float = life * randf_range(0.82, 1.22)
		var tw: Tween = parent.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "position", mi.position + drift * p_life, p_life).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "scale", Vector3.ONE * s1, p_life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(mat, "albedo_color:a", 0.0, p_life)
		tw.chain().tween_callback(mi.queue_free)

static func spawn_melting_wax_splatter(parent: Node, pos: Vector3, out_dir: Vector3, floor_y: float = 0.02, count: int = 4, power: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var dir_n: Vector3 = out_dir.normalized() if out_dir.length_squared() > 0.001 else Vector3(1.0, 0.0, 0.0)
	var n: int = clampi(count, 1, 10)
	for i: int in range(n):
		var glob: _ElementalDebris = _ElementalDebris.new()
		glob.name = "MeltingWaxGlob"
		glob.splat_on_floor = true
		glob.floor_y = floor_y + 0.02
		glob.max_life = randf_range(1.65, 2.55)
		glob.splat_scale = Vector3(randf_range(2.1, 3.1), 0.14, randf_range(2.1, 3.1))

		var mi: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		var r: float = randf_range(0.065, 0.135) * clampf(power, 0.75, 1.45)
		sph.radius = r
		sph.height = r * 2.2
		sph.radial_segments = 8
		sph.rings = 5
		mi.mesh = sph

		var mat: StandardMaterial3D = StandardMaterial3D.new()
		var hot: float = randf()
		mat.albedo_color = Color(1.0, 0.62, 0.16).lerp(Color(1.0, 0.86, 0.34), hot)
		mat.roughness = 0.18
		mat.metallic = 0.05
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.48, 0.08).lerp(Color(1.0, 0.82, 0.24), hot)
		mat.emission_energy_multiplier = randf_range(1.6, 2.6)
		mi.material_override = mat
		glob.add_child(mi)

		var scatter: Vector3 = (dir_n + Vector3(randf_range(-0.85, 0.85), randf_range(-0.05, 0.38), randf_range(-0.85, 0.85))).normalized()
		glob.vel = scatter * randf_range(2.2, 4.8) * power + Vector3(0.0, randf_range(0.8, 2.2), 0.0)
		parent.add_child(glob, true)
		glob.global_position = pos + Vector3(randf_range(-0.16, 0.16), randf_range(-0.14, 0.18), randf_range(-0.16, 0.16))
		glob.base_scale = Vector3.ONE

static func spawn_green_ooze_splatter(parent: Node, pos: Vector3, out_dir: Vector3, floor_y: float = 0.02, count: int = 4, power: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var dir_n: Vector3 = out_dir.normalized() if out_dir.length_squared() > 0.001 else Vector3(1.0, 0.0, 0.0)
	var n: int = clampi(count, 1, 10)
	for i: int in range(n):
		var glob: _ElementalDebris = _ElementalDebris.new()
		glob.name = "GreenOozeGlob"
		glob.splat_on_floor = true
		glob.floor_y = floor_y + 0.02
		glob.max_life = randf_range(1.75, 2.65)
		glob.splat_scale = Vector3(randf_range(2.3, 3.4), 0.13, randf_range(2.3, 3.4))

		var mi: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		var r: float = randf_range(0.07, 0.145) * clampf(power, 0.75, 1.45)
		sph.radius = r
		sph.height = r * 2.1
		sph.radial_segments = 8
		sph.rings = 5
		mi.mesh = sph

		var mat: StandardMaterial3D = StandardMaterial3D.new()
		var hue_t: float = randf()
		mat.albedo_color = Color(0.22, 0.98, 0.34).lerp(Color(0.68, 1.0, 0.24), hue_t)
		mat.roughness = 0.14
		mat.emission_enabled = true
		mat.emission = Color(0.18, 1.0, 0.38).lerp(Color(0.62, 1.0, 0.22), hue_t)
		mat.emission_energy_multiplier = randf_range(2.1, 3.2)
		mi.material_override = mat
		glob.add_child(mi)

		var scatter: Vector3 = (dir_n + Vector3(randf_range(-0.9, 0.9), randf_range(-0.05, 0.42), randf_range(-0.9, 0.9))).normalized()
		glob.vel = scatter * randf_range(2.4, 5.2) * power + Vector3(0.0, randf_range(0.9, 2.4), 0.0)
		parent.add_child(glob, true)
		glob.global_position = pos + Vector3(randf_range(-0.18, 0.18), randf_range(-0.14, 0.18), randf_range(-0.18, 0.18))
		glob.base_scale = Vector3.ONE

static func spawn_material_chunks(parent: Node, pos: Vector3, out_dir: Vector3, floor_y: float = 0.04, material_kind: String = "stone", base_color: Color = Color(0.52, 0.46, 0.36), accent_color: Color = Color(0.95, 0.74, 0.24), count: int = 3, power: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var dir_n: Vector3 = out_dir.normalized() if out_dir.length_squared() > 0.001 else Vector3(1.0, 0.0, 0.0)
	var n: int = clampi(count, 1, 9)
	for i: int in range(n):
		var chunk: _ElementalDebris = _ElementalDebris.new()
		chunk.name = "Chunk_%s" % material_kind
		chunk.splat_on_floor = false
		chunk.floor_y = floor_y + 0.05
		chunk.max_life = randf_range(1.45, 2.30)
		chunk.restitution = 0.42 if material_kind == "metal" else (0.28 if material_kind == "stone" else 0.32)

		var mat: StandardMaterial3D = StandardMaterial3D.new()
		var mi: MeshInstance3D = MeshInstance3D.new()
		var s_mul: float = clampf(power, 0.75, 1.55)
		match material_kind:
			"metal":
				# Beveled/flat metallic iron, brass, copper, or CNC-alloy scrap plate with hot glowing edge
				var box_m: BoxMesh = BoxMesh.new()
				box_m.size = Vector3(randf_range(0.12, 0.26), randf_range(0.05, 0.12), randf_range(0.10, 0.22)) * s_mul
				mi.mesh = box_m
				mat.albedo_color = base_color.lerp(accent_color, 0.25 if (i % 2 == 0) else 0.0)
				mat.metallic = 0.86
				mat.roughness = 0.30
				mat.emission_enabled = true
				mat.emission = accent_color * 0.55
				mat.emission_energy_multiplier = 0.85
			"stone":
				# Heavy chunky sandstone/granite rubble boulder (main block + chipped bevel corner)
				var box_s: BoxMesh = BoxMesh.new()
				box_s.size = Vector3(randf_range(0.11, 0.24), randf_range(0.10, 0.22), randf_range(0.11, 0.23)) * s_mul
				mi.mesh = box_s
				mat.albedo_color = base_color * randf_range(0.84, 1.12)
				mat.metallic = 0.08
				mat.roughness = 0.88
				if i == 0:
					mat.emission_enabled = true
					mat.emission = accent_color * 0.45
					mat.emission_energy_multiplier = 0.65
				# Add jagged sub-facet to read as real fractured rock!
				var sub: MeshInstance3D = MeshInstance3D.new()
				var sub_b: BoxMesh = BoxMesh.new()
				sub_b.size = box_s.size * 0.64
				sub.mesh = sub_b
				sub.position = Vector3(box_s.size.x * 0.28, box_s.size.y * 0.22, -box_s.size.z * 0.22)
				sub.rotation_degrees = Vector3(24.0, 35.0, -18.0)
				sub.material_override = mat
				chunk.add_child(sub)
			"bark":
				# Long jagged petrified bark splinter
				var box_k: BoxMesh = BoxMesh.new()
				box_k.size = Vector3(randf_range(0.08, 0.16), randf_range(0.16, 0.30), randf_range(0.06, 0.12)) * s_mul
				mi.mesh = box_k
				mat.albedo_color = base_color * randf_range(0.86, 1.15)
				mat.metallic = 0.06
				mat.roughness = 0.86
			_:
				var box_d: BoxMesh = BoxMesh.new()
				box_d.size = Vector3.ONE * (0.14 * s_mul)
				mi.mesh = box_d
				mat.albedo_color = base_color

		mi.material_override = mat
		chunk.add_child(mi)

		var scatter: Vector3 = (dir_n + Vector3(randf_range(-0.85, 0.85), randf_range(0.25, 1.05), randf_range(-0.85, 0.85))).normalized()
		chunk.vel = scatter * randf_range(3.6, 8.2) * power + Vector3(0.0, randf_range(2.0, 5.2) * power, 0.0)
		chunk.ang_vel = Vector3(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))
		parent.add_child(chunk, true)
		chunk.global_position = pos + Vector3(randf_range(-0.18, 0.18), randf_range(-0.15, 0.20), randf_range(-0.18, 0.18))
		chunk.base_scale = Vector3.ONE

