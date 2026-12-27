# Hero Animation Manifest

Deadlock-style locomotion, slides, directional dashes, mantle, locked combat stances, and signature combat clips authored in Blender 4.0.2 (24 fps, world-space pose-from-rest with clamped/periodic Bézier easing, verified floor clearance `minZ >= 0.002` across all grounded clips / `>= 0.014` on Vanguard & Phantom `slide` / `>= 0.090` on Aegis `slide` / `>= 0.164` on Aegis `fly`, 0 Meshy credits) and verified in Godot 4.3 headless import.

All preserved locomotion/movement clips (`walk`, `crouch`, `crouch_walk`, `jump`, and Vanguard `heavy_block`) remain intact via NLA tracks. Looping clips use the `-loop` NLA track suffix so Godot imports them with `Animation.LOOP_LINEAR`.

---

## Shared Core Locomotion, Movement & Combat Clips (All 3 Heroes)

| Godot Clip Name | NLA Track Name | Duration | Frames (24 fps) | Loop Mode | Description |
|---|---|---:|---:|---|---|
| `idle` | `idle-loop` | 2.000s | 48 | `LOOP_LINEAR` | Archetype combat idle with breathing, subtle weight shift, micro-head scan, and tucked combat-ready arms |
| `run` | `run-loop` | 0.625s–0.750s | 15–18 | `LOOP_LINEAR` | Archetype forward combat sprint (18f Vanguard heavy powerhouse stride, 15f Phantom low predatory crouch-lean, 17f Aegis buoyant caster stride) |
| `slide` | `slide-loop` | 0.708s | 17 | `LOOP_LINEAR` | Archetype power-slide / hover-skid with live momentum sway and wind-rippled cloth (`minZ >= 0.014` Vanguard/Phantom, `>= 0.090` Aegis) |
| `dash` | `dash` | 0.250s | 6 | `LOOP_NONE` | Explosive forward lean burst with high driving front knee, tucked trailing leg, streamlined combat arms, and whipping cloth |
| `dash_back` | `dash_back` | 0.250s | 6 | `LOOP_NONE` | Snappy backward evade spring: hips launch back, legs kick forward, torso leans forward keeping weapons trained ahead |
| `dash_L` | `dash_L` | 0.250s | 6 | `LOOP_NONE` | Snappy left skater/evade burst leaning hard left with extended right push-off leg and forward-locked weapons |
| `dash_R` | `dash_R` | 0.250s | 6 | `LOOP_NONE` | Mirrored right skater/evade burst leaning hard right with extended left push-off leg and forward-locked weapons |
| `mantle` | `mantle` | 0.375s | 9 | `LOOP_NONE` | Crisp athletic ledge vault-up: reach & plant hands → push down & tuck knees cleanly over ledge → step up into ready stance |
| `strafe_L` | `strafe_L-loop` | 0.708s | 17 | `LOOP_LINEAR` | Planted left-strafe combat run (hips angled left, crossover/side-step feet, tightened combat arms locked straight forward) |
| `strafe_R` | `strafe_R-loop` | 0.708s | 17 | `LOOP_LINEAR` | Planted right-strafe combat run (mirrored legs/hips/cloth, tightened combat arms locked straight forward) |
| `run_back` | `run_back-loop` | 0.750s | 18 | `LOOP_LINEAR` | Planted combat backpedal (weight forward over bent knees, feet reaching back, tightened combat arms steady forward) |
| `aim_ready` | `aim_ready-loop` | 0.500s | 12 | `LOOP_LINEAR` | Locked Deadlock combat upper-body stance (elbows tucked cleanly to torso, zero splay) with subtle alive breathing |
| `melee` | `melee` | 0.458s | 11 | `LOOP_NONE` | Archetype melee strike: anticipation (`0.00–0.125s`) → strike & hold (`0.167–0.250s`) → fast settle (`0.458s`) |
| `parry` | `parry` | 0.417s | 10 | `LOOP_NONE` | Fast snap-in (`0.083s`) crossed-forearm X-guard held cleanly in front of chin/upper chest (`0.083–0.292s`) → settle |

---

## Per-Hero Clip Inventory & Archetype Notes

### 1. `vanguard.glb` — Heavy Brawler Tank (*Abrams* Archetype)
- **Rig:** 26 bones (`pelvis`, `spine_01/02`, `back_mount`, `neck`, `head`, `clavicle/upperarm/lowerarm/hand/weapon_L/R`, `pauldron_L/R`, `tabard_front/back`, `thigh/calf/foot_L/R`)
- **Total Clips:** 21 (5 preserved Meshy base + 16 Blender-authored Deadlock clips)
- **Preserved:** `walk` (1.292s), `crouch` (2.750s), `crouch_walk` (1.292s), `jump` (1.417s), `heavy_block` (1.042s)
- **Archetype Combat Stance:** Broad wide-footed planted brawler stance, hunched heavy shoulders, elbows pulled tight to ribs (zero action-figure splay), right arm braced forward holding heavy shotgun at low-chest, left arm tight in brawler guard.
- **`run` (0.750s / 18f):** Heavy powerhouse stride with low CoG, deliberate downward hip compression on each footstrike, and compact controlled arm pump.
- **`slide` (0.708s / 17f, `minZ=+0.0149`):** Heavy grounded brawler power-slide — right boot extended low skimming floor, left knee tucked low, broad shoulders hunched forward, shotgun arm braced forward, live momentum sway.
- **`melee`:** Deep right-shoulder crouch windup → explosive straight right hook/punch lunge → weighted recovery.
- **Hero-Specific Signature Clips:**
  | Godot Clip Name | NLA Track Name | Duration | Frames | Loop Mode | Description |
  |---|---|---:|---:|---|---|
  | `charge` | `charge-loop` | 0.500s | 12 | `LOOP_LINEAR` | Shoulder Charge (Bulldozer): left shoulder/pauldron dropped low & forward, head tucked behind pauldron, heavy piston stride |
  | `slam` | `slam` | 0.667s | 16 | `LOOP_NONE` | Seismic Impact (Shield Slam): arms raised high overhead (`0.125–0.208s`) → explosive downward slam & heavy crater crouch compression (`0.292–0.417s`) → rise |

