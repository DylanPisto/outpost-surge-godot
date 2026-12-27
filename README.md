# Outpost Surge (Godot 4.3 Co-Op Greybox)

Godot 4.3 3D listen-server co-op greybox built strictly to [AGENTS.md](AGENTS.md) standards (`ENetMultiplayerPeer`, `MultiplayerSpawner`, `MultiplayerSynchronizer`, strict GDScript static typing, `CSGCombiner3D` / `CSGBox3D` collision geometry), featuring the stylized cyber-medieval hero models (`vanguard.glb`, `phantom.glb`, `aegis.glb`), Deadlock-style movement + 3 stamina bars, Bounce Pads, Cooldown Melee, and Perfect Parry / Heavy Block.

## Controls
| Action | Input |
| :--- | :--- |
| `move_forward` / `move_back` | `W` / `S` |
| `move_left` / `move_right` | `A` / `D` |
| `jump` | `Space` (Jump · Double Jump · Dash-Jump · Held in-air at ledge = Smooth Curved Mantle · Wall = Controlled Wall-Jump) |
| `crouch` | `Ctrl` or `C` (Hold while moving fast = Fluid Slide; `Space` while sliding = `1.15x` Slide-Jump; Infinite Ammo while sliding) |
| Dash / Aegis flight | `Shift` (dash once per press, costs `1.0` stamina bar; Aegis in airborne Forest stance: hold to fly using the Smoke Meter, or hold `Space` to hover) |
| `fire` / `reload` | `LMB` / `R` (Heavy Shotgun / Dual Crossbows / Heavy LMG; orange heads = `1.5x` crit) |
| `melee` | `X` or `MMB` (`1.8s` CD forward lunge, cancels reload; Tank uses velocity-scaled Shield Bash) |
| `defense` | `RMB` (**Phantom / Aegis:** `0.45s` Perfect Parry deflects orbs & refunds `+1` Stamina + Melee reset, short `0.10s` CD on hit vs `3.5s` whiff CD <br> **Vanguard:** Hold Heavy Block absorbing frontal hits from `500` Shield Pool) |
| Hero Switch / Reset | `F1` Vanguard (Tank) · `F2` Phantom (DPS) · `F3` Aegis (Healer) · `B` Reset |

## Multiplayer Testing (`127.0.0.1:7777`, up to 4 Players)
- **Godot Multiple Run Instances:** `--host` (instance 1) and `--join` (instance 2+).
- **Standalone (`F5` or Windows `OutpostSurge.exe`):** Auto-hosts on `7777` or auto-joins `127.0.0.1:7777` if already hosted locally.
