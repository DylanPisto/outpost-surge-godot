# Outpost Surge (Godot 4.3 Co-Op Movement Greybox)

Godot 4.3 3D listen-server co-op movement greybox built strictly to [AGENTS.md](AGENTS.md) standards (`ENetMultiplayerPeer`, `MultiplayerSpawner`, `MultiplayerSynchronizer`, strict GDScript static typing, `CSGCombiner3D` / `CSGBox3D` collision geometry).

## Controls
| Action | Input |
| :--- | :--- |
| `move_forward` / `move_back` | `W` / `S` |
| `move_left` / `move_right` | `A` / `D` |
| `jump` | `Space` (Jump · Held in-air near ledge = Smooth Two-Phase Mantle · On wall = Infinite Wall-Jump) |
| `crouch` | `Ctrl` or `C` (Hold while moving fast = Fluid Slide; `Space` while sliding = `1.15x` Slide-Jump) |
| `sprint` | `Shift` (Tap = Stamina Dash `1.0` bar · Hold = Sprint) |
| Mouse / `Esc` | Look / Toggle Mouse Capture |

## Multiplayer Testing (`127.0.0.1:7777`, up to 4 Players)
- **Godot Multiple Run Instances:**
  - Instance 1 arguments: `--host`
  - Instance 2+ arguments: `--join`
- **Standalone (`F5` or Windows `OutpostSurge.exe`):** Automatically hosts a listen-server on port `7777` (or joins `127.0.0.1:7777` automatically if another instance is already hosting locally).

## Windows Sync & Meshy Asset Folders
- Download ready-to-play `OutpostSurge.exe` builds from **GitHub Releases** (`.github/workflows/build-windows.yml`).
- Use `Windows\PULL_UPDATES.bat` / `Windows\PUSH_UPDATES.bat` to sync with GitHub, and `Meshy\` for 3D `.glb` model uploads/exports.
