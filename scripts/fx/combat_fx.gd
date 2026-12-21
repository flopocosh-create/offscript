extends RefCounted

## Short-lived combat presentation. Gameplay still owns damage.
## Body splats stay on the chest so the head and limbs remain readable.

const MAX_LIVE := 80

static var live := 0
static var _cache: Dictionary = {}


static func texture(path: String) -> Texture2D:
	if not _cache.has(path) or _cache[path] == null:
		_cache[path] = load(path)
	return _cache[path]


static func muzzle_flash(host: Node, at: Vector3, dir: Vector3, gun_name: String, local_view: bool) -> void:
	if host == null or not host.is_inside_tree():
		return
	if live >= MAX_LIVE:
		return
	live += 1
	var size := 0.38
	var energy := 3.4
	match gun_name:
		"scatter":
			size = 0.54
			energy = 4.4
		"needle":
			size = 0.3
			energy = 2.8
		"sprayer":
			size = 0.32
			energy = 2.9
	if local_view:
		size *= 0.34
		energy *= 0.7
	# The slice fire frame looks up the street. A full local burst sits on the
	# stand-ins and the lane, so the slice keeps a smaller flash at the barrel.
	var slice_flash := local_view and Game.mode == Game.Mode.SLICE
	if slice_flash:
		size *= 0.46
		energy *= 0.62
	var root := Node3D.new()
	root.name = "MuzzleFlash"
	host.add_child(root)
	root.global_position = at
	var shot_dir := dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var up := Vector3.UP if abs(shot_dir.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	root.look_at(at + shot_dir, up)
	_sprite(root, texture("res://assets/fx/muzzle.png"), size, Color(1.0, 0.94, 0.7, 1.0), randf() * 180.0, local_view)
	_sprite(root, texture("res://assets/fx/muzzle.png"), size * 0.7, Color(1.0, 0.82, 0.42, 0.95), randf() * 180.0 + 40.0, local_view)
	_sprite(root, texture("res://assets/fx/muzzle_core.png"), size * 0.46, Color(1.0, 0.98, 0.88, 1.0), randf() * 90.0, local_view)
	var smoke := Sprite3D.new()
	smoke.texture = texture("res://assets/fx/smoke.png")
	smoke.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	smoke.pixel_size = (size * 1.05) / 128.0
	smoke.modulate = Color(0.42, 0.4, 0.36, 0.62)
	smoke.shaded = false
	smoke.transparent = true
	smoke.no_depth_test = local_view
	root.add_child(smoke)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.84, 0.48)
	light.light_energy = energy
	light.omni_range = 4.6 if gun_name != "scatter" else 5.6
	light.shadow_enabled = false
	root.add_child(light)
	_casing(host, at, shot_dir)
	var tween := host.create_tween()
	var burst := 1.06 if slice_flash else 1.22
	tween.tween_property(root, "scale", Vector3(burst, burst, burst), 0.05)
	tween.parallel().tween_property(light, "light_energy", 0.0, 0.14)
	tween.parallel().tween_property(smoke, "modulate:a", 0.0, 0.24)
	tween.parallel().tween_property(smoke, "position", Vector3(0.0, 0.1, 0.05), 0.24)
	tween.tween_interval(0.1)
	tween.tween_callback(func() -> void:
		live = maxi(0, live - 1)
		if is_instance_valid(root):
			root.queue_free()
	)


static func ink_hit(host: Node, point: Vector3, normal: Vector3, headshot: bool, local_player: Node) -> void:
	if host == null or not host.is_inside_tree():
		return
	if local_player != null and local_player.has_method("eye_position"):
		if point.distance_to(local_player.eye_position()) < 1.3:
			return
	if live >= MAX_LIVE:
		return
	var n := normal.normalized() if normal.length() > 0.1 else Vector3.UP
	# Chest-sized up close. Grow with distance so an 8 m hit still reads as ink.
	var origin := point + n * 0.18
	var dist := 3.4
	if local_player != null and local_player.has_method("eye_position"):
		dist = origin.distance_to(local_player.eye_position())
	if not headshot:
		origin.y -= 0.16 if dist > 5.5 else 0.08
	var reach := clampf(dist / 3.6, 1.0, 2.25)
	var size := (0.5 if headshot else 0.42) * reach
	_ink_mark(host, origin, n, size, 0.9, "res://assets/fx/ink_splat.png")
	_flash(host, origin, 0.14 if headshot else 0.11, Color(1.0, 0.93, 0.62, 0.8), 0.12)
	var flecks := 8 if headshot else 6
	for i in flecks:
		var spray := (n + Vector3(randf_range(-1.0, 1.0), randf_range(-0.15, 1.0), randf_range(-1.0, 1.0))).normalized()
		_fleck(host, origin, spray, (0.11 if headshot else 0.09) * reach, 0.42)
	_burst(host, origin, n, texture("res://assets/fx/ink_drop.png"), 12 if headshot else 9, Color(0.05, 0.05, 0.06, 0.95), 2.4, 0.4)


