class_name EnemyLineup
extends Node3D

@export var auto_cycle_animations: bool = true
@export var walk_phase_duration: float = 4.0
@export var run_phase_duration: float = 3.0
@export var idle_phase_duration: float = 2.5

var _anim_players: Array[AnimationPlayer] = []
var _is_flyer: Array[bool] = []
var _phase_timer: float = 0.0
var _phase_index: int = 0 # 0=walk/fly, 1=run/fly, 2=idle

func _ready() -> void:
	var models_root: Node3D = get_node_or_null("Models") as Node3D
	if models_root == null:
		return
	var idx: int = 0
	for child: Node in models_root.get_children():
		var ap: AnimationPlayer = _find_animation_player(child)
		var flyer: bool = false
		if ap != null:
			_ensure_loop_modes(ap)
			_anim_players.append(ap)
			flyer = ap.has_animation("fly")
			_is_flyer.append(flyer)
			var start_clip: String = _pick_clip_for_phase(ap, flyer, 0)
			if not start_clip.is_empty():
				ap.play(start_clip, 0.2)
				var anim_res: Animation = ap.get_animation(start_clip)
				if anim_res != null and anim_res.length > 0.05:
					ap.seek(fmod(float(idx) * 0.23, anim_res.length), true)
		if not flyer and child is Node3D:
			_ground_model(child as Node3D)
		idx += 1

func _ground_model(node: Node3D) -> void:
	var sk_list: Array[Node] = node.find_children("*", "Skeleton3D", true, false)
	if sk_list.is_empty():
		return
	var sk: Skeleton3D = sk_list[0] as Skeleton3D
	sk.force_update_all_bone_transforms()
	var inv_node: Transform3D = node.global_transform.affine_inverse()
	var sk_in_node: Transform3D = inv_node * sk.global_transform
	var min_y: float = 1.0e9
	for mi_n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = mi_n as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var skin: Skin = mi.skin
		for surf: int in range(mi.mesh.get_surface_count()):
			var arrays: Array = mi.mesh.surface_get_arrays(surf)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var bones: Variant = arrays[Mesh.ARRAY_BONES]
			var weights: Variant = arrays[Mesh.ARRAY_WEIGHTS]
			if verts.is_empty() or bones == null or weights == null:
				continue
			var bones_arr: PackedInt32Array = bones as PackedInt32Array
			var weights_arr: PackedFloat32Array = weights as PackedFloat32Array
			if bones_arr.is_empty() or weights_arr.is_empty():
				continue
			var bpc: int = bones_arr.size() / verts.size()
			if bpc <= 0:
				continue
			var step: int = maxi(1, verts.size() / 300)
			for vi: int in range(0, verts.size(), step):
				var v: Vector3 = verts[vi]
				var out: Vector3 = Vector3.ZERO
				for j: int in range(bpc):
					var w: float = weights_arr[vi * bpc + j]
					if w <= 0.0001:
						continue
					var bi: int = bones_arr[vi * bpc + j]
					var bname: String = skin.get_bind_name(bi)
					var bone_id: int = sk.find_bone(bname) if not bname.is_empty() else skin.get_bind_bone(bi)
					var xf: Transform3D = sk_in_node * sk.get_bone_global_pose(bone_id) * skin.get_bind_pose(bi)
					out += (xf * v) * w
				min_y = minf(min_y, out.y)
	if min_y < -0.05 and min_y > -10.0:
		node.position.y -= min_y

func _process(delta: float) -> void:
	if not auto_cycle_animations or _anim_players.is_empty():
		return
	_phase_timer += delta
	var limit: float = walk_phase_duration
	if _phase_index == 1:
		limit = run_phase_duration
	elif _phase_index == 2:
		limit = idle_phase_duration
	if _phase_timer >= limit:
		_phase_timer = 0.0
		_phase_index = (_phase_index + 1) % 3
		for i: int in range(_anim_players.size()):
			var ap: AnimationPlayer = _anim_players[i]
			if ap == null or not is_instance_valid(ap):
				continue
			var clip: String = _pick_clip_for_phase(ap, _is_flyer[i], _phase_index)
			if not clip.is_empty() and ap.current_animation != clip:
				ap.play(clip, 0.25)

func _pick_clip_for_phase(ap: AnimationPlayer, flyer: bool, phase: int) -> String:
	if flyer and ap.has_animation("fly") and phase != 2:
		return "fly"
	if phase == 0:
		if ap.has_animation("walk"):
			return "walk"
		if ap.has_animation("run"):
			return "run"
	elif phase == 1:
		if ap.has_animation("run"):
			return "run"
		if ap.has_animation("walk"):
			return "walk"
	if ap.has_animation("idle"):
		return "idle"
	var list: PackedStringArray = ap.get_animation_list()
	return list[0] if not list.is_empty() else ""

func _ensure_loop_modes(ap: AnimationPlayer) -> void:
	for clip_name: String in ["idle", "walk", "run", "fly"]:
		if ap.has_animation(clip_name):
			var anim: Animation = ap.get_animation(clip_name)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch: Node in node.get_children():
		var found: AnimationPlayer = _find_animation_player(ch)
		if found != null:
			return found
	return null
