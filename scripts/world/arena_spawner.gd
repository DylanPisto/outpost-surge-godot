class_name ArenaSpawner
extends Node3D
## Server-authoritative Combat Arena for Mountain 1 (The Tallow Foundry).
## Step on the glowing pad to start. Deliberate combo squads (no random trickle), escalating forever.

enum RunState { IDLE, COUNTDOWN, ACTIVE, INTERMISSION }

const SQUADS: Array[Dictionary] = [
	{"archer": 2, "sapper": 1},
	{"sapper": 3, "archer": 2},
	{"brute": 1, "medic": 1, "sapper": 2},
	{"brute": 1, "medic": 1, "sapper": 2, "archer": 2}, # Foundry Crucible
	{"weaver": 1, "sapper": 2, "archer": 1},            # Boss: Candle-Weaver
]
const SQUADS_M2: Array[Dictionary] = [
	{"lynx": 2, "boar": 1},
	{"boar": 1, "hawk": 2},
	{"stag": 1, "boar": 1, "lynx": 2, "hawk": 1},          # Canopy Ambush
	{"bear": 1, "stag": 1, "hawk": 2, "lynx": 1},
	{"fabricator": 1, "lynx": 1, "hawk": 1},                # Boss: Arbor Fabricator
]
const SQUADS_M3: Array[Dictionary] = [
	{"sentry": 2, "slayer": 1},
	{"mystic": 1, "slayer": 2, "sentry": 1},
	{"goliath": 1, "mystic": 1, "sentry": 2},
	{"mystic": 1, "goliath": 1, "sentry": 2, "slayer": 1},  # Belfry Checkmate
	{"archdemon": 1, "sentry": 1, "slayer": 1},             # Final Boss: Stone Archdemon
]
const KIND_KEYS: Dictionary = {
	"archer": 0, "sapper": 1, "medic": 2, "brute": 3, "weaver": 4,
	"stag": 5, "bear": 6, "boar": 7, "lynx": 8, "hawk": 9, "fabricator": 10,
	"sentry": 11, "mystic": 12, "slayer": 13, "goliath": 14, "archdemon": 15,
}
const MOUNTAIN_TITLES: Array[String] = ["", "THE TALLOW FOUNDRY", "THE CANOPY", "THE SHATTERED BELFRY"]

@export var arena_radius: float = 12.0
@export var countdown_seconds: float = 4.0
@export var intermission_seconds: float = 5.0
@export var spawn_stagger: float = 0.35
@export var hp_growth_per_wave: float = 0.14
@export var dmg_growth_per_wave: float = 0.07
@export var extra_player_hp: float = 0.55
@export var tier_hp_bonus: float = 0.45

var state: int = RunState.IDLE
var mountain: int = 1
var wave: int = 0
var _timer: float = 0.0
var _enemy_seq: int = 0
var _spawning: bool = false
var _players_on_pad: int = 0

@onready var enemies: Node3D = $Enemies
@onready var pad: Area3D = $StartPad
@onready var banner: Label3D = $Banner
@onready var pad2: Area3D = get_node_or_null("StartPad2") as Area3D
@onready var pad3: Area3D = get_node_or_null("StartPad3") as Area3D

func _ready() -> void:
	add_to_group("arena_spawner")
	pad.collision_mask = 2
	pad.body_entered.connect(_on_pad_entered.bind(1))
	if pad2 != null:
		pad2.collision_mask = 2
		pad2.body_entered.connect(_on_pad_entered.bind(2))
		var pm: StandardMaterial3D = StandardMaterial3D.new()
		pm.albedo_color = Color(0.25, 0.85, 0.35)
		pm.emission_enabled = true
		pm.emission = Color(0.15, 0.7, 0.25)
		for c: Node in pad2.get_children():
			var mi: MeshInstance3D = c as MeshInstance3D
			if mi != null:
				mi.material_override = pm
	if pad3 != null:
		pad3.collision_mask = 2
		pad3.body_entered.connect(_on_pad_entered.bind(3))
		var pm3: StandardMaterial3D = StandardMaterial3D.new()
		pm3.albedo_color = Color(0.35, 0.82, 1.0)
		pm3.emission_enabled = true
		pm3.emission = Color(0.2, 0.65, 0.95)
		for c: Node in pad3.get_children():
			var mi3: MeshInstance3D = c as MeshInstance3D
			if mi3 != null:
				mi3.material_override = pm3
	_set_banner("COMBAT ARENA\nPad 1: FOUNDRY  ·  Pad 2: CANOPY  ·  Pad 3: BELFRY")

