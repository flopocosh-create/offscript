extends SceneTree

## Loads generated audio and FX, then fires once in a practice match.
## This machine has no sound device; success means files load and scripts run.

const REQUIRED_AUDIO := [
	"gunshot", "gun_tommy", "gun_scatter", "gun_needle", "gun_sprayer",
	"ricochet", "impact", "reload", "hit", "headshot", "elim",
	"footstep", "footstep_a", "footstep_b", "footstep_c",
	"dash", "ui", "ui_hover", "ui_confirm", "pickup", "ult", "empty",
	"jump", "land", "melee", "hitmark", "headshot_mark",
	"music_menu", "music_match", "ambience", "ambience_range"
]

const REQUIRED_FX := [
	"res://assets/fx/muzzle.png",
	"res://assets/fx/muzzle_core.png",
	"res://assets/fx/ink_splash.png",
	"res://assets/fx/ink_hit.png",
	"res://assets/fx/ink_rim.png",
	"res://assets/fx/ink_splat.png",
	"res://assets/fx/ink_drop.png",
	"res://assets/fx/impact.png",
	"res://assets/fx/elim.png",
	"res://assets/fx/hit_spark.png",
	"res://assets/fx/hit_ring.png",
	"res://assets/fx/smoke.png",
	"res://assets/fx/casing.png",
	"res://assets/fx/mag.png"
]


func _initialize() -> void:
	await process_frame
	var audio = root.get_node_or_null("AudioDirector")
	if audio == null:
		_fail("AudioDirector autoload missing")
		return
	var missing: PackedStringArray = audio.missing_from(PackedStringArray(REQUIRED_AUDIO))
	if missing.size() > 0:
		_fail("missing audio streams: %s" % ", ".join(missing))
		return
	for path in REQUIRED_FX:
		if not ResourceLoader.exists(path):
			_fail("missing fx texture %s" % path)
			return
		var tex = load(path)
		if tex == null:
			_fail("could not load fx texture %s" % path)
			return
	var CombatFx := load("res://scripts/fx/combat_fx.gd")
	if CombatFx == null:
		_fail("combat_fx.gd failed to load")
		return
	audio.play_music("music_menu")
	audio.play_ui()
	audio.play_weapon("tommy", Vector3.ZERO, true)
	audio.play_footstep(Vector3.ZERO, true)
	var game = root.get_node_or_null("Game")
	if game == null:
		_fail("Game autoload missing")
		return
	game.mode = game.Mode.RANGE
	game.hero = "Racket"
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		_fail("match scene failed to open")
		return
	await process_frame
	await process_frame
	await create_timer(1.0).timeout
	var match_node := current_scene
	if match_node == null or match_node.local_player == null:
		_fail("practice match did not spawn a player")
		return
	var player = match_node.local_player
	player._fire()
	CombatFx.ink_hit(match_node, player.global_position + Vector3(0, 1.2, -2), Vector3.BACK, false, player)
	CombatFx.world_impact(match_node, player.global_position + Vector3(1, 0.1, -3), Vector3.UP)
	CombatFx.elimination(match_node, player.global_position + Vector3(-2, 0, -3))
	CombatFx.muzzle_flash(match_node, player.eye_position() + Vector3(0, 0, -0.6), Vector3.FORWARD, "scatter", false)
	CombatFx.reload_fx(match_node, player.eye_position() + Vector3(0.1, -0.1, -0.4), Vector3.FORWARD)
	player._begin_reload()
	await create_timer(0.4).timeout
	print("AUDIO_FX_OK streams=", audio.loaded_names().size(), " ammo=", player.ammo)
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
