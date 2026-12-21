extends RefCounted

const PAPER := Color(0.91, 0.88, 0.80)
const CREAM := Color(0.96, 0.93, 0.86)
const INK := Color(0.05, 0.045, 0.04)
const BRASS := Color(0.77, 0.60, 0.29)
const RED := Color(0.61, 0.13, 0.10)
const REEL := Color(0.24, 0.31, 0.36)

static var font_body: Font
static var font_title: Font
static var font_menu: Font
static var font_number: Font


static func fonts() -> void:
	# Bodoni Moda for cinematic titles, Limelight for menu headings,
	# Barlow Condensed for interface text and HUD numbers.
	if font_body == null:
		font_body = load("res://assets/fonts/BarlowCondensed-Regular.ttf")
	if font_number == null:
		font_number = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	if font_menu == null:
		font_menu = load("res://assets/fonts/Limelight-Regular.ttf")
	if font_title == null:
		var display := FontVariation.new()
		display.base_font = load("res://assets/fonts/BodoniModa.ttf")
		display.variation_opentype = {"wght": 700, "opsz": 36}
		font_title = display


static func tex(path: String) -> Texture2D:
	return load(path)


static func nine(path: String, margin: int = 16) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(path)
	box.texture_margin_left = margin
	box.texture_margin_right = margin
	box.texture_margin_top = margin
	box.texture_margin_bottom = margin
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box


static func paper_panel() -> StyleBoxTexture:
	var box := nine("res://assets/ui/panel_paper.png", 18)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 18
	box.content_margin_bottom = 18
	return box


static func ink_panel() -> StyleBoxTexture:
	var box := nine("res://assets/ui/panel_ink.png", 16)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	return box


static func button_idle() -> StyleBoxTexture:
	var box := nine("res://assets/ui/button_idle.png", 12)
	box.content_margin_left = 18
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


static func button_hover() -> StyleBoxTexture:
	var box := nine("res://assets/ui/button_hover.png", 12)
	box.content_margin_left = 22
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


static func play_idle() -> StyleBoxTexture:
	var box := nine("res://assets/ui/button_play.png", 12)
	box.content_margin_left = 18
	box.content_margin_right = 14
	return box


static func play_hover() -> StyleBoxTexture:
	var box := nine("res://assets/ui/button_play_hover.png", 12)
	box.content_margin_left = 22
	box.content_margin_right = 14
	return box


static func style_label(label: Label, size: int, title: bool, ink_on_paper: bool = false) -> void:
	fonts()
	label.add_theme_font_size_override("font_size", size)
	if title and font_title:
		label.add_theme_font_override("font", font_title)
	elif font_body:
		label.add_theme_font_override("font", font_body)
	if ink_on_paper:
		label.add_theme_color_override("font_color", INK)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		label.add_theme_constant_override("outline_size", 0)
	else:
		label.add_theme_color_override("font_color", CREAM)
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02))
		label.add_theme_constant_override("outline_size", 8)


static func style_number(label: Label, size: int, ink_on_paper: bool = false) -> void:
	fonts()
	label.add_theme_font_size_override("font_size", size)
	if font_number:
		label.add_theme_font_override("font", font_number)
	if ink_on_paper:
		label.add_theme_color_override("font_color", INK)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		label.add_theme_constant_override("outline_size", 0)
	else:
		label.add_theme_color_override("font_color", CREAM)
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02))
		label.add_theme_constant_override("outline_size", 8)


static func nav_button(text: String, callback: Callable, play: bool = false) -> Button:
	fonts()
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(340, 56 if play else 50)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if font_title:
		button.add_theme_font_override("font", font_title)
	button.add_theme_font_size_override("font_size", 30 if play else 24)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_focus_color", CREAM)
	var idle := play_idle() if play else button_idle()
	var hover := play_hover() if play else button_hover()
	button.add_theme_stylebox_override("normal", idle)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", idle)
	button.pressed.connect(func():
		AudioDirector.play_ui()
		callback.call()
	)
	return button