func _unhandled_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k == null or not k.pressed or k.echo or k.keycode != KEY_BACKSPACE or state == RunState.IDLE:
		return
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_stop_rpc.rpc_id(1)
	else:
		stop_run()

@rpc("any_peer", "call_remote", "reliable")
func _stop_rpc() -> void:
	if _is_server_or_solo():
		stop_run()

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _on_pad_entered(body: Node3D, which: int) -> void:
	if not _is_server_or_solo() or state != RunState.IDLE:
		return
	if body is PlayerController:
		start_run(which)

func start_run(which: int = 1) -> void:
	if not _is_server_or_solo() or state != RunState.IDLE:
		return
	mountain = clampi(which, 1, 3)
	wave = 0
	state = RunState.COUNTDOWN
	_timer = countdown_seconds
	_set_banner("GET READY…\n[BACKSPACE] stop run")

func stop_run() -> void:
	if not _is_server_or_solo():
		return
	state = RunState.IDLE
	for e: FoundryEnemy in alive_enemies():
		e.take_damage(1.0e9, Vector3.ZERO, false, 0.0, Vector3.ZERO, 0)
	for c: Node in enemies.get_children():
		if c is ResinSnare or c is WaxSlick or c is EnemyOrb or c is CSGBox3D:
			c.queue_free()
	_set_banner("RUN STOPPED — reached wave %d\nStep on a pad to try again" % wave)

func alive_enemies() -> Array[FoundryEnemy]:
	var out: Array[FoundryEnemy] = []
	for n: Node in enemies.get_children():
		var e: FoundryEnemy = n as FoundryEnemy
		if e != null and not e.is_dead():
			out.append(e)
	return out

func _physics_process(delta: float) -> void:
	if not _is_server_or_solo():
		return
	match state:
		RunState.COUNTDOWN:
			_timer -= delta
			if _timer <= 0.0:
				_begin_wave(wave + 1)
		RunState.ACTIVE:
			if not _spawning and alive_enemies().is_empty():
				state = RunState.INTERMISSION
				_timer = intermission_seconds
				_set_banner("WAVE %d CLEARED\nNext squad in %d…" % [wave, int(ceil(_timer))])
		RunState.INTERMISSION:
			_timer -= delta
			_set_banner("WAVE %d CLEARED\nNext squad in %d…" % [wave, int(ceil(maxf(_timer, 0.0)))])
			if _timer <= 0.0:
				_begin_wave(wave + 1)

func _player_count() -> int:
	return maxi(1, get_tree().get_nodes_in_group("player").size())

func _begin_wave(w: int) -> void:
	wave = w
	state = RunState.ACTIVE
	var table: Array[Dictionary] = SQUADS
	if mountain == 2:
		table = SQUADS_M2
	elif mountain == 3:
		table = SQUADS_M3
	var idx: int = (w - 1) % table.size()
	var tier: int = (w - 1) / table.size()
	var squad: Dictionary = table[idx]
	var is_boss: bool = squad.has("weaver") or squad.has("fabricator") or squad.has("archdemon")
	var boss_name: String = "CANDLE-WEAVER"
	if mountain == 2:
		boss_name = "ARBOR FABRICATOR"
	elif mountain == 3:
		boss_name = "STONE ARCHDEMON"
	_set_banner("%s\nWAVE %d%s\n[BACKSPACE] stop run" % [MOUNTAIN_TITLES[mountain], w, "  —  BOSS: " + boss_name if is_boss else ""])
	var hp: float = (1.0 + hp_growth_per_wave * float(w - 1) + tier_hp_bonus * float(tier)) * (1.0 + extra_player_hp * float(_player_count() - 1))
	var dmg: float = 1.0 + dmg_growth_per_wave * float(w - 1)
	_spawn_squad(squad, tier, hp, dmg)