static func world_impact(host: Node, point: Vector3, normal: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	if live >= MAX_LIVE:
		return
	var n := normal.normalized() if normal.length() > 0.1 else Vector3.UP
	_ink_mark(host, point + n * 0.03, n, 0.72, 0.85, "res://assets/fx/ink_splat.png")
	_flash(host, point + n * 0.05, 0.12, Color(1.0, 0.9, 0.65, 0.7), 0.1)
	for i in 8:
		var spray := (n + Vector3(randf_range(-0.9, 0.9), randf_range(-0.3, 0.9), randf_range(-0.9, 0.9))).normalized()
		_fleck(host, point + n * 0.04, spray, 0.11, 0.36)
	_burst(host, point + n * 0.03, n, texture("res://assets/fx/ink_drop.png"), 10, Color(0.06, 0.06, 0.07, 0.94), 2.0, 0.36)


static func reload_fx(host: Node, at: Vector3, dir: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	if live >= MAX_LIVE:
		return
	var shot_dir := dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var right := shot_dir.cross(Vector3.UP)
	if right.length() < 0.1:
		right = Vector3.RIGHT
	right = right.normalized()
	_falling_prop(host, at + right * 0.08 + Vector3(0.0, -0.02, 0.0), texture("res://assets/fx/mag.png"), 0.16, right * 0.35 + Vector3(0.0, -0.7, 0.0), 0.7)
	_falling_prop(host, at + right * 0.16 + Vector3(0.0, 0.05, 0.0), texture("res://assets/fx/casing.png"), 0.09, right * 1.3 + Vector3(0.0, 0.7, 0.0), 0.5)
	_flash(host, at, 0.12, Color(1.0, 0.9, 0.62, 0.8), 0.1)


static func elimination(host: Node, at: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	live += 1
	var origin := at + Vector3(0.0, 1.0, 0.0)
	_flash(host, origin, 0.5, Color(1.0, 0.88, 0.5, 1.0), 0.34)
	_ring(host, origin, 0.46, 0.36)
	_billboard(host, origin, texture("res://assets/fx/muzzle_core.png"), 0.42, 0.3)
	_burst(host, origin, Vector3.UP, texture("res://assets/fx/ink_drop.png"), 20, Color(0.05, 0.05, 0.06, 0.96), 3.4, 0.58)
	_burst(host, origin, Vector3.UP, texture("res://assets/fx/smoke.png"), 10, Color(0.22, 0.2, 0.18, 0.8), 1.7, 0.62)
	for i in 12:
		var spray := Vector3(randf_range(-1.0, 1.0), randf_range(0.3, 1.25), randf_range(-1.0, 1.0)).normalized()
		_fleck(host, origin, spray, 0.14, 0.52)
	# Ground blot stays small so nearby fighters remain readable.
	_billboard(host, at + Vector3(0.0, 0.05, 0.0), texture("res://assets/fx/ink_splash.png"), 0.64, 0.9)
	var light := OmniLight3D.new()
	light.light_color = Color(0.95, 0.82, 0.5)
	light.light_energy = 2.8
	light.omni_range = 4.0
	light.shadow_enabled = false
	host.add_child(light)
	light.global_position = origin
	var tween := host.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.32)
	tween.tween_callback(func() -> void:
		live = maxi(0, live - 1)
		if is_instance_valid(light):
			light.queue_free()
	)


static func _ink_mark(host: Node, at: Vector3, normal: Vector3, size: float, life: float, path: String = "res://assets/fx/ink_hit.png") -> void:
	var tex := texture(path)
	if tex == null:
		return
	var mark := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	mark.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.albedo_color = Color(1, 1, 1, 0.96)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mark.material_override = mat
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mark)
	mark.global_position = at
	var n := normal.normalized() if normal.length() > 0.1 else Vector3.FORWARD
	var up := Vector3.UP if abs(n.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	mark.look_at(at - n, up)
	mark.rotate_object_local(Vector3.BACK, randf() * TAU)
	var tween := host.create_tween()
	tween.tween_interval(life * 0.45)
	tween.tween_property(mat, "albedo_color:a", 0.0, life * 0.55)
	tween.tween_callback(mark.queue_free)


static func _sprite(parent: Node3D, tex: Texture2D, size: float, color: Color, roll: float, on_top: bool = false) -> void:
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.modulate = color
	sprite.shaded = false
	sprite.no_depth_test = on_top
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sprite.transparent = true
	sprite.rotation_degrees.z = roll
	parent.add_child(sprite)


static func _flash(host: Node, at: Vector3, size: float, color: Color, life: float) -> void:
	var tex := texture("res://assets/fx/hit_spark.png")
	if tex == null:
		return
	live += 1
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.modulate = color
	sprite.shaded = false
	sprite.transparent = true
	sprite.no_depth_test = true
	host.add_child(sprite)
	sprite.global_position = at
	var tween := host.create_tween()
	tween.tween_property(sprite, "scale", Vector3(1.35, 1.35, 1.35), life * 0.3)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, life)
	tween.tween_callback(func() -> void:
		live = maxi(0, live - 1)
		if is_instance_valid(sprite):
			sprite.queue_free()
	)


static func _ring(host: Node, at: Vector3, size: float, life: float) -> void:
	var tex := texture("res://assets/fx/hit_ring.png")
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.modulate = Color(1.0, 0.9, 0.58, 0.95)
	sprite.shaded = false
	sprite.transparent = true
	sprite.no_depth_test = true
	host.add_child(sprite)
	sprite.global_position = at
	var tween := host.create_tween()
	tween.tween_property(sprite, "scale", Vector3(1.55, 1.55, 1.55), life)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, life)
	tween.tween_callback(sprite.queue_free)


