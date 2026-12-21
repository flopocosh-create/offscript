extends CharacterBody3D

const FigureBuilder := preload("res://scripts/art/figure_builder.gd")
const Heroes := preload("res://scripts/combat/heroes.gd")
const Shot := preload("res://scripts/combat/shot.gd")
const TracerScript := preload("res://scripts/combat/projectile.gd")
const CombatFx := preload("res://scripts/fx/combat_fx.gd")

const GRAVITY := 26.5
const JUMP_VELOCITY := 8.6
const RESPAWN_PROTECT := 1.35
const COYOTE := 0.12
const JUMP_BUFFER := 0.14
const GROUND_ACCEL := 92.0
const GROUND_FRICTION := 98.0
const AIR_ACCEL := 42.0
const AIR_DRAG := 7.5
const AIR_STEER := 26.0
const OUT_OF_COMBAT := 3.4
const REGEN_PER_SEC := 18.0

var hero_name := "Racket"
var display_name := "RACKET"
var team := 0
var is_local_player := false
var is_bot := false
var kit: Dictionary = {}

var MAX_HEALTH := 200.0
var MAG_SIZE := 32
var BODY_DAMAGE := 16.0
var HEAD_MULT := 1.85
var FIRE_INTERVAL := 0.085
var RELOAD_TIME := 1.35
var WALK_SPEED := 7.3

var health := 200.0
var ammo := 32
var alive := true
var kills := 0
var deaths := 0
var ult_charge := 0.0

var yaw := 0.0
var pitch := 0.0
var match_ref: Node = null
var brain: Node = null

var wish := Vector2.ZERO
var want_jump := false
var want_fire := false
var want_reload := false
var want_melee := false
var want_ability_q := false
var want_ability_e := false
var want_ability_shift := false
var want_ultimate := false

var reloading := 0.0
var fire_cd := 0.0
var cooked_left := 0.0
var getaway_left := 0.0
var ult_left := 0.0
var brace_left := 0.0
var cd_q := 0.0
var cd_e := 0.0
var cd_shift := 0.0
var dash_left := 0.0
var dash_velocity := Vector3.ZERO
var melee_cd := 0.0
var protect_left := 0.0
var step_timer := 0.0
var recoil := 0.0
var recoil_pitch := 0.0
var recoil_yaw := 0.0
var shot_index := 0
var shot_reset := 0.0
var anim_time := 0.0
var muzzle_left := 0.0
var coyote_left := 0.0
var jump_buffer := 0.0
var was_on_floor := true
var look_delta := Vector2.ZERO
var sway := Vector2.ZERO
var move_sway := Vector2.ZERO
var gun_inertia := Vector2.ZERO
var gun_inertia_vel := Vector2.ZERO
var gun_kick := 0.0
var recoil_pitch_vel := 0.0
var recoil_yaw_vel := 0.0
var shake_pitch := 0.0
var shake_yaw := 0.0
var shake_pitch_vel := 0.0
var shake_yaw_vel := 0.0
var fov_shown := -1.0
var hose := Vector3.ONE
var hose_target := Vector3.ONE
var last_attacker: Node = null
var flinch := 0.0
var slow_left := 0.0
var slow_mult := 1.0
var combat_left := 0.0
var dash_resist := 0.0

var camera: Camera3D
var head_pivot: Node3D
var view_gun: Node3D
var figure: Node3D
var head_body: StaticBody3D
var body_shape: CollisionShape3D

const BodyFall := preload("res://scripts/combat/part_ragdoll.gd")
# Degrees. The previous 0.22 deg kick was invisible on the crosshair.
const RECOIL_PITCH := [1.45, 1.7, 1.95, 2.15, 2.0, 1.8, 1.55, 1.45, 1.7, 1.9, 1.75, 1.5]
const RECOIL_YAW := [0.0, 0.28, -0.34, 0.4, -0.26, 0.22, -0.38, 0.3, -0.2, 0.28, -0.32, 0.14]
const RECOVER_DEG := 8.4
const RECOIL_SPRING := 78.0
const RECOIL_DAMP := 16.4
const SHAKE_SPRING := 92.0
const SHAKE_DAMP := 15.5


func setup(p_name: String, p_team: int, local_player: bool, bot: bool, host: Node, p_hero := "Racket") -> void:
	hero_name = p_hero
	kit = Heroes.kit(hero_name)
	display_name = p_name
	team = p_team
	is_local_player = local_player
	is_bot = bot
	match_ref = host
	name = p_name.replace(" ", "_")
	MAX_HEALTH = float(kit.health)
	MAG_SIZE = int(kit.mag)
	BODY_DAMAGE = float(kit.damage)
	HEAD_MULT = float(kit.head)
	FIRE_INTERVAL = float(kit.interval)
	RELOAD_TIME = float(kit.reload)
	WALK_SPEED = float(kit.speed)
	health = MAX_HEALTH
	ammo = MAG_SIZE


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.32
	floor_max_angle = deg_to_rad(48.0)
	floor_stop_on_slope = true
	floor_block_on_wall = true
	floor_constant_speed = true
	safe_margin = 0.04
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_ADD_VELOCITY
	# Local camera stays uninterpolated so look stays immediate.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if is_local_player else Node.PHYSICS_INTERPOLATION_MODE_ON
	_build_collision()
	_build_visuals()
	if is_bot:
		brain = preload("res://scripts/combat/bot_brain.gd").new()
		brain.name = "Brain"
		add_child(brain)
		brain.fighter = self


func _build_collision() -> void:
	body_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.38
	body_shape.shape = capsule
	body_shape.position = Vector3(0, 0.69, 0)
	add_child(body_shape)
	set_meta("fighter", self)

	head_body = StaticBody3D.new()
	head_body.name = "Head"
	head_body.collision_layer = 4
	head_body.collision_mask = 0
	head_body.set_meta("fighter", self)
	head_body.set_meta("headshot", true)
	var head_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.23
	head_shape.shape = sphere
	head_body.add_child(head_shape)
	head_body.position = Vector3(0, 1.64, 0)
	add_child(head_body)


func _build_visuals() -> void:
	FigureBuilder.add_hero(self, hero_name)
	figure = get_node("Figure")
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0, 1.62, 0)
	add_child(head_pivot)
	if is_local_player:
		figure.visible = false
		camera = Camera3D.new()
		camera.current = true
		camera.fov = Settings.fov
		fov_shown = Settings.fov
		camera.near = 0.04
		head_pivot.add_child(camera)
		view_gun = FigureBuilder.add_viewmodel(camera, str(kit.gun))
		_clear_muzzle_backing()
	else:
		camera = null
		_add_nameplate()