func _spawn_squad(squad: Dictionary, tier: int, hp: float, dmg: float) -> void:
	_spawning = true
	var list: Array[int] = []
	for key: Variant in squad.keys():
		var count: int = int(squad[key]) + (tier if (key == "sapper" or key == "archer" or key == "lynx" or key == "hawk" or key == "sentry" or key == "slayer") else 0)
		for i: int in range(count):
			list.append(int(KIND_KEYS[key]))
	list.shuffle()
	var ring_i: int = 0
	for k: int in list:
		if state != RunState.ACTIVE:
			break
		var ang: float = TAU * (float(ring_i) / float(maxi(1, list.size()))) + randf() * 0.4
		ring_i += 1
		var is_boss_kind: bool = k == FoundryEnemy.Kind.WEAVER or k == FoundryEnemy.Kind.FABRICATOR or k == FoundryEnemy.Kind.ARCHDEMON
		var pos: Vector3 = global_position + Vector3(cos(ang), 0.0, sin(ang)) * (arena_radius * (0.55 if is_boss_kind else 0.9))
		_spawn_enemy(k, pos, hp, dmg)
		await get_tree().create_timer(spawn_stagger).timeout
		if state != RunState.ACTIVE:
			break
	_spawning = false

func spawn_adds(k: int, count: int, near: Vector3) -> void:
	if not _is_server_or_solo():
		return
	var live_adds: int = 0
	for c: Node in enemies.get_children():
		var e: FoundryEnemy = c as FoundryEnemy
		if e != null and not e.is_dead() and not e.is_boss():
			live_adds += 1
	var allow: int = mini(count, maxi(0, 4 - live_adds))
	if allow <= 0:
		return
	var add_hp: float = (1.0 + hp_growth_per_wave * float(wave - 1)) * 0.60
	var add_dmg: float = 1.0 + dmg_growth_per_wave * float(wave - 1)
	for i: int in range(allow):
		var target_pos: Vector3 = near
		if count > 1:
			var ang: float = TAU * float(i) / float(allow) + randf() * 0.35
			target_pos = near + Vector3(cos(ang), 0.0, sin(ang)) * 6.5
		# Keep tactical adds cleanly inside arena bounds
		var rel: Vector3 = target_pos - global_position
		var flat_len: float = Vector2(rel.x, rel.z).length()
		var max_r: float = maxf(6.0, arena_radius - 2.2)
		if flat_len > max_r:
			var sc: float = max_r / flat_len
			target_pos.x = global_position.x + rel.x * sc
			target_pos.z = global_position.z + rel.z * sc
		target_pos.y = global_position.y + 0.05
		_spawn_enemy(k, target_pos, add_hp, add_dmg)

func _spawn_enemy(k: int, pos: Vector3, hp: float, dmg: float) -> void:
	_enemy_seq += 1
	var nm: String = "E%d" % _enemy_seq
	if multiplayer.has_multiplayer_peer():
		_spawn_enemy_rpc.rpc(k, nm, pos, hp, dmg)
	else:
		_spawn_enemy_rpc(k, nm, pos, hp, dmg)

@rpc("authority", "call_local", "reliable")
func _spawn_enemy_rpc(k: int, nm: String, pos: Vector3, hp: float, dmg: float) -> void:
	var e: FoundryEnemy
	if k >= FoundryEnemy.Kind.SENTRY:
		e = BelfryEnemy.new()
	elif k >= FoundryEnemy.Kind.STAG:
		e = CanopyEnemy.new()
	else:
		e = FoundryEnemy.new()
	e.name = nm
	e.configure(k, hp, dmg)
	e.position = pos - global_position + Vector3(0.0, 0.05, 0.0)
	enemies.add_child(e)

func _set_banner(text: String) -> void:
	if multiplayer.has_multiplayer_peer():
		_banner_rpc.rpc(text)
	else:
		_banner_rpc(text)

@rpc("authority", "call_local", "reliable")
func _banner_rpc(text: String) -> void:
	banner.text = text
