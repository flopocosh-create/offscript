extends RefCounted

const Heroes := preload("res://scripts/combat/heroes.gd")
const UiKit := preload("res://scripts/ui/ui_kit.gd")
const FigureBuilder := preload("res://scripts/art/figure_builder.gd")

const CATEGORIES := [
	["TANK", ["Brute", "Boiler", "Static"]],
	["DAMAGE", ["Racket", "Smudge", "Hush", "Jinx", "Hex"]],
	["SUPPORT", ["Patch"]],
]

const ROSTER := ["Brute", "Boiler", "Smudge", "Racket", "Hush", "Jinx", "Patch", "Hex", "Static"]

const ABILITY_COPY := {
	"Sidestep": "A short dash that clears the line of fire.",
	"Cooked Books": "The next shots hit harder for a few seconds.",
	"Getaway": "A burst of speed to leave the argument.",
	"Business Expense": "A wide finishing burst once the reel is charged.",
	"Shoulder": "Charges forward and hits everyone in the path.",
	"Barricade": "Plants a brief guard and soaks the next hits.",
	"Brace": "Digs in, slows down, and takes less punishment.",
	"Final Notice": "A close, heavy blast that ends the conversation.",
	"Vent": "A steam cone that burns whoever stands in front.",
	"Overpressure": "Boiler hits harder and braces through the heat.",
	"Stoke": "A short rush that keeps the furnace moving.",
	"Meltdown": "The boiler lets go in a wide, scalding blast.",
	"Smear": "Slips sideways and leaves a streak of ink.",
	"Blot": "Marks a target and makes the next hits land heavier.",
	"Slip": "A quick slide out of the shot.",
	"Blackout": "Ink floods the lane in a finishing sweep.",
	"Fade": "A silent step that breaks the sightline.",
	"Mark": "Tags the nearest foe and sharpens the next shots.",
	"Vanish": "Slips from view for a heartbeat and moves faster.",
	"Dead Air": "The quiet stretch where every shot hits harder.",
	"Hex Hop": "Hops to a marked foe and leaves a sting.",
	"Jinxed": "Curses the nearest target so the next hits bite.",
	"Swap Step": "Trades footing and slips out of the line.",
	"Curtain Call": "A last bow that sweeps the stage.",
	"Mend": "Stitches the caster and closes a wound.",
	"Triage": "A reel of care that mends nearby allies.",
	"Rush": "A short run to reach whoever needs the stitch.",
	"Second Take": "Calls the cast back and restores a large share of health.",
	"Glyph": "A short cone of edited damage in front of Hex.",
	"Bind": "Marks a foe and holds the next exchange against them.",
	"Rewrite": "Steps aside and changes who is standing where.",
	"Red Pen": "A finishing stroke across everyone in reach.",
	"Ping": "Tags the nearest foe so the shot can find them.",
	"Jam": "Static bursts forward and scrambles the lane.",
	"Hop Channel": "Cuts to another channel and slips the hit.",
	"Sign Off": "The broadcast ends in a wide, final pulse.",
}


static func category_for(hero_name: String) -> String:
	for pair in CATEGORIES:
		if hero_name in pair[1]:
			return str(pair[0])
	return "DAMAGE"


static func heroes_in(category: String) -> Array:
	for pair in CATEGORIES:
		if str(pair[0]) == category:
			return pair[1]
	return CATEGORIES[1][1]


static func present(menu: Control) -> void:
	var category: String = menu.hero_category
	if category == "":
		category = category_for(Game.hero)
		menu.hero_category = category
	if Game.hero not in heroes_in(category):
		Game.hero = str(heroes_in(category)[0])

	var wash := ColorRect.new()
	wash.color = Color(0.04, 0.025, 0.015, 0.42)
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(wash)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.clip_contents = true
	root.add_theme_constant_override("margin_left", 24)
	root.add_theme_constant_override("margin_right", 28)
	root.add_theme_constant_override("margin_top", 26)
	root.add_theme_constant_override("margin_bottom", 34)
	menu.add_child(root)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	root.add_child(column)

	column.add_child(_header(menu))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)

	body.add_child(_roles(menu, category))
	body.add_child(_preview(Game.hero))
	body.add_child(_dossier(Game.hero, category))
	column.add_child(_roster_strip(menu))


