# Outpost Surge (Godot 4.3)

Clean native **Godot 4.3** 3D rewrite of **Outpost Surge**, starting from the **Greybox Movement Gym** (`Deadlock`-style movement weight, dash, slide, wall-jump, mantle, cooldown melee, and class defense).

> Note: The original Source 2 (`s&box`) prototype repo (`DylanPisto/outpost-surge`) is preserved untouched as a reference.

## Current Milestone: Greybox Movement Gym + Universal Combat Foundation

### Controls
| Input | Action |
| :--- | :--- |
| `W A S D` | Move (hero-specific ground/air friction weight) |
| `Shift` | Ground Dash / Air Dash (consumes 1 Stamina) |
| `Space` | Jump / Double Jump / Dash-Jump (sweet-spot window) / Wall-Bounce (`0` Stam) / Ledge Mantle (`0` Stam) |
| `Ctrl` | Momentum Slide & Slope Acceleration (smooth wedge ramps, infinite ammo while sliding) |
| `LMB` | Fire Hero Weapon (Heavy Shotgun / Dual Crossbows / Heavy LMG) |
| `R` | Reload (`X`/`MMB` melee cancels reload) |
| `X` or `MMB` | Cooldown Melee (`1.8s` CD, `150u` lunge, `120u` range, `60°` arc; Tank uses velocity-scaled Shield Bash) |
| `RMB` | **Phantom / Aegis:** Perfect Parry (`0.28s` window, `3.5s` whiff CD, deflects orbs & refunds 1 Dash + Melee) <br> **Vanguard:** Heavy Block (`120°` frontal block, `500` Shield Pool, `60/s` regen after `2.0s`, `4.0s` break lockout) |
| `F1` / `F2` / `F3` | Switch Hero live (**Vanguard** Tank / **Phantom** DPS / **Aegis** Healer) |
| `T` | Open/close **Live Gym Tuning Drawer** |
| `B` | Reset Gym position, HP, Stamina, and cooldowns |
| `Esc` | Toggle mouse capture |

## Windows Quick Start & Sync
1. **Play the Native Windows Build:** Download the latest ZIP from **GitHub Releases** (automatically built by `.github/workflows/build-windows.yml`) and run `OutpostSurge.exe`.
2. **Develop Locally in Godot 4.3:**
   - Install **Godot Engine 4.3** (Standard GDScript version — no .NET SDK required).
   - Open `project.godot` and press `F5`.
   - Use `Windows\PULL_UPDATES.bat` and `Windows\PUSH_UPDATES.bat` to sync changes cleanly with GitHub.

## Meshy 3D Asset Workflow
- Drop new Meshy `.glb` exports into `Meshy/1_UPLOAD_MESHY_MODELS_HERE/{Heroes,Enemies,Bosses,Weapons_And_Props}/`.
- Run `Meshy\2_DOWNLOAD_READY_MODELS\COLLECT_ALL_MODELS.bat` on Windows to gather existing `.glb` assets into one folder for Meshy/Blender re-texturing or re-rigging.
- See `Meshy/MESHY_WORKFLOW.md` for orientation and scale guidelines (`40 Source-2 units = 1.0 Godot meter`).
