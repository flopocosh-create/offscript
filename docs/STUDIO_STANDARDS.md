# OFFSCRIPT studio standards

Technical director rules for parallel work. Read this before editing.

## Engine and units

- Godot 4.8, Compatibility renderer, Jolt physics.
- 1 unit = 1 metre. A standing hero is about 1.8 m tall. Eye height is 1.62 m.
- Collision layers: world 1, body 2, head 4. Hitscan uses mask `1 | 2 | 4`.
- Keep the Compatibility renderer. Do not switch the project to Forward+ or Mobile.
- Default graphics quality is 0 because this machine renders with llvmpipe. New art must still read at quality 0.

## Art direction

- OFFSCRIPT is a forgotten self-aware cartoon town. Rubber-hose 1930s shapes, ink instead of blood, dry absurdist signs.
- Do not copy Overwatch, Cuphead, or any other commercial character or map.
- Generated or downloaded assets need a recorded licence in `docs/ASSET_LICENSES.md`.
- Do not spend money. Meshy and Tripo require paid API access. Do not sign up, buy credits, or call a paid generation API.
- Blender 4.0.2 is installed at `/usr/bin/blender` and can run headless.

## File ownership

Do not edit files owned by another role.

| Role | Owns |
| --- | --- |
| Environment | `scripts/world/pleasantville.gd`, `scripts/world/practice_range.gd`, environment models and textures, `tools/build_environment.py` |
| Characters and weapons | `scripts/art/figure_builder.gd`, hero and gun models, `tools/build_characters.py` |
| Gameplay | `scripts/combat/*`, `scripts/match/match_director.gd` |
| UI | `scripts/menu/*`, `scripts/ui/*`, `assets/ui/*` |
| Audio and effects | `assets/audio/*`, `scripts/autoload/audio_director.gd`, `tools/generate_audio.py`, `scripts/fx/*` |
| QA | `docs/qa/*` and new test scripts under `tools/qa_*` |

`figure_builder.gd` must keep these call signatures, because the rest of the game uses them:

- `material_for(kind, outlined)`
- `instance_model(path)`
- `add_hero(parent, hero_name)`
- `add_viewmodel(camera, gun_name)`
- `animate_figure(figure, speed, time, firing, stride)`

Hero model files stay `assets/models/<hero>.glb` in lowercase. Gun names stay `tommy`, `scatter`, `needle`, `sprayer`.

## Branches

Each role works in its own worktree and branch. Do not commit on `main`. Do not merge. The technical director integrates.

## Honesty

Do not claim a commercial art bar, 60 FPS, Windows playback, or audible mix unless you verified it. This machine has no sound device.
