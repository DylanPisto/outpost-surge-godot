# AGENTS.md — Godot 4 Co-op Movement Greybox

## Tech Stack & Standards
- **Engine:** Godot 4.x (GDScript only, strict static typing everywhere).
- **Networking:** Listen-server co-op (up to 4 players) using `ENetMultiplayerPeer`, `MultiplayerSpawner`, and `MultiplayerSynchronizer`.
- **Authority Rule:** Always call `set_multiplayer_authority(name.to_int())` inside `_enter_tree()`, never `_ready()`. Guard all camera, input, and `_physics_process` logic with `if not is_multiplayer_authority(): return`.
- **Greyboxing:** Use `CSGBox3D` / `CSGCombiner3D` with `use_collision = true` for all test geometry.

## Folder Structure
- `res://scenes/world/` — Greybox levels (`world.tscn`)
- `res://scenes/player/` — Player scene (`player.tscn`)
- `res://scripts/player/` — Movement and networking scripts
- `res://scripts/network/` — Lobby / host-join managers

## Verification Protocol
Before marking any task complete:
1. Ensure all node paths, `@onready` references, and `project.godot` Input Map actions exist and match.
2. Run a headless Godot check to verify zero parse errors or broken scene dependencies.