func _add_nameplate() -> void:
	var plate := Label3D.new()
	plate.name = "Nameplate"
	plate.text = "%s\n%s" % [hero_name.to_upper(), "INK" if team == 0 else "REEL"]
	plate.font_size = 42
	plate.position = Vector3(0, 2.28, 0)
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.modulate = Color(0.93, 0.9, 0.82) if team == 0 else Color(0.78, 0.28, 0.22)
	plate.outline_modulate = Color(0.05, 0.05, 0.05)
	plate.outline_size = 8
	var font: Font = load("res://assets/fonts/SpecialElite-Regular.ttf")
	if font:
		plate.font = font
	add_child(plate)


func eye_position() -> Vector3:
	return global_position + Vector3(0, 1.62, 0)


func aim_direction() -> Vector3:
	var basis_yaw := Basis(Vector3.UP, yaw)
	var pitch_basis := Basis(Vector3.RIGHT, pitch)
	return (basis_yaw * pitch_basis * Vector3(0, 0, -1)).normalized()


func muzzle_origin() -> Vector3:
	if is_local_player and camera != null:
		return camera.global_position
	return eye_position()


func _unhandled_input(event: InputEvent) -> void:
	if not is_local_player or not alive or match_ref == null or match_ref.paused_match or match_ref.match_over:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_delta = event.relative
		yaw -= event.relative.x * Settings.mouse_sensitivity * 0.01
		var invert := -1.0 if Settings.invert_y else 1.0
		pitch -= event.relative.y * Settings.mouse_sensitivity * 0.01 * invert
		pitch = clamp(pitch, deg_to_rad(-85.0), deg_to_rad(85.0))
		_apply_look(0.0)


func _process(delta: float) -> void:
	if is_local_player and alive:
		# Flash lifetime cannot depend on physics ticks. A paused or frozen
		# fighter must still drop the muzzle flash before reload tips the gun up.
		muzzle_left = max(0.0, muzzle_left - delta)
		_apply_look(delta)
		_update_view_feel(delta)
		_update_muzzle_flash()


func _physics_process(delta: float) -> void:
	if match_ref == null:
		return
	_tick_timers(delta)
	if not alive:
		velocity = Vector3.ZERO
		return
	# Remote LAN fighters are posed by snapshots. Their timers still have to run
	# so spawn protection, combat lock, and out-of-combat regen stay in step.
	if not is_local_player and not is_bot:
		_apply_look(delta)
		_animate_presentation(delta)
		return
	if match_ref.match_over or match_ref.paused_match:
		if is_local_player:
			_apply_look(delta)
		return

	if is_local_player:
		_read_player_input()
	elif is_bot and brain != null:
		brain.think(delta)

	_try_abilities()
	_move(delta)
	_keep_camera_under_ceiling()
	if not is_local_player:
		_apply_look(delta)
	_combat()
	_footsteps(delta)
	_animate_presentation(delta)
	if camera != null and not Settings.fov_motion:
		camera.fov = Settings.fov
		fov_shown = Settings.fov


func _tick_timers(delta: float) -> void:
	fire_cd = max(0.0, fire_cd - delta)
	if reloading > 0.0:
		reloading = max(0.0, reloading - delta)
		if reloading == 0.0:
			ammo = MAG_SIZE
			# Empty clicks keep refreshing fire_cd during the reload. Clear that
			# leftover so a held trigger fires on the tick the magazine fills.
			fire_cd = 0.0
	cooked_left = max(0.0, cooked_left - delta)
	getaway_left = max(0.0, getaway_left - delta)
	ult_left = max(0.0, ult_left - delta)
	brace_left = max(0.0, brace_left - delta)
	cd_q = max(0.0, cd_q - delta)
	cd_e = max(0.0, cd_e - delta)
	cd_shift = max(0.0, cd_shift - delta)
	dash_left = max(0.0, dash_left - delta)
	melee_cd = max(0.0, melee_cd - delta)
	protect_left = max(0.0, protect_left - delta)
	coyote_left = max(0.0, coyote_left - delta)
	jump_buffer = max(0.0, jump_buffer - delta)
	shot_reset = max(0.0, shot_reset - delta)
	flinch = max(0.0, flinch - delta)
	slow_left = max(0.0, slow_left - delta)
	if slow_left <= 0.0:
		slow_mult = 1.0
	dash_resist = max(0.0, dash_resist - delta)
	combat_left = max(0.0, combat_left - delta)
	recoil = move_toward(recoil, 0.0, delta * 7.5)
	gun_kick = move_toward(gun_kick, 0.0, delta * 9.0)
	hose = hose.lerp(hose_target, clamp(delta * 11.0, 0.0, 1.0))
	hose_target = hose_target.lerp(Vector3.ONE, clamp(delta * 8.0, 0.0, 1.0))
	# Recover the camera kick after the burst so the spray stays readable.
	# The return is a spring, so a tap settles and a climbed burst still comes
	# back without leaving the crosshair above the target.
	if not want_fire:
		_spring_recoil(delta)
	if shot_reset <= 0.0:
		shot_index = 0
	if alive and combat_left <= 0.0 and health < MAX_HEALTH:
		heal(REGEN_PER_SEC * delta)


func _read_player_input() -> void:
	wish = Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	if wish.length() > 1.0:
		wish = wish.normalized()
	if Input.is_action_just_pressed("jump"):
		jump_buffer = JUMP_BUFFER
	want_jump = jump_buffer > 0.0
	# A click can land and lift before the next physics tick. Held fire still
	# reads the button. The press itself has to count too, or that shot is lost.
	want_fire = Input.is_action_pressed("fire") or Input.is_action_just_pressed("fire")
	want_reload = Input.is_action_just_pressed("reload")
	want_melee = Input.is_action_just_pressed("melee")
	want_ability_q = Input.is_action_just_pressed("ability_q")
	want_ability_e = Input.is_action_just_pressed("ability_e")
	want_ability_shift = Input.is_action_just_pressed("ability_shift")
	want_ultimate = Input.is_action_just_pressed("ultimate")


func _try_abilities() -> void:
	if want_ability_q and cd_q <= 0.0:
		_use_q()
	if want_ability_e and cd_e <= 0.0:
		_use_e()
	if want_ability_shift and cd_shift <= 0.0:
		_use_shift()
	if want_ultimate and ult_charge >= 100.0 and ult_left <= 0.0:
		_use_ult()
	want_ability_q = false
	want_ability_e = false
	want_ability_shift = false
	want_ultimate = false


func _announce(text: String) -> void:
	AudioDirector.play_at("dash", global_position, randf_range(0.94, 1.12))
	if is_local_player and match_ref != null:
		match_ref.toast(text)


