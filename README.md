# OFFSCRIPT

You were never supposed to leave the frame.

OFFSCRIPT is a competitive first-person hero shooter from Charkoal Studios. This repository is the first playable vertical slice: Racket, a compact Pleasantville duel, offline rivals, and a LAN 1v1.

The full game is planned as a free-to-play Steam release. Heroes stay free. Cosmetics are the only planned purchases. Nothing here has been published to Steam.

## What you can play now

- Main menu, settings, pause, scoreboard, and a win screen
- Racket with an automatic rifle, reload, headshots, quick melee, three abilities, and the Business Expense ultimate
- A compact Pleasantville block: square, church, supermarket, houses, cover, and neighbourhood notices
- A duel against The Understudy, or a free-for-all against three rivals
- First to 10 eliminations
- Health pickups, eliminations, and respawns
- Host or join a LAN 1v1 on port 7777

## Controls

- WASD: move
- Mouse: aim
- Left click: fire
- R: reload
- Q: Sidestep
- E: Cooked Books
- Shift: Getaway
- F: Business Expense
- V: melee
- Tab: scoreboard
- Esc: pause

## Run the project

Install [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/) and open this folder as a project. The slice uses the Compatibility renderer.

From a terminal, after Godot is on your PATH:

```bash
godot --path .
```

## Windows build

A Windows export needs the Godot 4.8 export templates installed.

```bash
godot --headless --path . --export-release "Windows Desktop" build/windows/OFFSCRIPT.exe
```

The packaged executable is `build/windows/OFFSCRIPT.exe`.

## Why this slice is not an Unreal project

The preferred shipping engine is Unreal Engine 5. This development environment is a Linux machine without a GPU, and it cannot sign in to Epic or run the Unreal editor. The slice is built in Godot 4.8 so it can be written, run, and exported here.

What that choice gives up for now:

- Unreal's Lyra multiplayer framework, replication, and dedicated-server tooling
- A project that opens directly in the Unreal Editor and Visual Studio setup already installed on the studio Windows machines
- Unreal-specific rendering tools

What it keeps:

- A playable first-person match with Racket's kit
- A black-and-white cartoon presentation
- Source that can be edited, and a Windows executable exported from the project
- A path to rebuild the same slice in Unreal later, using this slice as the gameplay and art reference

## Later Steam work

Still ahead, and not started in this slice: the other eight heroes, Final Cut, ranked matchmaking, Steamworks, store art beyond the key image, and a trailer. Do not upload a store page or spend the Steam Direct fee until the studio decides to.

Asset licences are listed in `docs/ASSET_LICENSES.md`.
