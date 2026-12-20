# OFFSCRIPT independent QA review

**Verdict: FAIL.** The current `main` build (`9c59b4b`) is a playable prototype. It is not a commercial hero-shooter slice, and it is not close to an Overwatch presentation or combat bar.

This review is of `main` as checked out on 20 December 2026. No gameplay, art, UI, or audio files were changed. Headless tests were run with Godot 4.8.stable. Screenshots were captured on this Linux machine with the Compatibility renderer on Mesa llvmpipe. There is no sound device here, so the mix was not heard. The Windows executable was not launched.

## What was tested

| Check | Result |
| --- | --- |
| `tools/gunplay_test.gd` | Passed. Body 16.0, headshot 29.6, wall block, reload, interrupt, fire-rate gate |
| `tools/team_test.gd` | Passed. 12 fighters, player moved 3.46 m |
| `tools/settings_test.gd` | Passed |
| `tools/smoke_test.gd` | Passed. Duel loaded, health 200, ammo 32 |
| `tools/control_test.gd` | Passed. Holding the square scored 2–0 |
| LAN host/client scripts | Host saw the client and a 2.5 m move. After the host script exited, the client reported `HOST LEFT THE FRAME`. LAN combat was not verified |
| Rendered 6v6 probe | Bots damaged and eliminated each other. Kill feed updated. Square score moved. Player burst dealt 64 damage to Hush. Rendered frame rate on this machine was 21 FPS |
| Audio | Not verified. No sound device |
| Windows launch | Not verified |

Headless combat numbers work. That does not clear the visual or commercial bar.

## Screenshots

Fresh captures from this `main` build:

- Menu: `docs/qa/screenshots/menu.png`
- Practice range: `docs/qa/screenshots/practice_range.png`
- Pleasantville match: `docs/qa/screenshots/pleasantville_match.png`
- Practice hit after a confirmed 16-damage body shot: `docs/qa/screenshots/practice_range_hit.png`
- Pleasantville after 16 seconds of bot combat: `docs/qa/screenshots/pleasantville_combat.png`
- Player burst during that match: `docs/qa/screenshots/pleasantville_player_burst.png`

## Screenshot review

### Menu

The title card is the strongest screen. Key art is readable, the OFFSCRIPT title sits clear of the character, and PLAY / HEROES / SETTINGS / EXIT can be read. That poster is not the in-game product. Hero select is a text grid. There is no 3D hero gallery, no animated portrait, and no loadout presentation of the kind a commercial hero shooter uses on first boot.

### Practice range

Rejected as prototype art. The floor is a flat tiled plane. Boundary walls and the firing bay are boxes. Targets are the same blocky Racket figure repeated down the lane. Distance marks and the wall-test sign are readable, but the space is a graybox with a few props.

Rejected for a placeholder weapon. The first-person gun is a stack of boxes and cylinders: slab receiver, rectangle barrel, disc drum, plank grip, and mitten hands. It does not read as a finished tommy gun.

HUD numbers are readable. Health `200`, ammo `32`, ability lines, and `PRACTICE` can be read on the dark plates. The HUD is still prototype chrome: flat rectangles, typewriter text, and no hero portrait, ammo graphic, or ult meter of commercial quality. This review does not reject the HUD as unreadable.

### Pleasantville match

Rejected as prototype art. Streets, crosswalks, the market, houses, cars, lamps, and the fountain are readable as a town layout. They are still simple models. Cars are black boxes with white dots for lamps. Heroes are stiff, low-detail figures with weak silhouettes. Nameplates work. A dark circular blot sits in the sky. Default graphics quality is Low, so shadows and outlines are off.

The same placeholder viewmodel fills the lower right of the screen. Score `0 HOLD THE SQUARE 0` and the timer are readable.

### Combat presentation

Hitscan damage, headshots, wall blocking, reload, and 6v6 eliminations all occurred. Combat is not dead. Combat presentation is broken for a commercial slice.

After a confirmed body shot on the practice dummy, the ink hit effect draws as a large opaque black square over the target, with a white splat and the word `HIT`. The same black card covers the fight in Pleasantville. `assets/fx/ink_splash.png` is almost fully black, with a maximum luminance of 8. The quad reads as a UI sticker pasted on the camera, not as a world impact. That fails a commercial combat-readability bar even though the damage value is correct.

## Defects that block a commercial slice

1. **Prototype 3D art.** Practice range, Pleasantville, heroes, targets, cars, and props are still graybox or low-detail models. They do not meet a commercial hero-shooter art bar.
2. **Placeholder first-person weapons.** Viewmodels are assembled from boxes and cylinders in `scripts/art/figure_builder.gd`. They read as stand-in geometry.
3. **Broken hit presentation.** A successful shot stamps a black square over the target. Damage registers, but the fight is obscured at the moment of impact.
4. **Incomplete 6v6 roster spawn.** With Racket selected, team spawn only uses the first names in roster order. Patch, Hex, and Static never appear in the offline 6v6 match. A nine-hero game that cannot field three of its heroes in the main mode is not a commercial slice.
5. **Prototype HUD and hero select.** The HUD is readable and still far below a commercial hero shooter. Hero select is text only.
6. **No shipped online or Steam path.** LAN is a 1v1 host/join flow. There is no matchmaking and no Steam integration.
7. **Unverified commercial playback.** This machine rendered the 6v6 probe at 21 FPS on llvmpipe. Audio was not heard. Windows playback was not launched.

## What passed

The menu loads. Practice range and Final Cut load. Headless gunplay, movement, square control, and settings tests passed. Offline bots can damage, headshot, and eliminate each other. Square score and the kill feed update. Those results keep this a working prototype. They do not make it a commercial slice.

## Out of scope for this review

This pass did not implement art, weapons, HUD, audio, or gameplay fixes. Those belong to the owning roles. This branch only adds the QA review and the screenshots used to reach the fail verdict.