static func paper_button(text: String, callback: Callable) -> Button:
	fonts()
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 44)
	if font_title:
		button.add_theme_font_override("font", font_title)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", CREAM)
	button.add_theme_color_override("font_pressed_color", CREAM)
	button.add_theme_stylebox_override("normal", button_hover())
	button.add_theme_stylebox_override("hover", button_idle())
	button.add_theme_stylebox_override("pressed", button_idle())
	button.add_theme_stylebox_override("focus", button_hover())
	button.pressed.connect(func():
		AudioDirector.play_ui()
		callback.call()
	)
	return button


const CHROME := "res://assets/ui/chrome/"
static var slot_regions: Dictionary = {}


static func chrome_tex(name: String) -> Texture2D:
	return load(CHROME + name)


static func chrome_nine(name: String, left: int, top: int, right: int, bottom: int, content := Vector4(16, 12, 16, 12)) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = chrome_tex(name)
	box.texture_margin_left = left
	box.texture_margin_top = top
	box.texture_margin_right = right
	box.texture_margin_bottom = bottom
	box.content_margin_left = content.x
	box.content_margin_top = content.y
	box.content_margin_right = content.z
	box.content_margin_bottom = content.w
	box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return box


static func chrome_panel_film() -> StyleBoxTexture:
	return chrome_nine("panel_film.png", 18, 16, 18, 16, Vector4(22, 16, 22, 16))


static func chrome_panel_ivory() -> StyleBoxTexture:
	return chrome_nine("panel_ivory.png", 14, 14, 14, 14, Vector4(18, 14, 18, 14))


static func chrome_panel_card() -> StyleBoxTexture:
	# Large settings, pause, scoreboard, and result panels need the corner scrolls inside the patch.
	return chrome_nine("panel_ivory.png", 30, 28, 30, 28, Vector4(32, 24, 32, 24))


static func chrome_panel_bar() -> StyleBoxTexture:
	return chrome_nine("panel_bar_ivory.png", 16, 14, 16, 14, Vector4(16, 8, 16, 8))


static func chrome_button_dark() -> StyleBoxTexture:
	return chrome_nine("button_dark_0.png", 12, 10, 12, 10, Vector4(10, 4, 10, 4))


static func chrome_button_gold() -> StyleBoxTexture:
	return chrome_nine("button_gold_2.png", 12, 10, 12, 10, Vector4(10, 4, 10, 4))


static func chrome_button_ivory() -> StyleBoxTexture:
	return chrome_nine("button_ivory_0.png", 12, 10, 12, 10, Vector4(10, 4, 10, 4))


static func chrome_menu_gold() -> StyleBoxTexture:
	# Keep the end ornaments inside the corners so a wide menu button does not smear them.
	return chrome_nine("button_gold_0.png", 20, 12, 18, 12, Vector4(28, 8, 22, 8))


static func chrome_menu_ivory() -> StyleBoxTexture:
	return chrome_nine("button_ivory_0.png", 20, 12, 18, 12, Vector4(28, 8, 22, 8))