static func _fleck(host: Node, at: Vector3, dir: Vector3, size: float, life: float) -> void:
	var tex := texture("res://assets/fx/ink_drop.png")
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.modulate = Color(0.1, 0.1, 0.11, 0.95)
	sprite.shaded = false
	sprite.transparent = true
	sprite.no_depth_test = true
	host.add_child(sprite)
	sprite.global_position = at
	var dest := at + dir * randf_range(0.18, 0.38)
	var tween := host.create_tween()
	tween.tween_property(sprite, "global_position", dest, life)
	tween.parallel().tween_property(sprite, "modulate:a", 0.15, life)
	tween.tween_callback(sprite.queue_free)


static func _casing(host: Node, at: Vector3, dir: Vector3) -> void:
	var right := dir.cross(Vector3.UP)
	if right.length() < 0.1:
		right = Vector3.RIGHT
	right = right.normalized()
	_falling_prop(host, at + right * 0.08, texture("res://assets/fx/casing.png"), 0.07, right * 1.2 + Vector3(0.0, 0.85, 0.0), 0.42)


static func _falling_prop(host: Node, at: Vector3, tex: Texture2D, size: float, vel: Vector3, life: float) -> void:
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.shaded = false
	sprite.transparent = true
	sprite.no_depth_test = true
	sprite.modulate = Color(1, 1, 1, 1)
	host.add_child(sprite)
	sprite.global_position = at
	var dest := at + vel * life + Vector3(0.0, -1.8 * life * life, 0.0)
	var tween := host.create_tween()
	tween.tween_property(sprite, "global_position", dest, life)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, life).set_delay(life * 0.45)
	tween.tween_callback(sprite.queue_free)


static func _billboard(host: Node, at: Vector3, tex: Texture2D, size: float, life: float) -> void:
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.shaded = false
	sprite.transparent = true
	sprite.modulate = Color(1, 1, 1, 0.92)
	host.add_child(sprite)
	sprite.global_position = at
	var tween := host.create_tween()
	tween.tween_interval(life * 0.35)
	tween.tween_property(sprite, "modulate:a", 0.0, life * 0.65)
	tween.tween_callback(sprite.queue_free)


static func _burst(host: Node, at: Vector3, normal: Vector3, tex: Texture2D, count: int, color: Color, speed: float, life: float) -> void:
	if tex == null or live >= MAX_LIVE:
		return
	live += 1
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.amount = count
	particles.lifetime = life
	particles.direction = normal
	particles.spread = 58.0
	particles.initial_velocity_min = speed * 0.45
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0.0, -8.0, 0.0)
	particles.scale_amount_min = 0.05
	particles.scale_amount_max = 0.1
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	particles.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	particles.material_override = mat
	host.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	var tween := host.create_tween()
	tween.tween_interval(life + 0.12)
	tween.tween_callback(func() -> void:
		live = maxi(0, live - 1)
		if is_instance_valid(particles):
			particles.queue_free()
	)
