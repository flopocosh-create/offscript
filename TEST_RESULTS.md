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
| `tools/gunplay_test.gd` | `GUNPLAY_OK`. Body 16.0, head 29.6, wall, reload, interrupt, rate |
| `tools/team_test.gd` | `TEAM_OK fighters=12 moved=3.456` |
| `tools/settings_test.gd` | `SETTINGS_OK` |
| `tools/smoke_test.gd` | `SMOKE_OK fighters=2 health=200.0 ammo=32` |
| `tools/control_test.gd` | `CONTROL_OK score=2` |

### Other tips

| Test | Result |
| --- | --- |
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
