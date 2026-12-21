# Known issues

Baseline of 21 December 2026. Only items seen in this pass, plus issues already recorded on `main` that this pass did not re-disprove.

## Broken or blocking gameplay

- No single branch contains the latest map, heroes, HUD, click-fire fix, bot pathing, and ink FX. `main` `9c59b4b` is the integrated playable slice. Latest art is unmerged.
- Merging `cursor/gameplay-combat-cb7d` and then `cursor/physics-game-feel` conflicted in `scripts/combat/fighter.gd` and `scripts/combat/bot_brain.gd`. The combination was not resolved and was not launched.
- On `main`, a fire click that is pressed and released before the next physics tick does not shoot. Probe: ammo stayed 32. On `cursor/physics-game-feel` the same probe spent one round.
- On `main`, Racket's ultimate Business Expense consumes charge and shows a toast, then hits the empty `_` branch. It deals no unique effect.
- `cursor/pleasantville-environment-762e` launched, but a 6v6 on this llvmpipe renderer measured `FPS_AVG 7.08`. That is too slow for reliable look and fire. The capture settle already showed local health 83.
- Collision for houses and many props is an axis-aligned `BoxShape3D`. Rotated meshes do not rotate their colliders.

## Unfinished systems

- Nine heroes share one movement and shooting foundation. Ability kits reuse dash, cook, mark, heal, and cone damage.
- Hard bots focus the player. `main` 6v6 capture showed health 186 shortly after spawn.
- LAN host test script exits after 7 seconds. LAN combat was not verified in this baseline.
- Hero and weapon GLBs inspected here have no skins and no animation clips.
- Character-tip world heroes still show an `UNFINISHED` plate. UI-tip Racket preview still says `PLACEHOLDER MODEL`.
- `main` practice range still shows block targets, a grey first-person gun, and prototype HUD plates.
- Pleasantville moon still reads as a smiling face. Several street landmarks remain simplified relative to the night-street sheet.

## Environment limits of this baseline

- Renderer: Mesa llvmpipe. Rates here are not a discrete-GPU forecast.
- No `/dev/snd`. Audio checks only prove streams loaded.
- Windows executable was not relaunched.
- There is no recorded voice acting.
- There is no internet matchmaking and no Steam integration.

## Tripo and credits

- Zoinks bought 1000 Tripo Studio credits on 21 December 2026. New generation may resume on those existing credits.
- Do not buy more credits. Do not use the Tripo developer API.
- Racket face generation stays stopped. The last approved pass missed the sheet.
- Do not replace existing Tripo meshes with primitive meshes.