### 2. `phantom.glb` — Sleek Dual-Wield Assassin (*Haze* Archetype)
- **Rig:** 25 bones (unified core + `cloak_01`, `cloak_02`, `cloak_03`; dual crossbows skinned to `weapon_L` / `weapon_R`)
- **Total Clips:** 19 (4 preserved Meshy base + 15 Blender-authored Deadlock clips)
- **Preserved:** `walk` (1.000s), `crouch` (2.292s), `crouch_walk` (0.875s), `jump` (0.958s)
- **Archetype Combat Stance:** Low coiled predatory forward crouch-lean (`spine_01` +11.5°), loaded knees, elbows tucked tight to ribs so BOTH dual crossbows converge/aim cleanly parallel straight forward along `-Y` (zero outward V-splay).
- **`run` (0.625s / 15f):** Low predatory sprint-lean, agile compact footwork, BOTH crossbows held forward-ready (never swinging behind hip), cloak streaming horizontally behind.
- **`slide` (0.708s / 17f, `minZ=+0.0142`):** Authentic Haze low knee-skid slide — right knee/shin low near ground, left leg kicked forward heel-first, low coiled forward torso counter-rotated to shoot, BOTH dual crossbows parallel forward, cloak streaming horizontally back with wind ripple.
- **`melee`:** Wide coiled dual-arm windup → sharp twin-crossbow X-slash across chest → crisp return.
- **Hero-Specific Signature Clips:**
  | Godot Clip Name | NLA Track Name | Duration | Frames | Loop Mode | Description |
  |---|---|---:|---:|---|---|
  | `tempest` | `tempest-loop` | 0.500s | 12 | `LOOP_LINEAR` | Bullet Dance: both arms & crossbows flared wide outward (75–85°) with alternating fire recoil, slight back-lean, cloak flaring wide |

### 3. `aegis.glb` — Weightless Aerial Caster (*Ivy / Vindicta* Archetype)
- **Rig:** 34 bones (unified core + `coat_front/back/L/R`, `hose_upper/lower_L/R`, `hose_upper/lower_tip_L/R`)
- **Total Clips:** 20 (4 preserved Meshy base + 16 Blender-authored Deadlock clips)
- **Preserved:** `walk` (1.167s), `crouch` (2.542s), `crouch_walk` (1.083s), `jump` (1.208s)
- **Archetype Combat Stance:** Upright buoyant caster posture, elbows pulled naturally close to torso (zero semi-T-pose), right needle arm poised cleanly forward, left arm graceful/relaxed near side-chest, coat panels & back hoses following motion.
- **`run` (0.708s / 17f):** Buoyant agile caster stride with tucked elbows, forward-poised right arm, and flowing coat/hoses.
- **`slide` (0.708s / 17f, `minZ=+0.0900`):** Sleek low crouched hover-skid glide skimming ~10 cm above the floor (zero floor clipping), front leg extended, back leg gracefully tucked, right arm aimed forward, left arm balanced back, coat/hoses flowing back.
- **`melee`:** Wide right-back windup → crisp forward-left diagonal arc sweep → buoyant upright settle.
- **Hero-Specific Signature Clips:**
  | Godot Clip Name | NLA Track Name | Duration | Frames | Loop Mode | Description |
  |---|---|---:|---:|---|---|
  | `fly` | `fly-loop` | 1.208s | 29 | `LOOP_LINEAR` | Fluid weightless levitation glide (`minZ=+0.1642..0.2553`): graceful staggered tucked legs, gentle hover wave, flowing coat/hoses, arms poised forward |
  | `cast` | `cast` | 0.417s | 10 | `LOOP_NONE` | Two-hand gather to chest (`0.083s`) → level forward two-hand channeling burst pulse (`0.167–0.250s`) with hose/coat flare → settle |

---

## QA Verification
- **Floor Clearance:** Verified every integer frame across all 47 authored/upgraded clips (`minZ >= +0.0020` on all grounded clips; `+0.0149` Vanguard `slide`, `+0.0142` Phantom `slide`, `+0.0900` Aegis `slide`, `+0.1642` Aegis `fly` — zero ground clipping).
- **Visual Contact Sheets (3/4 + FRONT + SIDE with Z=0 floor plane):** Rendered and visually inspected in `/tmp/hero_audit_v2/sheet_v2_{vanguard,phantom,aegis}.png` (plus `/tmp/hero_audit_v2/sheet_v2_strafe_{vanguard,phantom,aegis}.png`).
- **Godot 4.3 Import:** `godot --headless --import` succeeded cleanly; automated clip verification confirmed all 60 total hero clips (21 Vanguard + 19 Phantom + 20 Aegis) with exact durations and loop modes.
