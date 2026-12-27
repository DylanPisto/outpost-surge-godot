# Mountain 1 "Tallow Foundry" enemy animation manifest

Authored locally in Blender 4.0.2 (0 Meshy credits), packed into the existing
`assets/models/enemies/lineup/<slug>.glb` files. All clips are authored at 24 fps, so
durations snap to 1/24 s (design 0.40 s -> 0.417 s, 0.45 s -> 0.458 s).

## Godot usage notes
- Godot's glTF importer strips a `-loop` suffix and sets loop mode, so the in-engine
  names are `idle`, `walk`, `run`, `attack_tether` (looping). Everything else is one-shot.
- Naming contract: `telegraph_X` = wind-up only, starts at rest and ENDS held on the peak
  pose (play it for the telegraph window, then flash/VFX). `attack_X` STARTS on that same
  peak pose, then strikes, holds and recovers to rest. Play `telegraph_X` then `attack_X`
  back-to-back (no blend gap needed). Hit/impact marker times are listed below (seconds
  into the `attack_*` clip) for spawning shockwaves, bolts, etc.
- `stagger` and `death` start at rest. `death` ends on a held, fallen pose (the last
  ~0.3 s is a hold) - stop at the end, do not loop.
- Root motion: clips are in place except where noted (`attack_dive`: Hips travel ~1.05 m
  forward, `attack_lunge`: root travels ~0.35 m forward). Move the body in code and
  treat this as visual only, or ignore the travel.
- Skin fix: the held weapons (brute hammer, archer crossbow, medic staff) were
  re-skinned 100% to `mixamorig:RightHand` so they stay rigid; the original Meshy auto
  weights stretched them like cloth. The sapper's barrel keeps its original weights.

## Candle Brute (`candle-brute.glb`)
| Clip | Length | Notes |
|---|---|---|
| `telegraph_slam` | 0.750 s | Boiler-Hammer Quake wind-up: dip (0.12), raise (0.40), hammer overhead held 0.60-0.75 |
| `attack_slam` | 0.708 s | Impact at ~0.08 s (spawn shockwave cone), hold to 0.35, recover 0.71 |
| `telegraph_backhand` | 0.417 s | Arm cocked across body, torso twist; peak held 0.30-0.417 |
| `attack_backhand` | 0.500 s | Strike ~0.07-0.14 s (hit window), follow-through, recover 0.50 |
| `stagger` | 1.208 s | Recoil 0.10, hunched forward 0.30-0.95 (boiler tank on back exposed), recover 1.21 (matches 1.2 s parry stagger) |
| `death` | 2.000 s | Hit react, kneel, topple onto back; fallen hold from ~1.7 s |

## Candle Archer (`candle-archer.glb`)
| Clip | Length | Notes |
|---|---|---|
| `telegraph_bolt` | 0.458 s | Raise crossbow and aim (flash window = last 0.15 s) |
| `attack_bolt` | 0.458 s | Fire/recoil kick at ~0.05 s (spawn bolt), settle, recover |
| `telegraph_lob` | 0.500 s | Wax flask cocked back over shoulder |
| `attack_lob` | 0.542 s | Release at ~0.10 s (spawn flask), follow-through 0.22 |
| `stagger` | 0.583 s | |
| `death` | 1.583 s | Kneel then fall on back, hold from ~1.3 s |

## Candle Sapper (`candle-sapper.glb`)
| Clip | Length | Notes |
|---|---|---|
| `telegraph_fuse` | 0.500 s | Crouch and light the fuse (strobing wick VFX during clip) |
| `attack_dive` | 0.583 s | Leap 0.12, apex 0.30, flat-out dive impact at ~0.50 (detonation). Ends prone, no recovery. Hips travel ~1.05 m forward |
| `stagger` | 0.708 s | Punted-back reaction |
| `death` | 1.417 s | Hold from ~1.1 s |

## Candle Medic (`candle-medic.glb`)
| Clip | Length | Notes |
|---|---|---|
| `telegraph_slam` | 1.000 s | Cauterize Ring: dip 0.20, staff raised upright overhead by 0.85, hold to 1.0 |
| `attack_slam` | 0.583 s | Staff slams down-forward, impact at ~0.09 s (spawn ring), recover 0.58 |
| `telegraph_tether` | 0.500 s | Lantern hand raised toward ally |
| `attack_tether` (`attack_tether-loop`) | 1.000 s loop | Tether channel hold with slight pulse; loops |
| `stagger` | 0.708 s | |
| `death` | 1.708 s | Hold from ~1.4 s |

## Candle-Weaver boss (`candle-weaver.glb`, 20-joint rig)
| Clip | Length | Notes |
|---|---|---|
| `telegraph_web` | 0.583 s | Abdomen (spinneret) raises, peak held ~0.45-0.58 |
| `attack_web` | 0.583 s | Abdomen snap/thrust at ~0.08 s (fire web tether), recover |
| `telegraph_lunge` | 0.500 s | Rears up, forelegs raised high |
| `attack_lunge` | 0.708 s | Foreleg impale strike at ~0.10 s (parryable), hold to 0.32, recover; ~0.35 m body travel |
| `telegraph_flame` | 0.792 s | Abdomen torch up, thorax rears; peak held from ~0.60 |
| `attack_flame_sweep` | 1.583 s | Abdomen sweeps left (+0.25 s) -> right (-1.25 s) at pitch 58; flame active ~0.2-1.3 s, then recover |
| `stagger` | 1.000 s | Rears back, forelegs flail, settle |
| `death` | 2.417 s | Legs curl up and under, body drops ~0.55 m; hold from ~1.9 s |
| `idle` / `walk` (existing) | 2.0 / 1.167 s loops | unchanged |