func _dash(speed: float, duration: float, prefer_forward := false) -> void:
	var dir := aim_direction()
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(0, 0, -1)
	dir = dir.normalized()
	var right := Vector3.UP.cross(dir).normalized()
	var move := Vector3.ZERO
	if wish.length() > 0.1:
		move = (right * wish.x + dir * -wish.y).normalized()
	elif prefer_forward:
		move = dir
	else:
		move = right if hero_name != "Brute" else dir
	dash_velocity = move * speed
	dash_left = duration
	dash_resist = duration + 0.08


func _use_q() -> void:
	cd_q = 5.0
	match hero_name:
		"Brute":
			cd_q = 6.5
			_dash(16.5, 0.22, true)
			_cone_damage(3.4, 42.0)
		"Patch":
			cd_q = 8.0
			heal(50.0)
		"Hex":
			cd_q = 9.0
			_cone_damage(6.2, 20.0)
		"Static":
			cd_q = 7.0
			_mark_nearest(16.0, 0.0)
			if match_ref != null and is_local_player:
				match_ref.toast("PING")
		"Boiler":
			cd_q = 8.0
			_cone_damage(5.6, 30.0)
		"Smudge":
			cd_q = 6.5
			getaway_left = 1.4
			_dash(14.5, 0.18)
		"Jinx":
			cd_q = 6.0
			_dash(20.0, 0.16)
			_mark_nearest(10.0, 0.0)
		"Hush":
			cd_q = 5.5
			protect_left = max(protect_left, 0.32)
			_dash(19.0, 0.16)
		_:
			_dash(18.5, 0.16)
	_announce(str(kit.q).to_upper())


func _use_e() -> void:
	cd_e = 11.0
	match hero_name:
		"Racket":
			cooked_left = 4.5
		"Brute":
			brace_left = 3.2
			cd_e = 12.0
		"Patch":
			cd_e = 10.0
			_heal_allies(45.0, 9.0)
		"Hush":
			cooked_left = 3.0
			_mark_nearest(18.0, 1.15)
		"Boiler":
			cooked_left = 4.0
			brace_left = 1.6
		"Static":
			cooked_left = 2.4
			_cone_damage(8.0, 16.0)
			_slow_cone(8.0, 1.2, 0.62)
		"Hex":
			cd_e = 10.0
			_mark_nearest(14.0, 1.6, 0.55)
		"Jinx":
			cooked_left = 2.8
			_mark_nearest(12.0, 0.9, 0.7)
		"Smudge":
			cooked_left = 3.2
			_mark_nearest(10.0, 0.7, 0.75)
		_:
			cooked_left = 4.0
	_announce(str(kit.e).to_upper())


func _use_shift() -> void:
	cd_shift = 7.5
	getaway_left = 1.25
	if hero_name == "Brute":
		brace_left = 2.4
		getaway_left = 0.35
	elif hero_name == "Hush":
		getaway_left = 1.6
		protect_left = max(protect_left, 0.7)
	elif hero_name == "Patch":
		heal(18.0)
		getaway_left = 1.35
	elif hero_name == "Jinx":
		_dash(16.0, 0.14)
	_announce(str(kit.shift).to_upper())


func _use_ult() -> void:
	ult_charge = 0.0
	ult_left = 7.0
	AudioDirector.play("ult")
	match hero_name:
		"Patch":
			_heal_allies(90.0, 14.0)
			heal(90.0)
		"Brute":
			_cone_damage(8.5, 78.0)
			brace_left = 2.0
		"Boiler", "Hex", "Static", "Jinx", "Smudge":
			_cone_damage(9.0, 72.0)
		"Hush":
			cooked_left = 7.0
			getaway_left = 2.2
		"Racket":
			cooked_left = 7.0
		_:
			pass
	if is_local_player and match_ref != null:
		match_ref.toast(str(kit.ult).to_upper())


func _cone_damage(reach: float, amount: float) -> void:
	if match_ref == null:
		return
	var origin := eye_position()
	var dir := aim_direction()
	for other in match_ref.fighters:
		if other == self or not other.alive:
			continue
		if other.team == team and not match_ref.free_for_all:
			continue
		var to: Vector3 = other.eye_position() - origin
		if to.length() > reach:
			continue
		if to.normalized().dot(dir) < 0.35:
			continue
		if not _clear_shot(other):
			continue
		if _bot_spares_walker(other):
			continue
		match_ref.resolve_hit(other, amount, self, false)


func _mark_nearest(amount := 12.0, slow_time := 0.0, slow_scale := 0.7) -> void:
	if match_ref == null:
		return
	var best: Node = null
	var best_d := 18.0
	for other in match_ref.fighters:
		if other == self or not other.alive:
			continue
		if other.team == team and not match_ref.free_for_all:
			continue
		var d: float = global_position.distance_to(other.global_position)
		if d < best_d and _clear_shot(other) and not _bot_spares_walker(other):
			best_d = d
			best = other
	if best != null:
		match_ref.resolve_hit(best, amount, self, false)
		if slow_time > 0.0 and best.has_method("apply_slow"):
			best.apply_slow(slow_time, slow_scale)


func _slow_cone(reach: float, duration: float, scale: float) -> void:
	if match_ref == null:
		return
	var origin := eye_position()
	var dir := aim_direction()
	for other in match_ref.fighters:
		if other == self or not other.alive:
			continue
		if other.team == team and not match_ref.free_for_all:
			continue
		var to: Vector3 = other.eye_position() - origin
		if to.length() > reach:
			continue
		if to.normalized().dot(dir) < 0.28:
			continue
		if not _clear_shot(other):
			continue
		if _bot_spares_walker(other):
			continue
		if other.has_method("apply_slow"):
			other.apply_slow(duration, scale)


func _heal_allies(amount: float, reach: float) -> void:
	if match_ref == null:
		return
	for other in match_ref.fighters:
		if not other.alive:
			continue
		if other.team != team and not match_ref.free_for_all:
			continue
		if global_position.distance_to(other.global_position) <= reach and other.has_method("heal"):
			other.heal(amount)


func _bot_spares_walker(other: Node) -> bool:
	if not is_bot or other == null or not other.is_local_player:
		return false
	if Game.mode != Game.Mode.TEAM or int(Settings.difficulty) > 1:
		return false
	return not other.want_fire


