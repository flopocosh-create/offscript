# Known issues

Baseline of 21 December 2026. Only items seen in this pass, plus issues already recorded on `main` that this pass did not re-disprove.

The specialist slices listed below were later combined on `cursor/playable-integration`. Items that this merge retests are updated after that run.

- Pleasantville is closer to the concept sheet than the earlier toy street, and still short of it. The sky is a painted dusk panorama with a moon, lamps are lantern posts, the diner has framed windows and shutters, and foliage is leaf cards. An in-engine screenshot is still not recognizable as the painted sheet. The statue remains cruder than the sheet mascot. Trees and bushes are card foliage, still simpler than the sheet. Buildings, the truck, and the airship stay simplified models.
- The theatre blade sign reads THEATRE from the front approach. The factory loading door is still a plain wood panel.
- Distant skyline houses repeat one simplified model. The moon, clouds, airship, lamps, and factory smoke move slightly.
- Some street foregrounds stay very dark at dusk, and the tunnel interior is still brighter than the sheet.
- The nine heroes share one movement and shooting foundation. Ability kits are simplified.
- On the default hard difficulty, bots focus the player and can eliminate them quickly.
- Bot pathing is better around the fountain, but cover use is still limited.
- LAN is a 1v1 host/join flow on port 7777. There is no internet matchmaking and no Steam integration.
- This test machine renders with llvmpipe and stayed near 20 FPS in a 6v6 match. A real GPU was not available here.
- There is no recorded voice acting.
- Combat audio, vintage jazz beds, and effects were generated and loaded, but this machine has no sound device, so the mix was not heard.
- The Windows build was exported and not run on Windows.
- Collision for rotated houses is still an axis-aligned box.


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
