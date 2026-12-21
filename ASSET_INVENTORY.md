# Asset inventory

Baseline of 21 December 2026. Counts are files present on each tip. This is not a licence recertification.

## `main` `9c59b4b`

Integrated slice art. Prototype meshes.

- Heroes: `racket`, `brute`, `boiler`, `smudge`, `hush`, `jinx`, `patch`, `hex`, `static` as `.glb`
- Guns: `tommy`, `scatter`, `needle`, `sprayer`
- Town kit: `house`, `house_0`, `house_1`, `house_2`, `church`, `market`, `fountain`, `car`, `tree`, `lamp`, `fence`, `bench`, `mailbox`, `pole`
- Inspected `racket.glb`: 220672 bytes, 27 meshes, 0 skins, 0 animations
- Fonts: Special Elite, Rye
- Audio on `main`: ambience, dash, elim, empty, footstep, gunshot, headshot, hit, hitmark, jump, land, music_match, music_menu, pickup, reload, ricochet, ui, ult

`docs/ASSET_LICENSES.md` on `main` still describes Blender `tools/build_models.py` exports.

## `cursor/character-weapon-art-20d7` `5df40fb`

Later hero and viewmodel meshes. Not on `main`.

World/hero GLBs include the nine heroes plus town kit pieces still used by this branch. Viewmodels: `view_tommy`, `view_scatter`, `view_needle`, `view_sprayer`, `view_patch`, `view_static`, `view_hex`, `view_hush`.

Inspected `racket.glb`: 66465048 bytes, 1 mesh, 0 skins, 0 animations. Inspected `tommy.glb`: 89624 bytes, 17 meshes, 0 skins, 0 animations.

World heroes still receive an `UNFINISHED` Label3D.

## `cursor/ui-menu-hud-e226` `7ac2a8f`

Menu, portrait, HUD, and hero-select preview assets under `assets/ui/`. Preview GLBs: `racket`, `brute`, `boiler`, `smudge`, `hush`, `jinx`, `patch`, `hex`, `static`. In-match `assets/models` on this branch were not the character-tip set.

## `cursor/pleasantville-environment-762e` `088a02e`

78 `.glb` files in `assets/models`. Mix of older kit meshes and `*_tripo.glb` landmarks and props, including:

`arch_tripo`, `arch_pole_tripo`, `barrel_tripo`, `bench_tripo`, `blue_house_tripo`, `cart_tripo`, `crate_tripo`, `diner`, `factory`, `fountain_statue_tripo`, `ghost_tripo`, `lamp_tripo`, `moon_tripo`, `night_facade_tripo`, `scaffold_tripo`, `shop_front_tripo`, `theatre`, `tree_tripo`, `tunnel_sign_tripo`, `water_tower_tripo`

Inspected `tree_tripo.glb`: 899260 bytes, 1 mesh, 0 skins, 0 animations.

Hero GLBs on this branch are still the `main` set. Licence file on this tip still mentions Quaternius nature and HoaKit textures from an earlier environment pass. Later commits restored Tripo tower and theatre tree meshes. Treat the licence file as stale until an integrator rewrites it.

## `cursor/audio-effects-3f4d` `44f99ac`

31 `.wav` files, including per-gun reports `gun_tommy`, `gun_scatter`, `gun_needle`, `gun_sprayer`, footstep variants, UI hover/confirm, melee, impact, and a range ambience bed. FX sprites include ink splat, casing, muzzle, hit ring, and smoke.

## Rules for later asset work

- Every finished model, sprite, and visual asset is meant to be a Tripo Studio asset.
- Zoinks bought 1000 Tripo Studio credits on 21 December 2026. Generation may resume on those existing credits.
- Do not buy more credits. Do not use the Tripo developer API.
- Do not replace Tripo meshes with primitive meshes.
- Racket face generation stays stopped.