static func _header(menu: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(0, 64)

	var mark := Label.new()
	mark.text = "OFFSCRIPT"
	UiKit.style_label(mark, 40, false, false)
	if UiKit.font_menu:
		mark.add_theme_font_override("font", UiKit.font_menu)
	mark.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))
	mark.add_theme_constant_override("outline_size", 6)
	mark.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01))
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(mark)

	var title := Label.new()
	title.text = "HEROES"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.style_label(title, 52, true, false)
	title.add_theme_color_override("font_color", Color(0.92, 0.76, 0.40))
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)

	var back := UiKit.chrome_menu_button("BACK", func(): menu._go("home"))
	back.custom_minimum_size = Vector2(200, 64)
	row.add_child(back)
	return row


static func _roles(menu: Control, category: String) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(220, 0)
	col.add_theme_constant_override("separation", 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	for pair in CATEGORIES:
		var label := str(pair[0])
		col.add_child(_tab(menu, label, label == category))
	return col


static func _tab(menu: Control, label: String, active: bool) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(200, 60)
	button.focus_mode = Control.FOCUS_NONE
	if UiKit.font_number:
		button.add_theme_font_override("font", UiKit.font_number)
	button.add_theme_font_size_override("font_size", 28)
	button.add_theme_color_override("font_color", UiKit.CREAM if active else UiKit.INK)
	button.add_theme_color_override("font_hover_color", UiKit.CREAM)
	button.add_theme_color_override("font_pressed_color", UiKit.INK)
	var style := UiKit.chrome_menu_gold() if active else UiKit.chrome_menu_ivory()
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", UiKit.chrome_menu_gold())
	button.add_theme_stylebox_override("pressed", UiKit.chrome_menu_ivory())
	button.add_theme_stylebox_override("focus", style)
	button.pressed.connect(func():
		AudioDirector.play_ui()
		menu.hero_category = label
		if Game.hero not in heroes_in(label):
			Game.hero = str(heroes_in(label)[0])
		menu._rebuild()
	)
	return button


static func _roster_strip(menu: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size = Vector2(0, 142)
	row.size_flags_vertical = Control.SIZE_SHRINK_END
	for hero_name in ROSTER:
		row.add_child(_strip_card(menu, str(hero_name)))
	var select := UiKit.chrome_menu_button("SELECT", func(): menu._go("home"), true)
	select.custom_minimum_size = Vector2(220, 68)
	select.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(select)
	return row


static func _strip_card(menu: Control, hero_name: String) -> Button:
	var selected := Game.hero == hero_name
	var button := Button.new()
	button.custom_minimum_size = Vector2(104, 136)
	button.clip_contents = true
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("focus", empty)

	var frame := UiKit.chrome_patch("frame_rect.png", 18, 16, 18, 16)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	if selected:
		frame.modulate = Color(1.22, 1.06, 0.7)
	button.add_child(frame)

	var portrait := TextureRect.new()
	portrait.texture = UiKit.roster_portrait(hero_name)
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.offset_left = 10
	portrait.offset_top = 10
	portrait.offset_right = -10
	portrait.offset_bottom = -36
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(portrait)

	var name := Label.new()
	name.text = hero_name.to_upper()
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name.offset_top = -32
	name.offset_bottom = -4
	UiKit.style_label(name, 22, false, false)
	name.add_theme_constant_override("outline_size", 4)
	if UiKit.font_number:
		name.add_theme_font_override("font", UiKit.font_number)
	name.add_theme_color_override("font_color", UiKit.BRASS if selected else UiKit.CREAM)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(name)

	button.pressed.connect(func():
		AudioDirector.play_ui()
		Game.hero = hero_name
		menu.hero_category = category_for(hero_name)
		menu._rebuild()
	)
	return button


static func _roster(menu: Control, category: String) -> Control:
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(_roster_width(category), 0)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.add_theme_stylebox_override("panel", UiKit.chrome_panel_film())

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	plate.add_child(col)

	var heading := Label.new()
	heading.text = category
	UiKit.style_label(heading, 16, false, false)
	heading.add_theme_color_override("font_color", UiKit.BRASS)
	col.add_child(heading)

	var grid := GridContainer.new()
	grid.columns = 2 if heroes_in(category).size() > 1 else 1
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for hero_name in heroes_in(category):
		grid.add_child(_card(menu, str(hero_name)))
	return plate


static func _roster_width(category: String) -> float:
	if category == "SUPPORT":
		return 580.0
	if category == "TANK":
		return 590.0
	return 430.0


static func _card_size(category: String) -> Vector2:
	if category == "SUPPORT":
		return Vector2(540, 744)
	if category == "TANK":
		return Vector2(262, 372)
	return Vector2(190, 248)


static func _card(menu: Control, hero_name: String) -> Button:
	var selected := Game.hero == hero_name
	var button := Button.new()
	button.custom_minimum_size = _card_size(category_for(hero_name))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.clip_contents = true
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("focus", empty)

	var frame := UiKit.chrome_patch("frame_rect.png", 18, 16, 18, 16)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	if selected:
		frame.modulate = Color(1.22, 1.06, 0.7)
	button.add_child(frame)

	var portrait := TextureRect.new()
	portrait.texture = UiKit.roster_portrait(hero_name)
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.offset_left = 16
	portrait.offset_top = 16
	portrait.offset_right = -16
	portrait.offset_bottom = -42
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(portrait)

	var name := Label.new()
	name.text = hero_name.to_upper()
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name.offset_top = -34
	name.offset_bottom = -8
	UiKit.style_label(name, 14, false, false)
	name.add_theme_color_override("font_color", UiKit.BRASS if selected else UiKit.CREAM)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(name)

	button.pressed.connect(func():
		AudioDirector.play_ui()
		Game.hero = hero_name
		menu._rebuild()
	)
	return button


static func _preview(hero_name: String) -> Control:
	var stage := PanelContainer.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", UiKit.chrome_panel_film())

	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_child(stack)

	var container := SubViewportContainer.new()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(container)

	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.size = Vector2i(720, 780)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_2X
	container.add_child(viewport)

	var world := Node3D.new()
	viewport.add_child(world)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.16, 0.09, 0.04)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.92, 0.74, 0.48)
	environment.ambient_light_energy = 1.05
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	world.add_child(world_env)

	# Pale meshes keep the original key and fill so gloves and shirts stay shaded.
	var key := _preview_light(world, Vector3(-38, 32, 0), 1.85, Color(1.0, 0.86, 0.62))
	var fill := _preview_light(world, Vector3(-12, -140, 0), 0.45, Color(0.72, 0.78, 0.86))
	var front := _preview_light(world, Vector3(-6, 180, 0), 0.0, Color(1.0, 0.96, 0.9))
	var rim_l := _preview_light(world, Vector3(-16, 62, 0), 0.0, Color(0.96, 0.9, 0.8))
	var rim_r := _preview_light(world, Vector3(-10, -58, 0), 0.0, Color(0.8, 0.84, 0.9))
	_light_dark_preview(hero_name, environment, key, fill, front, rim_l, rim_r)

	var pivot := Node3D.new()
	pivot.name = "PreviewPivot"
	world.add_child(pivot)
	if not _add_tripo_preview(pivot, hero_name):
		FigureBuilder.add_hero(pivot, hero_name)
		if hero_name == "Patch":
			_reel_over_patch_cross(pivot)
	pivot.rotation_degrees.y = 0.0

	var camera := Camera3D.new()
	camera.position = Vector3(0.4, 1.4, 4.6)
	camera.fov = 34.0
	world.add_child(camera)
	camera.ready.connect(func():
		camera.look_at(Vector3(0.0, 1.05, 0.0))
	)

	# Keep the label until the preview mesh matches the hero sheet.
	var badge := Label.new()
	badge.text = _preview_badge(hero_name)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	badge.offset_top = -52
	badge.offset_bottom = -12
	UiKit.style_label(badge, 28, false, false)
	if UiKit.font_number:
		badge.add_theme_font_override("font", UiKit.font_number)
	badge.add_theme_color_override("font_color", Color(0.98, 0.86, 0.52))
	badge.add_theme_constant_override("outline_size", 6)
	badge.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(badge)
	return stage