func _clear_shot(other: Node) -> bool:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(eye_position(), other.eye_position())
	query.collision_mask = 1 | 2 | 4
	query.exclude = [get_rid(), head_body.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider = hit.collider
	return collider != null and collider.has_meta("fighter") and collider.get_meta("fighter") == other


func _move(delta: float) -> void:
	var grounded := is_on_floor()
	if grounded:
		coyote_left = COYOTE
	var speed := WALK_SPEED
	if getaway_left > 0.0:
		speed *= 1.42
	if ult_left > 0.0 and hero_name == "Racket":
		speed *= 1.1
	if cooked_left > 0.0:
		speed *= 1.04
	if brace_left > 0.0:
		speed *= 0.72
	if slow_left > 0.0:
		speed *= slow_mult
	var basis_yaw := Basis(Vector3.UP, yaw)
	var direction := basis_yaw * Vector3(wish.x, 0.0, wish.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	if dash_left > 0.0:
		velocity.x = dash_velocity.x
		velocity.z = dash_velocity.z
	elif grounded:
		var target := direction * speed
		var accel := _ground_accel()
		if direction.length() < 0.05:
			accel = _ground_friction()
		# Strafe keeps most of the hero speed so circle-strafing stays usable.
		if abs(wish.x) > 0.2 and abs(wish.y) < 0.2:
			target *= 0.96
		velocity.x = move_toward(velocity.x, target.x, accel * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * delta)
	else:
		_air_move(delta, direction, speed)
	# Jump while coyote time remains, including the short window after leaving the floor.
	# The old branch only ran while grounded, so a late ledge jump never fired.
	if want_jump and coyote_left > 0.0:
		velocity.y = _jump_velocity()
		jump_buffer = 0.0
		coyote_left = 0.0
		_hose(Vector3(0.86, 1.22, 0.86))
		if is_local_player:
			AudioDirector.play("jump", randf_range(0.96, 1.05))
	elif not grounded:
		velocity.y -= GRAVITY * delta
	want_jump = false
	var before := global_position
	var intended := Vector3(velocity.x, 0.0, velocity.z)
	move_and_slide()
	_try_step(before, intended)
	if not was_on_floor and is_on_floor():
		if is_local_player:
			AudioDirector.play("land", randf_range(0.94, 1.06))
			_add_shake(0.045, 0.012)
		_hose(Vector3(1.2, 0.72, 1.2))
	was_on_floor = is_on_floor()
	if figure != null:
		figure.scale = hose


func _try_step(before: Vector3, intended: Vector3) -> void:
	if wish.length() < 0.1 or not is_on_floor():
		return
	# Step only when this tick stalled. Displacement, not a fixed meter threshold,
	# so 60 Hz and 120 Hz walk the same distance on open ground.
	var tick := 1.0 / float(maxi(Engine.physics_ticks_per_second, 1))
	var expected := Vector2(intended.x, intended.z).length() * tick
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	var want_speed := Vector2(intended.x, intended.z).length()
	var now_speed := Vector2(velocity.x, velocity.z).length()
	# A riser can let the body travel this tick and still kill the walk speed.
	# Displacement alone misses that hit, and the next ticks rebuild from a stop.
	var blocked := moved <= expected * 0.42 or (want_speed > 1.0 and now_speed < want_speed * 0.45)
	if expected < 0.006 or not blocked:
		return
	# Capsule-on-lip contacts report a tilted wall normal, so do not require a vertical face.
	var forward := intended
	if forward.length() < 0.05:
		var basis_yaw := Basis(Vector3.UP, yaw)
		forward = basis_yaw * Vector3(wish.x, 0.0, wish.y)
	if forward.length() < 0.05:
		return
	forward = forward.normalized()
	var saved := global_transform
	var saved_vel := velocity
	# The stair hit already ate this tick's walk. Keep the approach speed so the
	# climb does not drop to a stop and rebuild on every tread.
	var kept := Vector3(intended.x, saved_vel.y, intended.z)
	# Rise onto the tread by this tick's walk, not a fixed shove. If the lip
	# still blocks that short move, use the smallest reach that clears it.
	var walk := maxf(expected, 0.08)
	var reaches: Array[float] = [walk, 0.16, 0.22, 0.28, 0.34, 0.38]
	for height in [0.22, 0.34, 0.48]:
		for reach in reaches:
			if reach + 0.001 < walk:
				continue
			global_transform = saved
			if test_move(global_transform, Vector3(0.0, height, 0.0)):
				break
			global_position.y += height
			if test_move(global_transform, forward * reach):
				continue
			global_position += forward * reach
			var drop := Vector3(0.0, -(height + 0.06), 0.0)
			var hit := KinematicCollision3D.new()
			if test_move(global_transform, drop, hit):
				global_position += hit.get_travel()
			else:
				global_position += drop
			velocity = kept
			apply_floor_snap()
			if global_position.y >= saved.origin.y + 0.08 and _step_has_footing(forward):
				return
	global_transform = saved
	velocity = saved_vel


func _step_has_footing(forward: Vector3) -> bool:
	# A stair tread is deep enough to stand on. The side rail is only 0.1 m thick,
	# so a step that lands there has no floor just ahead or behind the capsule.
	var space := get_world_3d().direct_space_state
	for dist in [-0.18, 0.0, 0.18]:
		var from := global_position + forward * float(dist) + Vector3(0.0, 0.28, 0.0)
		var to := from + Vector3(0.0, -0.62, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.collision_mask = 1
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return false
		if absf(float(hit.position.y) - global_position.y) > 0.16:
			return false
	return true


func _keep_camera_under_ceiling() -> void:
	# The capsule is 1.38 m tall and the camera sits at 1.62 m, so a blocked
	# jump can put the view through a ceiling the body cannot enter.
	if not is_local_player or head_pivot == null or camera == null:
		return
	head_pivot.position.y = 1.62
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var from := global_position + Vector3(0.0, 0.4, 0.0)
	var to := global_position + Vector3(0.0, 1.62 + camera.near + 0.04, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return
	var ceiling: float = hit.position.y
	var limit: float = ceiling - camera.near - 0.01
	var allowed: float = limit - global_position.y
	if allowed < 1.62:
		head_pivot.position.y = maxf(allowed, 0.72)


func _spring_recoil(delta: float) -> void:
	if delta <= 0.0:
		return
	var prev_pitch := recoil_pitch
	var prev_yaw := recoil_yaw
	recoil_pitch_vel += (-RECOIL_SPRING * recoil_pitch - RECOIL_DAMP * recoil_pitch_vel) * delta
	recoil_yaw_vel += (-RECOIL_SPRING * recoil_yaw - RECOIL_DAMP * recoil_yaw_vel) * delta
	recoil_pitch += recoil_pitch_vel * delta
	recoil_yaw += recoil_yaw_vel * delta
	if abs(recoil_pitch) < deg_to_rad(0.02) and abs(recoil_pitch_vel) < deg_to_rad(0.8):
		recoil_pitch = 0.0
		recoil_pitch_vel = 0.0
	if abs(recoil_yaw) < deg_to_rad(0.02) and abs(recoil_yaw_vel) < deg_to_rad(0.8):
		recoil_yaw = 0.0
		recoil_yaw_vel = 0.0
	pitch = clamp(pitch + (recoil_pitch - prev_pitch), deg_to_rad(-85.0), deg_to_rad(85.0))
	yaw += recoil_yaw - prev_yaw


func _spring_inertia(delta: float, side_speed: float, forward_speed: float, look_now: Vector2) -> void:
	if delta <= 0.0:
		return
	delta = minf(delta, 0.05)
	var pace: float = max(WALK_SPEED, 0.1)
	var goal := Vector2(
		clampf(-look_now.x * 0.0024 - side_speed / pace * 0.022, -0.05, 0.05),
		clampf(look_now.y * 0.0020 + forward_speed / pace * 0.014, -0.04, 0.04)
	)
	gun_inertia_vel += ((goal - gun_inertia) * 46.0 - gun_inertia_vel * 12.0) * delta
	gun_inertia += gun_inertia_vel * delta
	gun_inertia.x = clampf(gun_inertia.x, -0.045, 0.045)
	gun_inertia.y = clampf(gun_inertia.y, -0.035, 0.035)


func _add_shake(pitch_kick: float, yaw_kick: float) -> void:
	if not is_local_player or not Settings.camera_shake:
		return
	shake_pitch_vel += pitch_kick
	shake_yaw_vel += yaw_kick


func _update_view_feel(delta: float) -> void:
	if camera == null or delta <= 0.0:
		return
	# A long render frame must not throw the view. Physics stays on the 60 Hz tick.
	delta = minf(delta, 0.05)
	if Settings.camera_shake:
		shake_pitch_vel += (-SHAKE_SPRING * shake_pitch - SHAKE_DAMP * shake_pitch_vel) * delta
		shake_yaw_vel += (-SHAKE_SPRING * shake_yaw - SHAKE_DAMP * shake_yaw_vel) * delta
		shake_pitch = clampf(shake_pitch + shake_pitch_vel * delta, -0.03, 0.03)
		shake_yaw = clampf(shake_yaw + shake_yaw_vel * delta, -0.02, 0.02)
	else:
		shake_pitch = 0.0
		shake_yaw = 0.0
		shake_pitch_vel = 0.0
		shake_yaw_vel = 0.0
	camera.rotation = Vector3(shake_pitch, shake_yaw, 0.0)
	var target := Settings.fov
	if Settings.fov_motion:
		target += gun_kick * 1.4
		if dash_left > 0.0 or getaway_left > 0.0:
			target += 5.0
		target = clampf(target, 70.0, 110.0)
		if fov_shown < 0.0:
			fov_shown = camera.fov
		fov_shown = lerpf(fov_shown, target, 1.0 - exp(-9.0 * delta))
		camera.fov = fov_shown
	else:
		fov_shown = Settings.fov
		camera.fov = Settings.fov


func _apply_look(delta: float) -> void:
	rotation.y = yaw
	if is_local_player:
		_keep_camera_under_ceiling()
	if head_pivot != null:
		head_pivot.rotation.x = pitch
	if view_gun != null:
		var planar := Vector2(velocity.x, velocity.z).length()
		var bob_amp := 0.028 if planar > 1.2 else 0.008
		var bob := sin(anim_time * (11.0 if planar > 1.2 else 2.4)) * bob_amp
		var sway_goal := Vector2(
			clampf(-look_delta.x * 0.012, -1.0, 1.0),
			clampf(look_delta.y * 0.01, -1.0, 1.0)
		)
		sway = sway.lerp(sway_goal, clamp(delta * 9.0, 0.0, 1.0))
		var look_now := look_delta
		look_delta = look_delta.lerp(Vector2.ZERO, clamp(delta * 8.0, 0.0, 1.0))
		var basis_yaw := Basis(Vector3.UP, yaw)
		var side_speed := velocity.dot(basis_yaw.x)
		var forward_speed := velocity.dot(-basis_yaw.z)
		var pace: float = max(WALK_SPEED, 0.1)
		var move_goal := Vector2(
			clampf(-side_speed / pace, -1.0, 1.0),
			clampf(forward_speed / pace, -1.0, 1.0)
		)
		if not is_on_floor():
			move_goal *= 1.15
		move_sway = move_sway.lerp(move_goal, clamp(delta * 8.5, 0.0, 1.0))
		_spring_inertia(delta, side_speed, forward_speed, look_now)
		var reload_t := 0.0
		if reloading > 0.0:
			reload_t = sin((1.0 - reloading / max(RELOAD_TIME, 0.01)) * PI)
		var reload_dip := reload_t * 0.22
		view_gun.position = Vector3(
			0.22 + sway.x * 0.045 + move_sway.x * 0.075 + gun_inertia.x,
			-0.18 - gun_kick * 0.035 - reload_dip + bob + sway.y * 0.03 - abs(move_sway.x) * 0.02 + move_sway.y * 0.018 + gun_inertia.y,
			-0.38 + gun_kick * 0.07 - move_sway.y * 0.03
		)
		view_gun.rotation_degrees = Vector3(
			4.0 + gun_kick * 11.0 + reload_t * 62.0 + sway.y * 6.0 + move_sway.y * 5.0 + gun_inertia.y * 40.0,
			18.0 + sway.x * 14.0 + move_sway.x * 11.0 + gun_inertia.x * 55.0,
			-4.0 + gun_kick * 3.2 + reload_t * 18.0 + sway.x * 8.0 + move_sway.x * 9.0
		)
		view_gun.scale = Vector3(hose.x, hose.y, hose.z)
		var drum := view_gun.get_node_or_null("Drum")
		if drum:
			drum.position = Vector3(0.0, -0.055 - reload_t * 0.16, -0.02)
			drum.rotation_degrees.z = reload_t * 80.0
		var hand_l := view_gun.get_node_or_null("HandL")
		if hand_l:
			hand_l.position = Vector3(-0.02, -0.055 - reload_t * 0.12, -0.12 + reload_t * 0.04)


func _combat() -> void:
	if want_reload and reloading <= 0.0 and ammo < MAG_SIZE:
		_begin_reload()
	want_reload = false
	# Firing cancels a reload only when a round is still chambered.
	if want_fire and reloading > 0.0 and ammo > 0:
		reloading = 0.0
	if ammo <= 0 and reloading <= 0.0:
		_begin_reload()
	if want_melee and melee_cd <= 0.0:
		_melee()
	want_melee = false
	if want_fire and fire_cd <= 0.0 and reloading <= 0.0 and ammo > 0:
		_fire()
	elif want_fire and ammo <= 0 and fire_cd <= 0.0 and is_local_player:
		AudioDirector.play("empty")
		fire_cd = 0.22


func _begin_reload() -> void:
	reloading = RELOAD_TIME * (0.72 if ult_left > 0.0 else 1.0)
	muzzle_left = 0.0
	_update_muzzle_flash()
	if is_local_player:
		AudioDirector.play("reload", randf_range(0.96, 1.04), -1.0)
	else:
		AudioDirector.play_at("reload", global_position, randf_range(0.95, 1.05))
	if match_ref != null:
		var eject := global_position + Vector3(0.0, 1.15, 0.0) + aim_direction() * 0.35
		if view_gun != null:
			eject = view_gun.to_global(Vector3(0.04, -0.02, -0.08))
		CombatFx.reload_fx(match_ref, eject, aim_direction())


func _fire() -> void:
	ammo -= 1
	var interval := FIRE_INTERVAL
	if ult_left > 0.0 and hero_name == "Racket":
		interval *= 0.72
	fire_cd = interval
	# Shot leaves along the current crosshair, then the kick moves the camera.
	if is_local_player:
		_apply_look(0.0)
	var origin := muzzle_origin()
	var base_dir := aim_direction()
	recoil = min(1.5, recoil + 0.32)
	gun_kick = min(1.6, gun_kick + 0.55)
	_add_shake(0.16, 0.045 if shot_index % 2 == 0 else -0.045)
	var kick_i := shot_index % RECOIL_PITCH.size()
	var kick_p := deg_to_rad(RECOIL_PITCH[kick_i])
	var kick_y := deg_to_rad(RECOIL_YAW[kick_i])
	if ult_left > 0.0:
		kick_p *= 0.55
		kick_y *= 0.55
	# The slice fire frame looks down the block. Full match climb walks the
	# camera into the sky and hides the street the shot is meant to show.
	if Game.mode == Game.Mode.SLICE:
		kick_p *= 0.38
		kick_y *= 0.45
	var pitched := pitch
	pitch = clamp(pitch + kick_p, deg_to_rad(-85.0), deg_to_rad(85.0))
	yaw += kick_y
	# Store only the kick the camera actually took. A clamped shot used to
	# recover the full pattern and pull the aim below where the player looked.
	recoil_pitch += pitch - pitched
	recoil_yaw += kick_y
	shot_index += 1
	shot_reset = 0.28
	if is_local_player:
		_apply_look(0.0)
	var spread := float(kit.spread)
	if shot_index <= 1:
		spread *= 0.55
	if ult_left > 0.0:
		spread *= 0.35
	elif cooked_left > 0.0:
		spread *= 0.62
	if wish.length() > 0.2:
		spread += 0.008
	if not is_on_floor():
		spread += 0.014
	spread += min(0.018, float(shot_index) * 0.0011)
	var ricochets := 0
	if hero_name == "Racket" and cooked_left > 0.0:
		ricochets = 3
	if hero_name == "Racket" and ult_left > 0.0:
		ricochets = 4
	var pellets := int(kit.pellets)
	var reach := float(kit.range)
	var damage := BODY_DAMAGE
	if cooked_left > 0.0 and hero_name == "Racket":
		damage *= 1.12
	if is_bot:
		damage *= _bot_damage_scale()
	var falloff_start := float(kit.get("falloff_start", 999.0))
	var falloff_end := float(kit.get("falloff_end", 999.0))
	var falloff_min := float(kit.get("falloff_min", 1.0))
	var space := get_world_3d().direct_space_state
	var any_head := false
	var any_hit := false
	for _i in pellets:
		var dir := _spread_direction(base_dir, spread)
		# Clients show the tracer, but the host owns damage.
		var apply := Game.mode != Game.Mode.CLIENT
		var result := Shot.trace(space, origin, dir, self, match_ref, damage, HEAD_MULT, reach, ricochets, apply, falloff_start, falloff_end, falloff_min)
		_spawn_tracer(origin, result.point)
		_present_shot(result)
		if result.victim != null and bool(result.get("applied", false)):
			any_hit = true
			any_head = any_head or result.headshot
	if any_hit and is_local_player and match_ref != null:
		match_ref.note_hit(any_head)
	if match_ref != null and match_ref.has_method("request_shot") and (Game.mode == Game.Mode.HOST or Game.mode == Game.Mode.CLIENT):
		match_ref.request_shot(origin, base_dir, ricochets)
	muzzle_left = 0.16
	_update_muzzle_flash()
	if view_gun != null:
		var flash := view_gun.get_node_or_null("Muzzle")
		if flash:
			flash.rotation_degrees.z = randf() * 180.0
	var barrel := origin + base_dir * 0.42
	if view_gun != null:
		barrel = view_gun.to_global(Vector3(0.0, 0.02, -0.52))
	elif figure != null:
		barrel = eye_position() + base_dir * 0.55
	if match_ref != null:
		CombatFx.muzzle_flash(match_ref, barrel, base_dir, str(kit.gun), is_local_player)
	AudioDirector.play_weapon(str(kit.gun), global_position, is_local_player)


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	if match_ref == null:
		return
	var tracer = TracerScript.new()
	match_ref.add_child(tracer)
	tracer.setup_tracer(from + (to - from).normalized() * 0.4, to)


func _clear_muzzle_backing() -> void:
	# muzzle.jpg is a light burst on an opaque black plate. Drawn with no depth test,
	# that plate covers the target on a successful shot.
	if view_gun == null:
		return
	var flash := view_gun.get_node_or_null("Muzzle") as Sprite3D
	if flash == null or flash.texture == null:
		return
	var image := flash.texture.get_image()
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			var ink := maxf(color.r, maxf(color.g, color.b))
			# muzzle.png already stores a clear corner. Its leftover RGB is bright,
			# so punching by ink alone would paint that corner back over the target.
			if color.a <= 0.05 or ink <= 0.08:
				color.a = 0.0
			else:
				color.a = minf(color.a, clampf((ink - 0.08) / 0.22, 0.0, 1.0))
			image.set_pixel(x, y, color)
	flash.texture = ImageTexture.create_from_image(image)


func _ink_splat(point: Vector3, normal: Vector3, hit: bool, victim: Node = null, collider: Object = null) -> void:
	if not hit or match_ref == null:
		return
	# A character hit already has a HUD marker. A world mark on the body reads as a square over the target.
	if victim != null:
		return
	# A mark on the local body sits on the camera and covers the view.
	if match_ref.local_player != null and point.distance_to(match_ref.local_player.eye_position()) < 1.3:
		return
	preload("res://scripts/combat/impact_fx.gd").spawn(match_ref, point, normal, collider)


func _present_shot(result: Dictionary) -> void:
	if match_ref == null:
		return
	if result.segments.size() > 1:
		for i in range(result.segments.size() - 1):
			var bounce: Vector3 = result.segments[i][1]
			CombatFx.world_impact(match_ref, bounce, Vector3.UP)
			AudioDirector.play_at("ricochet", bounce, randf_range(0.92, 1.12))
	if not result.hit:
		return
	var local: Node = match_ref.local_player if match_ref != null else null
	# A character hit already has a HUD marker. The chest ink quad sits on
	# the body and covers the target the next shot needs to see.
	if result.victim == null:
		_ink_splat(result.point, result.normal, result.hit, result.victim, result.get("collider"))
		CombatFx.world_impact(match_ref, result.point, result.normal)
		AudioDirector.play_at("impact", result.point, randf_range(0.92, 1.1), -2.0)


func _melee() -> void:
	melee_cd = 0.65
	var origin := muzzle_origin()
	var dir := aim_direction()
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid(), head_body.get_rid()]
	var from := origin
	var left := 2.4
	AudioDirector.play_at("melee", origin + dir, randf_range(0.94, 1.06))
	while left > 0.05:
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * left)
		query.collision_mask = 1 | 2 | 4
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return
		var collider = hit.collider
		var point: Vector3 = hit.position
		var step := from.distance_to(point)
		if collider != null and collider.has_meta("fighter"):
			var victim = collider.get_meta("fighter")
			var same_team: bool = victim != null and victim.team == team and match_ref != null and not match_ref.free_for_all
			if victim == null or victim == self or not victim.alive or same_team:
				exclude.append(collider.get_rid())
				if victim != null and victim.get("head_body") != null:
					exclude.append(victim.head_body.get_rid())
				left -= step
				from = point + dir * 0.03
				continue
			if _bot_spares_walker(victim):
				return
			if match_ref != null:
				CombatFx.ink_hit(match_ref, hit.position, hit.normal, collider.has_meta("headshot"), match_ref.local_player)
			var landed: bool = match_ref.resolve_hit(victim, 42.0, self, collider.has_meta("headshot"))
			if landed and is_local_player:
				match_ref.note_hit(collider.has_meta("headshot"))
			return
		if match_ref != null:
			CombatFx.world_impact(match_ref, hit.position, hit.normal)
			AudioDirector.play_at("impact", hit.position, 0.9, -3.0)
		return


func _ignored_walk_chip(attacker: Node) -> bool:
	# Normal 6v6 should not chip a player who is only walking and not shooting.
	if not is_local_player or attacker == null or not bool(attacker.get("is_bot")):
		return false
	if Game.mode != Game.Mode.TEAM or Settings.difficulty > 1:
		return false
	return not want_fire


func apply_damage(amount: float, attacker: Node, headshot: bool) -> bool:
	if not alive or protect_left > 0.0:
		return false
	if attacker != null and attacker.team == team and attacker != self and not match_ref.free_for_all:
		return false
	if _ignored_walk_chip(attacker):
		return false
	if brace_left > 0.0:
		amount *= 0.5
	if dash_resist > 0.0:
		amount *= 0.82
	health = max(0.0, health - amount)
	last_attacker = attacker
	flinch = 0.12
	_hose(Vector3(1.16, 0.8, 1.16))
	combat_left = OUT_OF_COMBAT
	if attacker != null and attacker.has_method("add_ult"):
		attacker.add_ult(amount * 0.2)
	if is_local_player:
		if attacker != null:
			match_ref.note_hurt(attacker.global_position)
		else:
			match_ref.note_hurt()
	if health <= 0.0:
		_die(attacker, headshot)
	else:
		AudioDirector.play_at("headshot" if headshot else "hit", global_position, randf_range(0.95, 1.08))
	return true


func add_ult(amount: float) -> void:
	if ult_left > 0.0:
		return
	ult_charge = min(100.0, ult_charge + amount)


func heal(amount: float) -> void:
	if not alive:
		return
	health = min(MAX_HEALTH, health + amount)


func apply_slow(duration: float, scale: float) -> void:
	if not alive or protect_left > 0.0:
		return
	slow_left = max(slow_left, duration)
	slow_mult = min(slow_mult, clampf(scale, 0.35, 1.0))


func _bot_damage_scale() -> float:
	match int(Settings.difficulty):
		0:
			return 0.68
		1:
			return 0.8
		_:
			return 1.0


func _spread_direction(base_dir: Vector3, spread: float) -> Vector3:
	if spread <= 0.0:
		return base_dir
	var axis := base_dir.normalized()
	var helper := Vector3.UP if abs(axis.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var right := axis.cross(helper).normalized()
	var up := right.cross(axis).normalized()
	var angle := randf() * TAU
	var radius := sqrt(randf()) * spread
	return (axis + right * cos(angle) * radius + up * sin(angle) * radius).normalized()


func _die(killer: Node, headshot: bool) -> void:
	alive = false
	deaths += 1
	health = 0.0
	velocity = Vector3.ZERO
	collision_layer = 0
	head_body.collision_layer = 0
	var plate := get_node_or_null("Nameplate")
	if plate:
		plate.visible = false
	if view_gun != null:
		view_gun.visible = false
	if killer != null and killer.has_method("add_ult"):
		killer.kills += 1
		killer.add_ult(16.0)
	AudioDirector.play_at("elim", global_position)
	if killer != null and killer.get("is_local_player") == true:
		AudioDirector.play("elim", randf_range(0.98, 1.04), -1.5)
	_elimination_burst()
	if match_ref != null:
		CombatFx.elimination(match_ref, global_position)
	_spawn_ragdoll(killer)
	if figure != null:
		figure.visible = false
	match_ref.on_elimination(self, killer, headshot)


func _spawn_ragdoll(killer: Node) -> void:
	if match_ref == null or figure == null:
		return
	figure.visible = true
	var kick := Vector3(0, 2.6, 0)
	if killer != null:
		kick += (global_position - killer.global_position).normalized() * 3.4
	BodyFall.spawn(match_ref, figure, kick)


func _elimination_burst() -> void:
	if match_ref == null:
		return
	for i in 8:
		var blot := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.65, 0.65)
		blot.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = load("res://assets/fx/ink_splash.png")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.18
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		blot.material_override = mat
		match_ref.add_child(blot)
		blot.global_position = global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.4, 1.6), randf_range(-0.4, 0.4))
		var tween := match_ref.create_tween()
		tween.tween_property(blot, "scale", Vector3(1.5, 1.5, 1.5), 0.16)
		tween.tween_property(blot, "scale", Vector3(0.05, 0.05, 0.05), 0.4)
		tween.tween_callback(blot.queue_free)