static func slot_frame(slot_name: String) -> AtlasTexture:
	if slot_regions.is_empty():
		var file := FileAccess.open(CHROME + "atlas_slots.json", FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				slot_regions = parsed
	var region: Array = slot_regions.get(slot_name, [8, 8, 57, 63])
	var atlas := AtlasTexture.new()
	atlas.atlas = chrome_tex("atlas_slots.png")
	atlas.region = Rect2(float(region[0]), float(region[1]), float(region[2]), float(region[3]))
	return atlas


static func chrome_theme() -> Theme:
	fonts()
	var theme := Theme.new()
	if font_body:
		theme.default_font = font_body
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", CREAM)
	if font_body:
		theme.set_font("font", "Label", font_body)

	var dark := chrome_button_dark()
	var gold := chrome_button_gold()
	var ivory := chrome_button_ivory()
	theme.set_stylebox("normal", "Button", dark)
	theme.set_stylebox("hover", "Button", gold)
	theme.set_stylebox("pressed", "Button", ivory)
	theme.set_stylebox("focus", "Button", gold)
	theme.set_stylebox("disabled", "Button", dark)
	theme.set_color("font_color", "Button", CREAM)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_focus_color", "Button", INK)
	if font_menu:
		theme.set_font("font", "Button", font_menu)
	theme.set_font_size("font_size", "Button", 18)

	theme.set_stylebox("panel", "PanelContainer", chrome_panel_film())
	theme.set_stylebox("panel", "Panel", chrome_panel_film())

	var track := chrome_nine("bar_health_track.png", 8, 6, 8, 6, Vector4(2, 2, 2, 2))
	var fill := chrome_nine("bar_health_fill.png", 8, 6, 8, 6, Vector4(2, 2, 2, 2))
	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_stylebox("fill", "ProgressBar", fill)
	theme.set_color("font_color", "ProgressBar", CREAM)

	var line := chrome_panel_ivory()
	line.content_margin_left = 12
	line.content_margin_right = 12
	line.content_margin_top = 8
	line.content_margin_bottom = 8
	theme.set_stylebox("normal", "LineEdit", line)
	theme.set_stylebox("focus", "LineEdit", line)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color(0.35, 0.28, 0.18))
	theme.set_color("caret_color", "LineEdit", RED)
	if font_body:
		theme.set_font("font", "LineEdit", font_body)

	var slider_track := chrome_nine("bar_slider_track.png", 4, 3, 4, 3, Vector4(2, 2, 2, 2))
	var slider_fill := chrome_nine("bar_slider_fill.png", 4, 3, 4, 3, Vector4(2, 2, 2, 2))
	theme.set_stylebox("slider", "HSlider", slider_track)
	theme.set_stylebox("grabber_area", "HSlider", slider_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)
	theme.set_icon("grabber", "HSlider", load("res://assets/ui/slider_grab.png"))
	theme.set_icon("grabber_highlight", "HSlider", load("res://assets/ui/slider_grab.png"))
	theme.set_constant("center_grabber", "HSlider", 1)

	theme.set_icon("unchecked", "CheckBox", load("res://assets/ui/check_off.png"))
	theme.set_icon("checked", "CheckBox", load("res://assets/ui/check_on.png"))
	theme.set_icon("unchecked_disabled", "CheckBox", load("res://assets/ui/check_off.png"))
	theme.set_icon("checked_disabled", "CheckBox", load("res://assets/ui/check_on.png"))
	theme.set_color("font_color", "CheckBox", INK)
	theme.set_color("font_hover_color", "CheckBox", RED)
	theme.set_color("font_pressed_color", "CheckBox", INK)
	theme.set_color("font_focus_color", "CheckBox", INK)
	if font_body:
		theme.set_font("font", "CheckBox", font_body)
	var empty := StyleBoxEmpty.new()
	theme.set_stylebox("normal", "CheckBox", empty)
	theme.set_stylebox("hover", "CheckBox", empty)
	theme.set_stylebox("pressed", "CheckBox", empty)
	theme.set_stylebox("focus", "CheckBox", empty)

	theme.set_stylebox("normal", "OptionButton", chrome_menu_ivory())
	theme.set_stylebox("hover", "OptionButton", chrome_menu_gold())
	theme.set_stylebox("pressed", "OptionButton", chrome_menu_gold())
	theme.set_stylebox("focus", "OptionButton", chrome_menu_ivory())
	theme.set_color("font_color", "OptionButton", INK)
	theme.set_color("font_hover_color", "OptionButton", CREAM)
	theme.set_color("font_pressed_color", "OptionButton", CREAM)
	theme.set_color("font_focus_color", "OptionButton", INK)
	if font_body:
		theme.set_font("font", "OptionButton", font_body)

	theme.set_stylebox("panel", "PopupMenu", chrome_panel_card())
	theme.set_color("font_color", "PopupMenu", INK)
	theme.set_color("font_hover_color", "PopupMenu", CREAM)
	theme.set_color("font_accelerator_color", "PopupMenu", INK)
	theme.set_stylebox("hover", "PopupMenu", chrome_menu_gold())
	return theme