static func _preview_badge(hero_name: String) -> String:
	# Character-branch Tripo bodies are closer to the sheets and still miss the faces.
	if hero_name in ["Patch", "Boiler", "Brute", "Smudge", "Hush", "Jinx", "Hex", "Static"]:
		return "UNFINISHED"
	return "PLACEHOLDER MODEL"


static func _add_tripo_preview(pivot: Node3D, hero_name: String) -> bool:
	var path := "res://assets/ui/preview/%s.glb" % hero_name.to_lower()
	if not ResourceLoader.exists(path):
		return false
	var packed: PackedScene = load(path)
	if packed == null:
		return false
	var figure: Node3D = packed.instantiate()
	figure.name = "Figure"
	if hero_name == "Racket":
		# This Studio export is unit height and faces sideways.
		figure.scale = Vector3(2.2, 2.2, 2.2)
		figure.rotation_degrees.y = -90.0
	else:
		# Character-branch bodies face Godot +Z. Hex stands taller because of the hat.
		# Brute's fists need a smaller fit so the preview stays inside the frame.
		var fit := 1.08
		if hero_name == "Hex":
			fit = 0.96
		elif hero_name == "Brute":
			fit = 0.82
		figure.scale = Vector3(fit, fit, fit)
		figure.rotation_degrees.y = 0.0
	_matte_preview(figure)
	if hero_name == "Hex":
		_lift_hex_preview(figure)
	pivot.add_child(figure)
	return true