## Existing clips (unchanged)
`idle-loop` 2.4 s, `walk-loop` ~1.03 s, `run-loop` ~0.63 s on the four bipeds.
Mixamo-skeleton "right" is the weapon hand on all four bipeds.

# Mountain 2 enemy animation manifest

Authored locally in Blender 4.0.2 (0 Meshy credits) with the same pose-from-rest world-space
method as Mountain 1 (24 fps, durations snap to the nearest 1/24 s; requested -> actual noted).
Same naming contract: `telegraph_X` ends held on the peak pose, `attack_X` starts on it.
`stagger`/`death` start at rest; `death` ends on a held fallen pose (last ~0.25 of the clip), do not loop.
Existing clips (`idle`, `walk`, `run`, hawk `fly`/`idle`) are unchanged. Clips are in place except the
vertical/forward hops noted below (visual only). No eye/steam VFX bones exist: trigger those in code.

## Shadow Lynx (`shadow-lynx.glb`)
| Clip | Req | Actual | Notes |
|---|---|---|---|
| `telegraph_pounce` | 0.32 | 0.333 | Low coiled crouch, head down, tail low (eyes-flare VFX on last frames) |
| `attack_pounce` | 0.60 | 0.583 | Launch ~0.10, apex ~0.28 (+0.85 m up, +0.75 m fwd), land ~0.45, recover |
| `stagger` | 1.0 | 1.000 | |
| `death` | 1.2 | 1.208 | Falls on side, hold from ~0.9 |

## Razorback Boar (`razorback-boar.glb`)
| Clip | Req | Actual | Notes |
|---|---|---|---|
| `telegraph_charge` | 0.50 | 0.500 | Head lowered, alternating front-hoof paw/scrape, coiled back (steam VFX) |
| `attack_charge` | 0.80 | 0.792 | Head-down gallop (alternating legs), ~0.2 m fwd lean, recover |
| `stagger` | 1.5 | 1.500 | Concussed head wobble/yaw |
| `death` | 1.2 | 1.208 | |

## Forest Hawk (`forest-hawk.glb`)
| Clip | Req | Actual | Notes |
|---|---|---|---|
| `telegraph_feather` | 0.8 | 0.792 | Chest puffed, wings raised high and quivering |
| `attack_feather` | 0.5 | 0.500 | Wing fan flick forward at ~0.07 (spawn feathers) |
| `telegraph_dive` | 0.4 | 0.417 | Wings tuck back, nose down |
| `attack_dive` | 0.6 | 0.583 | Swoop: impact ~0.37 (+1.45 m fwd, -0.35 m), pull out, returns to rest |
| `stagger` | 1.0 | 1.000 | |
| `death` | 1.0 | 1.000 | Tumbles belly-up, wings limp, hold from ~0.75 |

## Great Horned Stag (`great-horned-stag.glb`)
| Clip | Req | Actual | Notes |
|---|---|---|---|
| `telegraph_call` | 0.9 | 0.917 | Rears up, head thrown back; peak held |
| `attack_call` | 0.5 | 0.500 | Bellow at peak, forelegs slam down ~0.34 (shockwave) |
| `telegraph_gore` | 1.0 | 1.000 | Head lowered, forehoof scraping |
| `attack_gore` | 0.7 | 0.708 | Antlers driven down/forward (~0.55 m) hit ~0.2, recover |
| `stagger` | 1.0 | 1.000 | |
| `death` | 1.3 | 1.292 | |

## Forest Bear (`forest-bear.glb`)
| Clip | Req | Actual | Notes |
|---|---|---|---|
| `telegraph_claw` | 0.5 | 0.500 | Right paw cocked high/out, lean back |
| `attack_claw` | 0.45 | 0.458 | Diagonal swipe, hit ~0.08-0.17 |
| `telegraph_maul` | 0.9 | 0.917 | Rears high, both paws overhead |
| `attack_maul` | 0.6 | 0.583 | Both paws smash, impact ~0.17 |
| `telegraph_slam` | 0.8 | 0.792 | Deep crouch coil |
| `attack_slam` | 0.7 | 0.708 | Leap (apex ~0.22, +1.3 m up), land ~0.42 (impact), ~1.3 m fwd travel |
| `stagger` | 1.0 | 1.000 | |
| `death` | 1.3 | 1.292 | |

## Arbor Fabricator (`arbor-fabricator.glb`, legs use 2-bone IK to stay planted)
| Clip | Req | Actual | Notes |
|---|---|---|---|
| `telegraph_print` | 1.0 | 1.000 | Gantry/toolhead lean forward and aim |
| `attack_print` | 1.0 | 1.000 | Toolhead sweeps left/right "printing" lines |
| `telegraph_laser` | 1.2 | 1.208 | Crouch, gantry levelled forward |
| `attack_laser_sweep` | 1.6 | 1.583 | Body yaws +42 -> -42 deg, sweep active ~0.2-1.4 |
| `telegraph_mortar` | 0.9 | 0.917 | Gantry/toolhead tilt back, pointing up |
| `attack_mortar` | 0.5 | 0.500 | Recoil kick at ~0.08 (launch) |
| `telegraph_stomp` | 1.0 | 1.000 | Front legs raised, body rocks back |
| `attack_stomp` | 0.7 | 0.708 | Slam ~0.10 (shockwave) |
| `stagger` | 1.2 | 1.208 | |
| `death` | 2.0 | 2.000 | Legs splay and collapse, hold from ~1.5 |