static func chrome_patch(name: String, left: int, top: int, right: int, bottom: int) -> NinePatchRect:
	var patch := NinePatchRect.new()
	patch.texture = chrome_tex(name)
	patch.patch_margin_left = left
	patch.patch_margin_top = top
	patch.patch_margin_right = right
	patch.patch_margin_bottom = bottom
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return patch


static func chrome_menu_button(text: String, callback: Callable, emphasis: bool = false) -> Button:
	fonts()
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(340, 72 if emphasis else 64)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.focus_mode = Control.FOCUS_NONE
	# Limelight stays on headings. Menu items use Barlow Condensed SemiBold so
	# the labels stay thick and readable on the busy button faces.
	if font_number:
		button.add_theme_font_override("font", font_number)
	button.add_theme_font_size_override("font_size", 42 if emphasis else 36)
	button.add_theme_color_override("font_color", CREAM if emphasis else Color(0.07, 0.05, 0.03))
	button.add_theme_color_override("font_hover_color", CREAM)
	button.add_theme_color_override("font_pressed_color", Color(0.07, 0.05, 0.03))
	button.add_theme_color_override("font_focus_color", CREAM if emphasis else Color(0.07, 0.05, 0.03))
	button.add_theme_constant_override("outline_size", 6 if emphasis else 0)
	button.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02))
	var idle := chrome_menu_gold() if emphasis else chrome_menu_ivory()
	button.add_theme_stylebox_override("normal", idle)
	button.add_theme_stylebox_override("hover", chrome_menu_gold())
	button.add_theme_stylebox_override("pressed", chrome_menu_ivory())
	button.add_theme_stylebox_override("focus", idle)
	button.pressed.connect(func():
		AudioDirector.play_ui()
		callback.call()
	)
	return button


static func make_theme() -> Theme:
	fonts()
	var theme := Theme.new()
	if font_body:
		theme.default_font = font_body
	theme.default_font_size = 16
	var idle := button_idle()
	var hover := button_hover()
	theme.set_stylebox("normal", "Button", hover)
	theme.set_stylebox("hover", "Button", idle)
	theme.set_stylebox("pressed", "Button", idle)
	theme.set_stylebox("focus", "Button", hover)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", CREAM)
	theme.set_color("font_pressed_color", "Button", CREAM)
	if font_menu:
		theme.set_font("font", "Button", font_menu)
	theme.set_font_size("font_size", "Button", 18)

	theme.set_color("font_color", "Label", INK)
	if font_body:
		theme.set_font("font", "Label", font_body)
	theme.set_font_size("font_size", "Label", 16)

	var track := StyleBoxTexture.new()
	track.texture = load("res://assets/ui/slider_track.png")
	track.texture_margin_left = 6
	track.texture_margin_right = 6
	track.texture_margin_top = 4
	track.texture_margin_bottom = 4
	var fill := StyleBoxTexture.new()
	fill.texture = load("res://assets/ui/slider_fill.png")
	fill.texture_margin_left = 6
	fill.texture_margin_right = 6
	fill.texture_margin_top = 4
	fill.texture_margin_bottom = 4
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	theme.set_icon("grabber", "HSlider", load("res://assets/ui/slider_grab.png"))
	theme.set_icon("grabber_highlight", "HSlider", load("res://assets/ui/slider_grab.png"))
	theme.set_constant("center_grabber", "HSlider", 1)

	theme.set_icon("unchecked", "CheckBox", load("res://assets/ui/check_off.png"))
	theme.set_icon("checked", "CheckBox", load("res://assets/ui/check_on.png"))
	theme.set_icon("unchecked_disabled", "CheckBox", load("res://assets/ui/check_off.png"))
	theme.set_icon("checked_disabled", "CheckBox", load("res://assets/ui/check_on.png"))
	theme.set_color("font_color", "CheckBox", INK)
	theme.set_color("font_hover_color", "CheckBox", RED)
	theme.set_color("font_pressed_color", "CheckBox", INK)
	if font_body:
		theme.set_font("font", "CheckBox", font_body)
	var empty := StyleBoxEmpty.new()
	theme.set_stylebox("normal", "CheckBox", empty)
	theme.set_stylebox("hover", "CheckBox", empty)
	theme.set_stylebox("pressed", "CheckBox", empty)
	theme.set_stylebox("focus", "CheckBox", empty)

	var option_idle := button_hover()
	var option_hover := button_idle()
	theme.set_stylebox("normal", "OptionButton", option_idle)
	theme.set_stylebox("hover", "OptionButton", option_hover)
	theme.set_stylebox("pressed", "OptionButton", option_hover)
	theme.set_stylebox("focus", "OptionButton", option_idle)
	theme.set_color("font_color", "OptionButton", INK)
	theme.set_color("font_hover_color", "OptionButton", CREAM)
	theme.set_color("font_pressed_color", "OptionButton", CREAM)
	if font_body:
		theme.set_font("font", "OptionButton", font_body)

	var popup := StyleBoxFlat.new()
	popup.bg_color = PAPER
	popup.border_color = INK
	popup.set_border_width_all(2)
	popup.content_margin_left = 8
	popup.content_margin_right = 8
	popup.content_margin_top = 6
	popup.content_margin_bottom = 6
	theme.set_stylebox("panel", "PopupMenu", popup)
	theme.set_color("font_color", "PopupMenu", INK)
	theme.set_color("font_hover_color", "PopupMenu", CREAM)
	var popup_hover := StyleBoxFlat.new()
	popup_hover.bg_color = INK
	theme.set_stylebox("hover", "PopupMenu", popup_hover)

	var line := StyleBoxTexture.new()
	line.texture = load("res://assets/ui/panel_paper.png")
	line.texture_margin_left = 14
	line.texture_margin_right = 14
	line.texture_margin_top = 14
	line.texture_margin_bottom = 14
	line.content_margin_left = 10
	line.content_margin_right = 10
	theme.set_stylebox("normal", "LineEdit", line)
	theme.set_stylebox("focus", "LineEdit", line)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("caret_color", "LineEdit", RED)
	if font_body:
		theme.set_font("font", "LineEdit", font_body)
	return theme