static func _preview_light(world: Node3D, rotation: Vector3, energy: float, color: Color) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = rotation
	light.light_energy = energy
	light.light_color = color
	light.light_specular = 0.0
	light.shadow_enabled = false
	world.add_child(light)
	return light


static func _light_dark_preview(
	hero_name: String,
	environment: Environment,
	key: DirectionalLight3D,
	fill: DirectionalLight3D,
	front: DirectionalLight3D,
	rim_l: DirectionalLight3D,
	rim_r: DirectionalLight3D
) -> void:
	# Hex and Hush stay near-black under the pale-hero rig. Lift the dark cloth
	# with ambient light, and keep the front and key low enough that pale faces
	# and Brute's gloves stay shaded.
	if hero_name == "Hex":
		environment.ambient_light_color = Color(0.94, 0.88, 0.78)
		environment.ambient_light_energy = 2.05
		key.light_energy = 1.75
		fill.light_energy = 0.8
		front.light_energy = 0.2
		rim_l.light_energy = 0.55
		rim_r.light_energy = 0.4
	elif hero_name == "Hush":
		environment.ambient_light_color = Color(0.93, 0.87, 0.76)
		environment.ambient_light_energy = 1.7
		key.light_energy = 1.7
		fill.light_energy = 0.6
		front.light_energy = 0.15
		rim_l.light_energy = 0.45
		rim_r.light_energy = 0.35
	elif hero_name == "Jinx":
		environment.ambient_light_color = Color(0.88, 0.8, 0.68)
		environment.ambient_light_energy = 1.28
		key.light_energy = 1.85
		fill.light_energy = 0.65
		front.light_energy = 0.45
		rim_l.light_energy = 0.8
		rim_r.light_energy = 0.65


