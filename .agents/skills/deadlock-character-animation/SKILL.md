---
name: deadlock-character-animation
description: Deadlock-style (Abrams, Haze, Ivy/Vindicta) 3D character animation polish and AnimGraph2-inspired runtime locomotion/combat feel for Blender 4.0.2 + Godot 4.3. Use whenever polishing hero locomotion, authoring combat/movement clips (melee, parry, charge, slam, directional strafe, slide, dash), or upgrading Godot upper/lower-body blending, recoil, turn-in-place, and cloth follow-through so characters feel locked-in and fluid.
---

# Deadlock-Style Character Animation & Feel (`Blender 4.0.2` + `Godot 4.3`)

This skill encodes the exact silhouette, timing, layering, and procedural feel principles that make Valve's *Deadlock* characters—specifically **Abrams** (heavy brawler tank), **Haze** (predatory dual-wield assassin), and **Ivy/Vindicta** (weightless aerial support)—feel grounded, responsive, and "locked in" across every transition.

---

## 1. Archetype Silhouette & Weight Profiles

Every hero must read immediately from silhouette and weight before a single ability fires:

### A. Heavy Brawler Tank — *Abrams* (`Vanguard`)
- **Center of gravity:** Low, wide stance (`feet ~0.55 m` apart), slight forward hunch (`spine_01` +8°, `spine_02` +6°), shoulders squared and broad.
- **Combat Arm Lock:** Right arm holds the heavy shotgun/cannon planted at low-chest/hip ready height aimed straight down the crosshair; left shoulder leads slightly in a guard/brawler posture (`upperarm_L` tight to ribs, forearm forward). Arms **never** swing freely like a jogger.
- **Locomotion weight:** Heavy, deliberate hip drop on every footstrike (`pelvis` bob weighted toward downward compression), high landing dip (`land_dip_mult >= 1.4`), slower torso yaw snap (`turn_yaw_speed ~11–12`) so he feels like 400 lbs of momentum.
- **Signature combat poses:**
  - `melee` (Heavy Punch): deep crouch-coil windup pulling right fist behind hip → explosive forward shoulder lunge + locked straight right hook → brief hit-hold → weighted settle.
  - `charge` (Shoulder Charge / Bulldozer): drop left shoulder low and forward (`pitch +24°`, `yaw -28°`), tuck head behind pauldron, pump legs in heavy piston strides.
  - `slam` (Seismic Impact / Shield Slam): leap-tuck with fists/shield raised high overhead → downward crater compression on impact.
  - `heavy_block`: planted forward brace, both forearms locked tight across chest, upper body stays locked on block while lower body still runs/strafes cleanly.

### B. Sleek Dual-Wield Assassin — *Haze* (`Phantom`)
- **Center of gravity:** Low, coiled, predatory lean (`spine_01` +12°, `pelvis` dropped slightly during sprint/strafe), narrow agile footing, zero wasted bounce.
- **Combat Arm Lock:** **Both** forearms stay locked forward in a sleek dual-wield aim stance aimed straight down the crosshair (`upperarm_L/R` angled forward-down, `lowerarm_L/R` bent ~55° pointing weapons forward) across idle, run, strafe, slide, jump, and dash.
- **Locomotion flow:** Snappy direction changes (`turn_yaw_speed ~18–20`), low knife-edge bank into strafes/slides, fast slide entry (`blend_time 0.05–0.07s`).
- **Signature combat poses:**
  - **Alternating Dual-Wield Recoil:** Every shot fires a crisp, fast-damped recoil kick (`~0.09s`) alternating `hand_L/lowerarm_L` and `hand_R/lowerarm_R` with tiny counter-shoulder twist—never breaking forward silhouette.
  - **Slide Counter-Rotation:** Legs kick forward low along the slide velocity vector while the **upper torso (`spine_01/02`) + both weapon arms counter-rotate up to `±75°` to stay locked dead-on the crosshair** so shooting mid-slide feels effortless.
  - `melee`: crisp stepping twin-crossbow X-slash across chest with immediate recovery.
  - `parry`: sharp crossed-forearm weapon guard raised in front of chin (`0.04s` snap-in).
  - **Bullet Dance (`Bullet Tempest`):** Arms flare outward to 75°–90° twin-firing posture while torso spins smoothly and cloak trails horizontally.

### C. Weightless Aerial Caster — *Ivy / Vindicta* (`Aegis`)
- **Center of gravity:** Upright, buoyant, near-zero landing dip (`land_dip_mult <= 0.15`), subtle vertical hover bob when airborne or hovering.
- **Combat Arm Lock:** Right weapon arm extended cleanly along aim vector; left arm poised open for casting/stabilizing; aggressive graceful banking (`roll`) into aerial turns and glides.

---

## 2. Deadlock AnimGraph2 Runtime Architecture (Godot 4.3)

Never rely on a single flat `AnimationPlayer` playing one clip at a time. Always layer **5 deterministic passes** each frame in `_update_hero_animation(delta)`:

1. **Pass 1 — Base Lower/Full-Body Clip (`AnimationPlayer` in `MANUAL` mode):**
   - Select clip strictly by gameplay state priority:
     `charge` / `slam` → `dash` (with directional lean) → `fly` → `jump_air` (vertical-velocity scrubbed) → `slide` → directional grounded locomotion (`run`, `run_back`, `strafe_L`, `strafe_R`) → `heavy_block` / `crouch` → `idle`.
   - **Never rewind forward `run` backwards** when `run_back` exists. Use true directional clips (`strafe_L`, `strafe_R`, `run_back`) when moving > 45° off camera forward.
   - **Stride-Rate Lock:** Scale clip `speed_scale = clampf(base_rate * horiz_speed / ref_run_speed, 0.72, 1.48)` so feet match ground travel without skating.
   - **Deadlock Blend Timing Table:**
     | Transition | Blend Time | Rationale |
     |---|---|---|
     | Any → `dash` / `parry` / `melee` | `0.035–0.05s` | Instant tactile snap on combat input |
     | `dash` → `slide` / `jump` | `0.05s` | Seamless dash-slide & dash-jump momentum chain |
     | `run` ↔ `strafe` ↔ `run_back` | `0.08–0.10s` | Crisp foot-plant pivot without mushy blending |
     | `slide` → `run` | `0.09s` | Clean stand-up burst out of slide |
     | `run` → `idle` | `0.15–0.18s` | Weighted settle into combat stance |

2. **Pass 2 — Turn-in-Place Hip Lag (Kills "Turntable Statue" Feel):**
   - When standing idle (`horiz_speed < 0.35`), do NOT instantly lock `visual_root` yaw to camera yaw.
   - Let `visual_root` lag behind camera yaw up to `±48°` while `head → neck → spine_02 → spine_01` track the crosshair immediately; once yaw error exceeds `48°` (or the player moves/fires), hips smoothly catch up with a slight step weight shift.

3. **Pass 3 — Upper-Body Combat Overlay (Arms & Shoulders):**
   - Always restore pre-overlay bone rotations before stepping `AnimationPlayer`, capture base clip rotations, then apply upper-body overlays so they **never** accumulate frame-to-frame drift:
     - **Combat Ready Arm Stance Lock:** Blend hero-specific combat arm pose onto `clavicle_L/R`, `upperarm_L/R`, `lowerarm_L/R`, `hand_L/R` (weighted down during `dash`/`mantle`, locked 100% when firing or aiming, full lock for Haze dual-wield & Abrams shotgun).
     - **Action Overlays (`melee`, `parry`, `charge`, `slam`, `heavy_block`):** Sample the action clip's upper-body bone tracks (or full-body when appropriate) and slerp over the base locomotion clip so **you can melee, parry, block, and fire while running, sliding, or mid-air without freezing your legs!**
     - **Per-Shot Recoil Impulse:** Damped spring kick (`exp(-22 * dt)` for Phantom, `exp(-13 * dt)` for Vanguard) applied to active `upperarm`/`lowerarm`/`hand`/`weapon` + subtle `spine_02` kickback.

4. **Pass 4 — Crosshair Spine/Head Aim & Slide Counter-Rotation:**
   - Counter-rotate `spine_01` (25%), `spine_02` (38%), `neck` (17%), `head` (20%) against `visual_root.rotation.y` so the chest and weapon muzzle stay locked dead-on the crosshair even during a `±75°` slide or directional dash.
   - Distribute camera pitch across `spine_01` (20%), `spine_02` (35%), `neck` (18%), `head` (27%), plus shoulder pitch follow on the weapon arms so aiming up at a Forest Hawk or down off a ledge actually points the gun barrels there!

5. **Pass 5 — Secondary Cloth / Cloak / Tabard Spring Follow-Through:**
   - Drive secondary chain bones (`cloak_01`, `cloak_02`, `cloak_03`, `tabard_back`, `tabard_front`, `coat_back/front/L/R`, `hose_*`) with a critically damped spring fed by local horizontal velocity, vertical velocity (flutter up when falling!), and turn angular velocity (whip sideways on flicks/dashes).

---

## 3. Blender 4.0.2 Clip Authoring Contract (0 Meshy Credits)

When adding or polishing hero clips in `assets/models/heroes/*.glb`:
- **Unified Hero Rig Bones:** `pelvis`, `spine_01`, `spine_02`, `clavicle_L/R`, `upperarm_L/R`, `lowerarm_L/R`, `hand_L/R`, `weapon_L/R`, `neck`, `head`, `thigh_L/R`, `calf_L/R`, `foot_L/R`, plus hero cloth bones.
- **Authoring Method:** World-space pose-from-rest at 24–30 fps with Bézier ease-in/ease-out handles (never raw linear robot motion).
- **Required Hero Combat & Directional Clips:**
  - All 3 heroes: `strafe_L` (loop), `strafe_R` (loop), `run_back` (loop), `melee` (one-shot, 0.45–0.55s, clear anticipation → strike hold → recover), `parry` (one-shot/hold, 0.40s crisp guard snap).
  - `vanguard.glb` (Abrams): `charge` (loop, low shoulder ram), `slam` (one-shot, 0.65s overhead raise → crater slam), tightened heavy `slide` & `run`.
  - `phantom.glb` (Haze): `aim_ready` (locked dual-wield stance pose), tightened low predatory `slide` & `run`.
  - `aegis.glb` (Healer): `cast` (one-shot 0.40s casting pulse), tightened weightless `slide` & `fly`.
- **Mandatory Visual QA:** Render a multi-frame contact sheet per clip in Blender (`front` + `side` + `3/4`) and inspect it, plus verify skinned mesh minimum Y stays at `0.0` (feet planted, zero floor clipping) before exporting `.glb` and running `godot --headless --import`.

---

## 4. Anti-Patterns (Never Do These)
- Never leave weapon arms un-posed during `run` or `slide` (kills the shooter silhouette immediately).
- Never use raw negative playback (`pace < 0`) of forward `run` when `run_back` is available.
- Never apply procedural bone rotations without saving/restoring pre-overlay poses each frame (causes infinite spin/twist drift).
- Never block movement input or freeze legs during upper-body combat actions (`melee`, `parry`, `shoot`, `heavy_block`).
- Never skip `godot --headless --import` and automated test verification after re-exporting a hero `.glb`.
