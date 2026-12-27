# Hero Animation Manifest

Deadlock-style directional locomotion, locked combat stances, and signature combat clips authored in Blender 4.0.2 (24 fps, world-space pose-from-rest with clamped/periodic Bézier easing, exact floor grounding `minZ >= 0.000` across all frames, 0 Meshy credits) and verified in Godot 4.3 headless import.

All existing locomotion/movement clips (`idle`, `walk`, `run`, `slide`, `dash`, `jump`, `crouch`, `crouch_walk`, `heavy_block`, `fly`) are preserved intact via NLA tracks. Looping clips use the `-loop` NLA track suffix so Godot imports them with `Animation.LOOP_LINEAR`.

---

## Shared Directional & Combat Clips (All 3 Heroes)

| Godot Clip Name | NLA Track Name | Duration | Frames (24 fps) | Loop Mode | Description |
|---|---|---:|---:|---|---|
| `strafe_L` | `strafe_L-loop` | 0.708s | 17 | `LOOP_LINEAR` | Planted left-strafe combat run (hips angled left, crossover/side-step feet, upper torso & weapons counter-yawed forward) |
| `strafe_R` | `strafe_R-loop` | 0.708s | 17 | `LOOP_LINEAR` | Planted right-strafe combat run (mirrored legs/hips/cloth, asymmetric combat arms locked forward) |
| `run_back` | `run_back-loop` | 0.750s | 18 | `LOOP_LINEAR` | Planted combat backpedal (weight forward over bent knees, feet reaching back, torso/weapons steady forward) |
| `aim_ready` | `aim_ready-loop` | 0.500s | 12 | `LOOP_LINEAR` | Locked Deadlock combat upper-body stance with subtle alive breathing |
| `melee` | `melee` | 0.458s | 11 | `LOOP_NONE` | Archetype melee strike: anticipation (`0.00–0.125s`) → strike & hold (`0.167–0.250s`) → fast settle (`0.458s`) |
| `parry` | `parry` | 0.417s | 10 | `LOOP_NONE` | Fast snap-in (`0.083s`) crossed-forearm X-guard held cleanly in front of chin/upper chest (`0.083–0.292s`) → settle |

---

## Per-Hero Clip Inventory & Archetype Notes

### 1. `vanguard.glb` — Heavy Brawler Tank (*Abrams* Archetype)
- **Rig:** 26 bones (`pelvis`, `spine_01/02`, `back_mount`, `neck`, `head`, `clavicle/upperarm/lowerarm/hand/weapon_L/R`, `pauldron_L/R`, `tabard_front/back`, `thigh/calf/foot_L/R`)
- **Total Clips:** 17 (9 preserved + 8 new)
- **Preserved:** `idle` (2.625s), `walk` (1.292s), `run` (0.875s), `slide` (0.833s), `dash` (0.250s), `jump` (1.417s), `crouch` (2.750s), `crouch_walk` (1.292s), `heavy_block` (1.042s)
- **Archetype Combat Stance:** Broad hunched brawler torso, wide grounded stance, right arm locked forward at hip/low-chest height, left arm raised in brawler guard.
- **`melee`:** Deep right-shoulder crouch windup → explosive straight right hook/punch lunge → weighted recovery.
- **Hero-Specific Signature Clips:**
  | Godot Clip Name | NLA Track Name | Duration | Frames | Loop Mode | Description |
  |---|---|---:|---:|---|---|
  | `charge` | `charge-loop` | 0.500s | 12 | `LOOP_LINEAR` | Shoulder Charge (Bulldozer): left shoulder/pauldron dropped low & forward, head tucked behind pauldron, heavy piston stride |
  | `slam` | `slam` | 0.667s | 16 | `LOOP_NONE` | Seismic Impact (Shield Slam): arms raised high overhead (`0.125–0.208s`) → explosive downward slam & heavy crater crouch compression (`0.292–0.417s`) → rise |

### 2. `phantom.glb` — Sleek Dual-Wield Assassin (*Haze* Archetype)
- **Rig:** 25 bones (unified core + `cloak_01`, `cloak_02`, `cloak_03`; dual crossbows skinned to `weapon_L` / `weapon_R`)
- **Total Clips:** 15 (8 preserved + 7 new)
- **Preserved:** `idle` (2.042s), `walk` (1.000s), `run` (0.542s), `slide` (0.708s), `dash` (0.250s), `jump` (0.958s), `crouch` (2.292s), `crouch_walk` (0.875s)
- **Archetype Combat Stance:** Low coiled predatory lean, both forearms/hands/crossbows aligned straight forward along `-Y`, cloak trailing dynamically opposite travel velocity.
- **`melee`:** Wide coiled dual-arm windup → sharp twin-crossbow X-slash across chest → crisp return.
- **Hero-Specific Signature Clips:**
  | Godot Clip Name | NLA Track Name | Duration | Frames | Loop Mode | Description |
  |---|---|---:|---:|---|---|
  | `tempest` | `tempest-loop` | 0.500s | 12 | `LOOP_LINEAR` | Bullet Dance: both arms & crossbows flared wide outward (75–85°) with alternating fire recoil, slight back-lean, cloak flaring wide |

### 3. `aegis.glb` — Weightless Aerial Caster (*Ivy / Vindicta* Archetype)
- **Rig:** 34 bones (unified core + `coat_front/back/L/R`, `hose_upper/lower_L/R`, `hose_upper/lower_tip_L/R`)
- **Total Clips:** 16 (9 preserved + 7 new)
- **Preserved:** `idle` (2.833s), `walk` (1.167s), `run` (0.708s), `slide` (0.833s), `dash` (0.250s), `jump` (1.208s), `crouch` (2.542s), `crouch_walk` (1.083s), `fly` (1.208s)
- **Archetype Combat Stance:** Upright poised caster posture, right weapon arm aimed straight forward, left arm poised open for channeling, coat panels & back hoses following movement.
- **`melee`:** Wide right-back windup → crisp forward-left diagonal arc sweep → buoyant upright settle.
- **Hero-Specific Signature Clips:**
  | Godot Clip Name | NLA Track Name | Duration | Frames | Loop Mode | Description |
  |---|---|---:|---:|---|---|
  | `cast` | `cast` | 0.417s | 10 | `LOOP_NONE` | Two-hand gather to chest (`0.083s`) → level forward two-hand channeling burst pulse (`0.167–0.250s`) with hose/coat flare → settle |

---

## QA Verification
- **Floor Clearance:** Verified every integer frame across all 22 newly authored clips (`minZ` between `+0.0004` and `+0.0020`, zero ground clipping).
- **Visual Contact Sheets:** Rendered 5-frame 3/4 sequences + front & side apex views for every clip in `/tmp/hero_anim/sheet_{vanguard,phantom,aegis}.png`.
- **Godot 4.3 Import:** `godot --headless --import` succeeded cleanly; automated clip verification confirmed all 48 total hero clips (26 preserved + 22 new) with exact durations and loop modes.
