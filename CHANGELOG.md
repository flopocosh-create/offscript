# OFFSCRIPT changelog

## Day-shift baseline — 21 December 2026

Recorded on branch `cursor/day-shift-records` from `main` `9c59b4b`. No gameplay or art was changed. Nothing was merged.

### What was backed up

- Full git bundle of every fetched tip, stored as split gzip parts under the project store `internal/day-shift-backup/`.
- Tip SHAs written to `internal/day-shift-backup/branch-tips.txt`.

### What was launched

Godot `4.8.stable.official.6b1d9928d`, Compatibility, Mesa llvmpipe, `--audio-driver Dummy`.

| Build | Tip | Launched | Notes |
| --- | --- | --- | --- |
| `main` | `9c59b4b` | Yes | Integrated playable slice. Menu, hero select, practice range, 6v6. Team `FPS_AVG 19.5`. |
| `cursor/ui-menu-hud-e226` | `7ac2a8f` | Yes | Latest menu and hero select. Team `FPS_AVG 15.83`. Map and heroes still the older slice. |
| `cursor/character-weapon-art-20d7` | `5df40fb` | Yes | Latest in-match heroes and Racket viewmodel. Team `FPS_AVG 11.875`. |
| `cursor/pleasantville-environment-762e` | `088a02e` | Yes | Latest night street. Team `FPS_AVG 7.08`. |
| `cursor/physics-game-feel` | `533aaad` | Click and physics tests | Short click spent ammo. `PHYSICS_OK`. |
| `cursor/gameplay-combat-cb7d` | `99a9797` | Headless gameplay test | `GAMEPLAY_OK`. |
| `cursor/audio-effects-3f4d` | `44f99ac` | Headless audio check | `AUDIO_FX_OK streams=31`. Mix not heard. |

A local combination of gameplay then physics conflicted and was aborted. No combined build was launched.

### Slice history already on `main`

- Hitscan weapons, headshots, wall blocking, recoil, reload, and reload interruption.
- Offline 6v6 Final Cut square-control match. First to 50.
- Practice range, duel, neighborhood brawl, and LAN 1v1 host/join.
- Nine-hero roster with simplified kits.

This is still a vertical slice. It is not a finished commercial hero shooter.

## Unmerged work not on `main`

- Pleasantville night rebuild and Tripo street landmarks, tip `088a02e`.
- Character and weapon Tripo meshes, tip `5df40fb`.
- Menu, hero select, and gold combat HUD, tip `7ac2a8f`.
- Bot fountain and house pathing, tip `99a9797`.
- Click-fire, coyote, stairs, and related feel fixes, tip `533aaad`.
- Per-gun audio and ink hit cards, tip `44f99ac`.