func respawn_at(at: Vector3, face_yaw: float) -> void:
	global_position = at
	yaw = face_yaw
	pitch = 0.0
	velocity = Vector3.ZERO
	health = MAX_HEALTH
	ammo = MAG_SIZE
	alive = true
	reloading = 0.0
	cooked_left = 0.0
	getaway_left = 0.0
	ult_left = 0.0
	brace_left = 0.0
	slow_left = 0.0
	slow_mult = 1.0
	combat_left = 0.0
	dash_resist = 0.0
	recoil_pitch = 0.0
	recoil_yaw = 0.0
	recoil_pitch_vel = 0.0
	recoil_yaw_vel = 0.0
	shake_pitch = 0.0
	shake_yaw = 0.0
	shake_pitch_vel = 0.0
	shake_yaw_vel = 0.0
	gun_inertia = Vector2.ZERO
	gun_inertia_vel = Vector2.ZERO
	protect_left = RESPAWN_PROTECT
	shot_index = 0
	reloading = 0.0
	collision_layer = 2
	head_body.collision_layer = 4
	hose = Vector3.ONE
	hose_target = Vector3.ONE
	gun_kick = 0.0
	sway = Vector2.ZERO
	move_sway = Vector2.ZERO
	gun_inertia = Vector2.ZERO
	gun_inertia_vel = Vector2.ZERO
	if figure != null:
		figure.scale = Vector3.ONE
		figure.visible = not is_local_player
	var plate := get_node_or_null("Nameplate")
	if plate:
		plate.visible = true
	if view_gun != null:
		view_gun.visible = true
	if camera != null:
		camera.current = true
	_apply_look(0.016)


