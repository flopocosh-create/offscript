# OFFSCRIPT

You were never supposed to leave the frame.

OFFSCRIPT is a first-person hero shooter from Charkoal Studios. This repository is a playable slice: a nine-hero roster, Pleasantville, a practice range, offline matches, and LAN 1v1.

Nothing here has been published to Steam.

## What you can play

- Main menu, hero select, settings, pause, scoreboard, and a result screen
- Vertical slice from PLAY: a short Pleasantville block, Racket, and the Tommy
- Practice range with stationary targets, a moving target, a wall that blocks shots, stairs, a slope, a moving lift, and breakable props
- Duel, neighborhood brawl, and offline 6v6 Final Cut, where a team scores by holding the town square
- Hitscan weapons, headshots, reload, abilities, health pickups, eliminations, and respawns
- Host or join a LAN 1v1 on port 7777

## Controls

- WASD: move
- Mouse: aim
- Left click: fire
- R: reload
- Q, E, Shift, F: abilities
- V: melee
- Tab: scoreboard
- Esc: pause

## Run the project

Install Godot 4.8 and open this folder. The slice uses the Compatibility renderer.

```bash
godot --path .
```

Windows players can run `OFFSCRIPT.exe` from the Windows package. That executable does not need Godot installed.

## Tests

```bash
godot --headless --path . --script res://tools/gunplay_test.gd
godot --headless --path . --script res://tools/gameplay_test.gd
godot --headless --path . --script res://tools/physics_test.gd
godot --headless --path . --script res://tools/team_test.gd
godot --headless --path . --script res://tools/settings_test.gd
godot --headless --path . --script res://tools/audio_fx_check.gd
```

See `docs/TEST_RESULTS.md`, `docs/KNOWN_ISSUES.md`, and `docs/ASSET_LICENSES.md`.