static func portrait(hero_name: String) -> Texture2D:
	var path := "res://assets/ui/portraits/%s.png" % hero_name.to_lower()
	if ResourceLoader.exists(path):
		return load(path)
	return load("res://assets/ui/portraits/racket.png")


static func roster_portrait(hero_name: String) -> Texture2D:
	# Patch's select card uses a bust. Circular HUD portraits keep the face crop.
	var roster_path := "res://assets/ui/portraits/%s_roster.png" % hero_name.to_lower()
	if ResourceLoader.exists(roster_path):
		return load(roster_path)
	return portrait(hero_name)


static func ability_icon(ability_name: String) -> Texture2D:
	var slug := ability_name.to_lower().replace(" ", "_")
	var path := "res://assets/ui/abilities/%s.png" % slug
	if ResourceLoader.exists(path):
		return load(path)
	return load("res://assets/ui/ability_slot.png")


static func broadcast_overlay() -> ColorRect:
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.color = Color(1, 1, 1, 1)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/ui/broadcast.gdshader")
	overlay.material = mat
	return overlay


static func circle_portrait(hero_name: String, size: float) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.texture = portrait_name_tex(hero_name)
	portrait.custom_minimum_size = Vector2(size, size)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/ui/circle_mask.gdshader")
	portrait.material = mat
	return portrait


static func portrait_name_tex(hero_name: String) -> Texture2D:
	return portrait(hero_name)


static func card_button(text: String, callback: Callable, play: bool = false) -> Button:
	fonts()
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 48 if play else 42)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.flat = true
	if font_title:
		button.add_theme_font_override("font", font_title)
	button.add_theme_font_size_override("font_size", 28 if play else 22)
	button.add_theme_color_override("font_color", RED if play else INK)
	button.add_theme_color_override("font_hover_color", RED)
	button.add_theme_color_override("font_pressed_color", RED)
	button.add_theme_color_override("font_focus_color", RED if play else INK)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 8
	empty.content_margin_right = 8
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("focus", empty)
	button.pressed.connect(func():
		AudioDirector.play_ui()
		callback.call()
	)
	return button