func _air_move(delta: float, direction: Vector3, speed: float) -> void:
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	if direction.length() < 0.05:
		planar = planar.move_toward(Vector3.ZERO, _air_drag() * delta)
	else:
		var wish_dir := direction.normalized()
		var along_speed := planar.dot(wish_dir)
		var add := speed - along_speed
		if add > 0.0:
			planar += wish_dir * min(add, _air_accel() * delta)
		# Bleed sideways speed so a jump can be steered without a ground snap.
		var along := wish_dir * planar.dot(wish_dir)
		var side := planar - along
		side = side.move_toward(Vector3.ZERO, _air_steer() * delta)
		planar = along + side
		var cap: float = max(speed, Vector2(velocity.x, velocity.z).length())
		if planar.length() > cap:
			planar = planar.normalized() * cap
	velocity.x = planar.x
	velocity.z = planar.z


func _ground_accel() -> float:
	match hero_name:
		"Brute":
			return GROUND_ACCEL * 0.72
		"Boiler":
			return GROUND_ACCEL * 0.78
		"Hush":
			return GROUND_ACCEL * 1.18
		"Smudge":
			return GROUND_ACCEL * 1.08
		"Jinx":
			return GROUND_ACCEL * 1.1
		"Patch":
			return GROUND_ACCEL * 0.94
		"Hex":
			return GROUND_ACCEL * 0.9
		"Static":
			return GROUND_ACCEL * 1.04
		_:
			return GROUND_ACCEL


