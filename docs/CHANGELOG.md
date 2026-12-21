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
- Offline 6v6 Final Cut is now a square-control match. A team scores while it holds the town square and the other team is not contesting it. First to 50.
- Practice range, duel, neighborhood brawl, and LAN 1v1 host/join.
- Nine-hero roster with simplified kits.
- Bots path around the fountain and push the square when they cannot see a target.
- Pleasantville streets are readable again, with lane paint, crosswalks, a market awning, and a red control ring.
- Pleasantville was rebuilt with original Blender buildings, shops, props, trees, hedges, warmer lighting, colored surfaces, and ink outlines. Spawn points and the town-square control area are unchanged.
- Pleasantville now follows the 1930s cartoon town sheet: clapboard houses, diner, theatre, factory, brick tunnel, town-square statue, water tower, and globe lamps. Team spawns, pickup points, and square control are unchanged. Nature models are Quaternius CC0. Surface maps are tinted HoaKit CC0.
- Pleasantville dusk pass: warmer low sun, cast shadows, lamp glow, a smiling moon, drifting clouds, a small airship, cartoon brick, a cream diner, a readable theatre blade, and a clearer square statue. Spawns and the 7.6 m control square are unchanged.
- Pleasantville street pass: the square statue now reads as a waving rubber-hose mascot with a cream face, pie eyes, grin, bow, cream shorts, and white gloves. Houses have steeper pitched roofs and glowing windows. Street trees use twisted trunks and clustered canopies. The overview camera looks down the main street instead of across foreground roofs. Spawns, pickups, and the 7.6 m control square are unchanged.
- Pleasantville prop pass: the street truck is a rounded 1930s panel truck with a cream roof, fenders, and whitewalls. Bushes are lumpy shrubs instead of single blobs. The statue has a black head rim, horns, and a waving glove. Dusk light keeps the road readable with long shadows. Spawns, pickups, and the 7.6 m control square are unchanged.
- Practice range has a sky, boundary walls, a firing bay, fences, and distance marks.
- First-person weapon shows a receiver, barrel, drum or fittings, gloves, and a sleeve.
- Other fighters show hero and team nameplates.
- Main menu title sits clear of the key-art character.
- Main menu, hero select, settings, HUD, pause, and scoreboard use original paper-and-ink chrome instead of unstyled engine widgets.
- Hero portraits, ability icons, health, ammo, ultimate, and the crosshair now read as a corrupted vintage cartoon broadcast.
- Menu and HUD presentation moved toward a premium film title card: velvet curtains, gold frames, circular portrait, and a magazine dial.
- Hero select uses illustrated portraits cropped from the studio sheets, tank / damage / support categories, ability descriptions, and a labeled placeholder 3D preview of the selected hero. Patch and the Triage icon use an original reel insignia instead of a medical cross. The Patch cap keeps that reel, and the roster cards fill the panel. The Patch hero-select preview hides the chest cross and shows the same reel.
- Racket's hero-select preview now uses the available Tripo gangster mesh instead of the primitive figure. The preview stays labeled PLACEHOLDER MODEL because the mesh face does not match the Racket sheet.
- Hero select now shows the committed Tripo meshes for Patch, Boiler, Brute, Smudge, Hush, Jinx, Hex, and Static. Those previews stay labeled UNFINISHED because each face still misses its sheet.
- Hero-select preview lighting lifts Hush, Hex, and Jinx so those meshes read against the panel. Pale faces, Brute's gloves, and Static's shirt stay shaded, and the preview materials stay matte. Patch's select card uses a bust crop from the quality sheet, with the reel insignia and no medical cross.
- Hex's hero-select preview lifts the dark coat and hat so they read with the face. The lift stays on the select preview. Pale faces and Brute's gloves stay shaded.
- The practice-range ammo dial uses a Tripo brass ring rendered to a HUD sprite. Racket's Sidestep, Cooked Books, Getaway, and Business Expense icons use Tripo badges rendered the same way. Brute's Shoulder, Barricade, Brace, and Final Notice icons use the same badge renders. Boiler's Overpressure, Stoke, Meltdown, and Vent icons use those badge renders. Smudge's Smear, Blot, Slip, and Blackout icons use the same badge renders. Hush's Fade icon is a Tripo badge. Mark, Vanish, and Dead Air stay the earlier drawings.
- Ink hits no longer paste a blot onto the local camera.
- Weapon, footstep, UI, and Pleasantville ambience audio were regenerated as original layered effects. Guns now have distinct tommy, scatter, needle, and sprayer reports.
- Combat presentation adds readable muzzle flashes, ink body hits, world impacts, and elimination bursts.
- Body hits use a small spark and ink flecks so the target stays visible.
- Combat feedback is stronger: a barrel muzzle flash, a hit ring, brass reload casings, and an elimination pop that leaves nearby fighters readable.
- Guns, hits, reloads, and eliminations use original cartoon-layered reports. Menu and match music are original vintage jazz sketches, not quoted standards.
- Body and wall hits now leave a small ink blot and droplets. The blot stays small so the dummy remains readable.
- Ink impacts now read as cartoon splats with a cream edge and droplets. The body splat stays on the chest so the head and limbs remain visible.
- Body ink grows with distance so a hit at about 8 m still reads as a splat without covering the face.
- Needle, tommy, and sprayer reports were retuned so the measured gun spectra sit farther apart. The mix was not auditioned on this machine.

This is still a vertical slice. It is not a finished commercial hero shooter.

## Unmerged work not on `main`

- Pleasantville night rebuild and Tripo street landmarks, tip `088a02e`.
- Character and weapon Tripo meshes, tip `5df40fb`.
- Menu, hero select, and gold combat HUD, tip `7ac2a8f`.
- Bot fountain and house pathing, tip `99a9797`.
- Click-fire, coyote, stairs, and related feel fixes, tip `533aaad`.
- Per-gun audio and ink hit cards, tip `44f99ac`.
