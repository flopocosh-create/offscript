# Test results

Baseline run on 21 December 2026. Godot `4.8.stable.official.6b1d9928d`. Linux, Compatibility renderer, Mesa llvmpipe. These are results from this pass only.

Godot was not on `PATH`. The official 4.8 Linux binary was downloaded, SHA256 `df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893` matched the published digest, and `--version` printed `4.8.stable.official.6b1d9928d`.

Rendered launches used `DISPLAY=:1` and `--audio-driver Dummy`. There is no sound device.

## Launches

| Build | Command result | What appeared |
| --- | --- | --- |
| `main` `9c59b4b` | `BASELINE_FLOW_OK` | Menu, hero select, practice range, 6v6 with 12 fighters |
| `cursor/ui-menu-hud-e226` `7ac2a8f` | `BASELINE_FLOW_OK` | Restyled menu, hero select, range HUD, 6v6 |
| `cursor/character-weapon-art-20d7` `5df40fb` | `BASELINE_FLOW_OK`, `CAPTURE_OK` | Range and 6v6 with later hero and Tommy meshes |
| `cursor/pleasantville-environment-762e` `088a02e` | `BASELINE_FLOW_OK`, `PLEASANTVILLE_CAPTURE_OK` | Night street cameras and 6v6 |
| Combination of specialist branches | Not launched | Gameplay + physics merge conflicted |

No launch of those four tips failed to start.

## Frame rate

24 samples after a 2 s settle, 6v6 team match, `--resolution 1440x860`.

| Build | FPS_AVG | Low | High |
| --- | ---: | ---: | ---: |
| `main` | 19.5 | 19 | 20 |
| UI tip | 15.83 | 15 | 16 |
| Character tip | 11.875 | 11 | 12 |
| Pleasantville tip | 7.08 | 7 | 8 |

Headless `team_test.gd` on `main` printed `fps=145.0`. That is not a graphics benchmark.

## Click fire

Press `fire` and release it before waiting for the next physics tick, practice range, Racket.

| Build | Ammo before | Ammo after | Result |
| --- | ---: | ---: | --- |
| `main` | 32 | 32 | Click dropped |
| `cursor/physics-game-feel` | 32 | 31 | Click fired |

## Headless tests actually run

### `main`

| Test | Result |
| --- | --- |
| Gunplay body shot | Passed. 16.0 damage, expected 16.0 |
| Gunplay headshot | Passed. 29.6 damage, expected 29.6 |
| Shot through a wall | Passed. Hidden target took no damage |
| Reload refill | Passed |
| Reload interrupt with ammo remaining | Passed |
| Fire-rate gate | Passed |
| Duel smoke | Passed. 2 fighters, 200 health, 32 ammo |
| 6v6 spawn and move | Passed. 12 fighters, player moved 3.46 m |
| Square control | Passed. Team 0 scored 2 while holding the square and team 1 scored 0 |
| Settings persistence | Passed |
| Audio and FX load | Passed. 31 streams loaded; practice fire spawned hit presentation without script errors |
| Pleasantville rebuild retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the town art rebuild |
| Pleasantville cartoon-town retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the diner, theatre, factory, tunnel, statue, and water tower pass |
| Pleasantville dusk retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the dusk lighting, statue, diner, theatre blade, and brick pass. Team test moved 3.46 m. Square control scored 2 |
| Pleasantville street retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the statue, roof, tree, and lighting pass. Team test moved 3.46 m. Square control scored 2 |
| Pleasantville prop retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the truck, foliage, statue, street, and lighting pass. Team test moved 3.46 m. Square control scored 2 |
| Pleasantville street rebuild retest | Gunplay, 6v6 spawn and move, square control, settings, and duel smoke all passed after the dusk sky, lantern, diner, statue, and leaf-card pass. Team test moved 3.46 m. Square control scored 2 |
| LAN host/client | Host saw 2 fighters and the rival move. Client connected. The host script then exited, so the client reported the host had left. LAN combat was not verified |
| Rendered frame rate | A recorded 6v6 demo reported 21 FPS on this machine's llvmpipe software renderer. Headless team test reported 145 FPS, which is not a graphics benchmark |

The Windows executable was exported from this project. It was not launched on Windows.
Audio and combat effects were generated and loaded. This machine has no sound device, so the mix was not heard. Practice-range frames were captured on llvmpipe for a hit, a reload, and an elimination. The dummy stayed readable on the hit. The reload showed brass casings. The elimination left a small ground blot and did not cover the other dummies.
A later ink pass captured a close body hit and a wall hit. The body hit left a small ink blot on the dummy's chest and the dummy stayed readable. Dummy health dropped from 200 to 184. The wall hit left a small dark blot and droplets on the wood. These frames were seen in engine. The gun mix was not heard.
A follow-up ink pass captured a close body hit, a mid-range body hit, and a wall hit. The close body hit showed a cream-edged cartoon splat and droplets on the chest. The dummy's head, hat, arms, and legs stayed visible, and health dropped from 200 to 184. The mid-range hit still showed the splat on the dummy. The wall hit showed a black blot, cream edge, and droplets on the wood. These frames were seen in engine. Sound was unheard: this machine still has no audio device.
A mid-range recapture at about 8 m showed a cream-edged cartoon splat and droplets on the dummy torso. The hat, face, arms, and legs stayed visible. Health dropped from 184 to 168. Sound was unheard: this machine still has no audio device.

The day-shift baseline also recorded these script results on the unmerged tips:

| Test | Result |
| --- | --- |
| `tools/gunplay_test.gd` | `GUNPLAY_OK`. Body 16.0, head 29.6, wall, reload, interrupt, rate |
| `tools/team_test.gd` | `TEAM_OK fighters=12 moved=3.456` |
| `tools/settings_test.gd` | `SETTINGS_OK` |
| `tools/smoke_test.gd` | `SMOKE_OK fighters=2 health=200.0 ammo=32` |
| `tools/control_test.gd` | `CONTROL_OK score=2` |
| `cursor/gameplay-combat-cb7d` `tools/gameplay_test.gd` | `GAMEPLAY_OK`. Fountain jammed 0. House closest 7.56, pressed 0 |
| `cursor/physics-game-feel` `tools/physics_test.gd` | `PHYSICS_OK` |
| `cursor/audio-effects-3f4d` `tools/audio_fx_check.gd` | `AUDIO_FX_OK streams=31 ammo=31`. Not heard |

## Not run in this baseline

- LAN host/client combat
- Windows executable
- A merged combination build
- A full human play session
- Audio listening
- Discrete GPU measurement

## Screenshots

Genuine viewport captures from the launches above are in the project store at `media/day-shift/baseline/`.