func _air_accel() -> float:
	match hero_name:
		"Hush":
			return AIR_ACCEL * 1.28
		"Jinx":
			return AIR_ACCEL * 1.22
		"Smudge":
			return AIR_ACCEL * 1.1
		"Brute":
			return AIR_ACCEL * 0.62
		"Boiler":
			return AIR_ACCEL * 0.7
		"Hex":
			return AIR_ACCEL * 0.86
		_:
			return AIR_ACCEL


func _air_steer() -> float:
	match hero_name:
		"Hush", "Jinx":
			return AIR_STEER * 1.3
		"Smudge":
			return AIR_STEER * 1.12
		"Brute":
			return AIR_STEER * 0.55
		"Boiler":
			return AIR_STEER * 0.65
		_:
			return AIR_STEER


func _air_drag() -> float:
	match hero_name:
		"Brute", "Boiler":
			return AIR_DRAG * 1.35
		"Hush", "Jinx":
			return AIR_DRAG * 0.72
		"Smudge":
			return AIR_DRAG * 0.8
		_:
			return AIR_DRAG


func _jump_velocity() -> float:
	match hero_name:
		"Brute":
			return JUMP_VELOCITY * 0.86
		"Boiler":
			return JUMP_VELOCITY * 0.9
		"Hush":
			return JUMP_VELOCITY * 1.1
		"Jinx":
			return JUMP_VELOCITY * 1.08
		"Smudge":
			return JUMP_VELOCITY * 1.04
		_:
			return JUMP_VELOCITY


