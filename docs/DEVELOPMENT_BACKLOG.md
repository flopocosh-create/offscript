# OFFSCRIPT development backlog

Baseline date: 21 December 2026. This list is ordered by broken gameplay first. Decoration comes after a single playable build exists.

Nothing in this backlog was implemented during the baseline. The specialist branches are unmerged.

## P0 — broken or split gameplay

1. **Integrate the unmerged specialist branches onto one playable build.** `main` at `9c59b4b` is the only fully integrated slice. Latest art, HUD, click-fire, bot pathing, and ink FX live on separate tips. A local merge of `cursor/gameplay-combat-cb7d` then `cursor/physics-game-feel` conflicted in `scripts/combat/fighter.gd` and `scripts/combat/bot_brain.gd`. Do not treat any one specialist tip as the combined game.
2. **Short fire clicks are dropped on `main`.** A press-and-release of `fire` before the next physics tick left ammo at 32. The same probe on `cursor/physics-game-feel` `533aaad` spent one round, 32 to 31. `fighter.gd` on `main` still reads `Input.is_action_pressed("fire")` only.
3. **Racket's ultimate does nothing on `main`.** `_use_ult()` handles Patch, then a shared cone for several heroes, then Hush. Racket falls through the `_` branch with `pass`. The HUD still advertises Business Expense. The gameplay branch adds Racket ult timing; that code is not on `main`.
4. **Pleasantville night map is too slow to play on this renderer.** `cursor/pleasantville-environment-762e` `088a02e` launched a 6v6, but the measured team-match rate was `FPS_AVG 7.08` (low 7, high 8). In the 1.8 s capture settle the local player was already at 83 health. `main` measured `FPS_AVG 19.5` on the older street.
5. **House collision is an unrotated box.** `pleasantville.gd` `_collider()` always builds a `BoxShape3D` at the given size and never yaws with the mesh. Known issues already record this. Rotated houses can block or miss shots relative to the visible walls.

## P1 — unfinished combat systems

6. Ability kits still share one movement and shooting foundation. Several Q/E/Shift handlers reuse dash, cook, mark, or cone damage. This is playable, but it is not nine distinct heroes.
7. Hard bots still focus the player. The baseline 6v6 capture on `main` showed health 186 within about two seconds of spawn. On the Pleasantville tip the same settle left health 83.
8. LAN is a 1v1 host/join on port 7777. `tools/lan_host.gd` quits after 7 seconds. LAN combat, hit sync, and respawn were not verified in this baseline.
9. Heroes and weapons are unskinned GLBs (`skins: 0`, `animations: 0`) on both `main` and the character tip. Locomotion is scripted part motion, not a rig.
10. Bot cover use is still limited. Gameplay-branch tests passed fountain and house probes on `99a9797`; those fixes are not on `main`.

## P2 — unfinished presentation, after gameplay is one build

11. Latest menu and hero select exist only on `cursor/ui-menu-hud-e226` `7ac2a8f`. Hero select still labels Racket `PLACEHOLDER MODEL`. Other previews are labeled unfinished because faces miss the sheets.
12. Latest in-match heroes and the Racket Tommy viewmodel exist only on `cursor/character-weapon-art-20d7` `5df40fb`. World heroes still carry an `UNFINISHED` plate. `main` still shows primitive fighters and a grey first-person gun.
13. Latest night street exists only on the Pleasantville tip. The moon still reads as a smiling face. Several landmarks remain simplified.
14. Combat HUD on `main`, character, and Pleasantville is still the grey prototype plate. The gold HUD is on the UI tip only.
15. Audio streams load (`AUDIO_FX_OK streams=31` on the audio tip). This machine has no `/dev/snd`, so the mix was not heard.

## Art and credit rules for later work

- Zoinks bought 1000 Tripo Studio credits on 21 December 2026. Generation may resume on those existing credits.
- Do not buy more credits. Do not use the Tripo developer API.
- Racket face generation stays stopped. The last approved pass missed the sheet.
- Do not replace Tripo meshes with primitive meshes.
- Isolate one object on a solid background. Import a mesh only when it matches its reference.
- Character models should read as cartoony rubber-hose art, not glossy plastic.
