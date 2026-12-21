# OFFSCRIPT agent brief

Shared brief for Grok, Claude, Codex, and any other coding agent working in this repository.

## Creative direction

OFFSCRIPT is a 1930s rubber-hose cartoon hero shooter. Keep all nine heroes and the original 6v6 vision. The vertical slice is the foundation of that full game, not a scope cut.

Characters should read as cartoony rubber-hose art, not glossy plastic. Preserve the glamorous adult designs for Patch and Jinx. Do not simplify or compromise that direction.

Tripo Studio is the preferred source for original 3D models: characters, weapons, buildings, and environmental props. Custom UI art supplied by Zoinks is authorised, including sprite sheets, HUD components, illustrations, and menu artwork. Commercially compatible third-party assets need a license check for that specific asset before integration. Open-source code may be adapted only where its license permits commercial distribution.

Use existing Studio credits only. Do not buy credits or use the developer API.

## Technical standards

- Engine: Godot 4.8. The project uses the Compatibility renderer.
- Keep the existing project structure: `project.godot`, `scenes/`, `scripts/`, `assets/`, `shaders/`, `tools/`, and `docs/`.
- The main scene is `res://scenes/main_menu.tscn`.
- Do not ship primitive placeholders as the finished look. Imported art, models, animations, shaders, and audio stay in the project.
- Large binaries belong in Git LFS. Follow `.gitattributes`.

## Development workflow

- Branch from the relevant existing branch. The playable slice lives on `cursor/vertical-slice` until a reviewed merge.
- Do not rewrite history. Do not force-push shared branches.
- Do not merge to `main` without review.
- Keep secrets out of git. Do not commit API keys, credentials, `.env` files, generated caches, exported executables, build output, Windows packages, or zip parts.
- Do not change repository visibility.

## Testing

Before reporting a change:

1. Open the project in Godot 4.8.
2. Run the main scene.
3. Check movement, shooting, and reload.
4. If `cursor/vertical-slice` is the branch under test, also check the slice street.

Report what was actually run, including the Godot version, the branch and commit, and any check that could not be run. Do not claim a test that was not executed.