func _ground_friction() -> float:
	match hero_name:
		"Brute":
			return GROUND_FRICTION * 1.2
		"Boiler":
			return GROUND_FRICTION * 1.12
		"Smudge":
			return GROUND_FRICTION * 0.72
		"Hush":
			return GROUND_FRICTION * 1.06
		_:
			return GROUND_FRICTION


func _hose(amount: Vector3) -> void:
	hose = amount
	hose_target = amount
	if figure != null:
		figure.scale = amount
	# Collision stays on the capsule. Only the drawn body stretches.


func _animate_presentation(delta: float) -> void:
	anim_time += delta
	if not is_local_player:
		muzzle_left = max(0.0, muzzle_left - delta)
	var planar := Vector2(velocity.x, velocity.z).length()
	FigureBuilder.animate_figure(figure, planar, anim_time, muzzle_left > 0.0, getaway_left > 0.0)
	if figure != null:
		var bob := sin(anim_time * 9.0) * clampf(planar / 8.0, 0.0, 1.0) * 0.04
		figure.position.y = bob
		var hair := figure.find_child("Head", true, false)
		if hair:
			hair.rotation.z = sin(anim_time * 7.5) * 0.05 * clampf(planar / 6.0, 0.0, 1.0)
	if figure != null and flinch > 0.0:
		figure.rotation.z = sin(flinch * 40.0) * 0.08
	elif figure != null:
		figure.rotation.z = 0.0
	_update_muzzle_flash()


func _update_muzzle_flash() -> void:
	if view_gun == null:
		return
	var flash := view_gun.get_node_or_null("Muzzle")
	if flash == null:
		return
	# Reload tips the barrel into the camera. Never leave a flash card on screen.
	var show := muzzle_left > 0.0 and reloading <= 0.0 and alive
	flash.visible = show
	if flash is Sprite3D:
		var sprite := flash as Sprite3D
		var tint := sprite.modulate
		tint.a = 1.0 if show else 0.0
		sprite.modulate = tint


func _footsteps(delta: float) -> void:
	if not is_on_floor() or not alive:
		return
	var planar := Vector2(velocity.x, velocity.z).length()
	if planar < 1.2:
		return
	step_timer -= delta
	if step_timer <= 0.0:
		step_timer = 0.32 if getaway_left <= 0.0 else 0.22
		AudioDirector.play_footstep(global_position, is_local_player)
