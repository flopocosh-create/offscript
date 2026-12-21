# Resume OFFSCRIPT

This baseline is done. Do not repeat the backup, tip survey, or first-launch screenshots unless a tip SHA has moved.

## Current repo state

- Integrated playable branch: `main` at `9c59b4ba675b05ad6602a68fcd9078e3b74ead22`
- Records branch: `cursor/day-shift-records`, pushed, not merged
- Backup: project store `internal/day-shift-backup/`. Restore steps are in `RESTORE.txt`. The store rejected a single 551 MB bundle, so the verified bundle is split into `bundle-parts/offscript-all-refs.bundle.gz.part00` through `part13`. Reassembled SHA256 `f01a764bc8baf22c89e45b145acc550bc35f9b6bf8711916095fa1068a2fb012`

## Tip SHAs recorded at backup

| Branch | SHA |
| --- | --- |
| `main` | `9c59b4ba675b05ad6602a68fcd9078e3b74ead22` |
| `cursor/pleasantville-environment-762e` | `088a02e83a8e54871d8171eec65cb750a52208da` |
| `cursor/character-weapon-art-20d7` | `5df40fb28143cb23a4c0d2db8a0146b427a3ff38` |
| `cursor/ui-menu-hud-e226` | `7ac2a8f43edfaa8d516ff66e9fc0acb0e4683ccf` |
| `cursor/gameplay-combat-cb7d` | `99a97974ba1aeccdeb96f268fbf347c9afdf7c36` |
| `cursor/physics-game-feel` | `533aaadc0f7de034d12549c19a367ab845c316e9` |
| `cursor/audio-effects-3f4d` | `44f99ac5dd0878b13d22871e827fe4e84e6c2ae0` |
| `cursor/qa-independent-review-a12d` | `890a97f28c8676559f889671c0da2fe9ed9eef9e` |

Fetch before trusting these. If a SHA moved, re-launch that tip only.

## What is actually playable

`main` is the only integrated playable build. It launched. Menu, hero select, practice range, and 6v6 all ran. Team match `FPS_AVG 19.5`. Headless gunplay, team, settings, smoke, and control tests passed.

`main` is not the latest art.

These tips also launched, and each holds a later slice that `main` does not:

- UI `7ac2a8f`: latest menu, hero select, gold HUD. Team `FPS_AVG 15.83`. Street and heroes still old.
- Character `5df40fb`: latest in-match heroes and Racket Tommy. Team `FPS_AVG 11.875`.
- Pleasantville `088a02e`: latest night street. Team `FPS_AVG 7.08`. Too slow on this renderer for comfortable play.

No combination build exists. A local merge of gameplay then physics conflicted in `fighter.gd` and `bot_brain.gd` and was aborted. Do not merge unless the technical director asks.

## Screenshots already captured

Store folder `media/day-shift/baseline/`:

- `menu.png` and `hero_select.png` from UI `7ac2a8f`
- `practice_range.png` and `match.png` from `main` `9c59b4b`
- `pleasantville_street.png` from Pleasantville `088a02e`
- Extra labeled shots: `main_menu.png`, `main_hero_select.png`, `ui_practice_range.png`, `ui_match.png`, `character_practice_range.png`, `character_match.png`, `character_racket_world.png`, `pleasantville_match.png`, `pleasantville_south_spawn.png`, `pleasantville_square_statue.png`

## Read these records next

On `cursor/day-shift-records`:

- `DEVELOPMENT_BACKLOG.md`
- `CHANGELOG.md`
- `KNOWN_ISSUES.md`
- `TEST_RESULTS.md`
- `ASSET_INVENTORY.md`

## Start the next work here

1. Integrate gameplay first: resolve `fighter.gd` and `bot_brain.gd` so physics click-fire and gameplay bot fixes can live together.
2. Bring that combat result onto one branch with the rest of the slice. Do not start with decoration.
3. Fix the dropped short fire click if the physics change is not yet in the integrated build. On `main` the click probe left ammo at 32.
4. Give Racket's Business Expense a real effect, or stop advertising it.
5. Do not ship the Pleasantville night map as the default match until a 6v6 probe on this renderer is clearly above the 7 FPS measured here.

## Credits and Tripo

- Zoinks bought 1000 Tripo Studio credits on 21 December 2026. Generation may resume on those existing credits.
- Do not buy more credits.
- Do not use the Tripo developer API.
- Racket face generation stays stopped.
- Do not replace Tripo meshes with primitive meshes.
- Isolate one object on a solid background. Import only a mesh that matches its reference.

## Machine notes

- Godot 4.8 was not preinstalled. Use `4.8.stable.official.6b1d9928d`.
- Compatibility renderer, llvmpipe, `DISPLAY=:1`, no `/dev/snd`. Launch with `--audio-driver Dummy`.
- Do not claim audible mix, Windows playback, or 60 FPS from this machine.