static func _matte_preview(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in mesh_instance.mesh.get_surface_count():
				var source := mesh_instance.get_active_material(surface)
				if source is BaseMaterial3D:
					var matte := (source as BaseMaterial3D).duplicate() as BaseMaterial3D
					matte.metallic = 0.0
					matte.roughness = 1.0
					matte.metallic_specular = 0.0
					matte.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
					matte.clearcoat_enabled = false
					mesh_instance.set_surface_override_material(surface, matte)
	for child in node.get_children():
		_matte_preview(child)


static func _lift_hex_preview(node: Node) -> void:
	# The coat and hat albedo is too dark for the preview panel. Lift those
	# values on the select preview only, and keep the material matte.
	var shader: Shader = load("res://shaders/hex_preview.gdshader")
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in mesh_instance.mesh.get_surface_count():
				var source := mesh_instance.get_active_material(surface)
				if not (source is BaseMaterial3D):
					continue
				var matte := source as BaseMaterial3D
				var lifted := ShaderMaterial.new()
				lifted.shader = shader
				lifted.set_shader_parameter("albedo_color", matte.albedo_color)
				if matte.albedo_texture != null:
					lifted.set_shader_parameter("albedo_tex", matte.albedo_texture)
					lifted.set_shader_parameter("use_texture", 1.0)
				else:
					lifted.set_shader_parameter("use_texture", 0.0)
				mesh_instance.set_surface_override_material(surface, lifted)
	for child in node.get_children():
		_lift_hex_preview(child)


static func _reel_over_patch_cross(pivot: Node3D) -> void:
	var figure := pivot.get_node_or_null("Figure")
	if figure == null:
		return
	for part_name in ["CrossH", "CrossV"]:
		var part := figure.find_child(part_name, true, false)
		if part is Node3D:
			(part as Node3D).visible = false
	var reel := MeshInstance3D.new()
	reel.name = "ChestReel"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.28, 0.28)
	reel.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/ui/chest_reel.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reel.material_override = mat
	reel.position = Vector3(0.0, 1.18, 0.372)
	reel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figure.add_child(reel)


static func _dossier(hero_name: String, category: String) -> Control:
	var kit: Dictionary = Heroes.kit(hero_name)
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(560, 0)
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	plate.add_theme_stylebox_override("panel", UiKit.chrome_panel_ivory())

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	plate.add_child(col)

	var name := Label.new()
	name.text = hero_name.to_upper()
	UiKit.style_label(name, 44, true, true)
	col.add_child(name)

	var role := Label.new()
	role.text = "%s   ·   %s" % [category, str(kit.role).to_upper()]
	UiKit.style_label(role, 26, false, true)
	if UiKit.font_number:
		role.add_theme_font_override("font", UiKit.font_number)
	role.add_theme_color_override("font_color", UiKit.RED)
	col.add_child(role)

	var blurb := Label.new()
	blurb.text = str(kit.blurb)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.style_label(blurb, 24, false, true)
	col.add_child(blurb)

	var stats := Label.new()
	stats.text = "HEALTH %d    SPEED %.1f    MAG %d    %s" % [int(kit.health), float(kit.speed), int(kit.mag), str(kit.gun).to_upper()]
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.style_label(stats, 32, false, true)
	if UiKit.font_number:
		stats.add_theme_font_override("font", UiKit.font_number)
	stats.add_theme_color_override("font_color", Color(0.22, 0.15, 0.08))
	col.add_child(stats)

	var rule := ColorRect.new()
	rule.color = Color(0.77, 0.6, 0.29, 0.7)
	rule.custom_minimum_size = Vector2(0, 2)
	col.add_child(rule)

	for pair in [["Q", kit.q], ["E", kit.e], ["SHIFT", kit.shift], ["F", kit.ult]]:
		col.add_child(_ability_row(str(pair[0]), str(pair[1])))
	return plate


static func _ability_row(key: String, ability_name: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.custom_minimum_size = Vector2(0, 74)
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	var slot := Control.new()
	slot.custom_minimum_size = Vector2(64, 64)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frames := {"Q": "slot_wing", "E": "slot_slash", "SHIFT": "slot_shield", "F": "slot_bolt"}
	var frame := TextureRect.new()
	frame.texture = UiKit.slot_frame(str(frames.get(key, "slot_bolt")))
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(frame)
	var icon := TextureRect.new()
	icon.texture = UiKit.ability_icon(ability_name)
	# Imported badges are 96px. The old 52px slot collapsed the shoe, ledger, and car.
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 16
	icon.offset_top = 14
	icon.offset_right = -16
	icon.offset_bottom = -16
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(icon)
	row.add_child(slot)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)

	var title := Label.new()
	title.text = "%s    %s" % [key, ability_name.to_upper()]
	UiKit.style_label(title, 32, false, true)
	if UiKit.font_number:
		title.add_theme_font_override("font", UiKit.font_number)
	text.add_child(title)

	var copy := Label.new()
	copy.text = str(ABILITY_COPY.get(ability_name, ""))
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.style_label(copy, 28, false, true)
	copy.add_theme_color_override("font_color", Color(0.16, 0.12, 0.08))
	text.add_child(copy)
	return row
