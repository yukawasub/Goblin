extends RefCounted
## Shared visual vocabulary. Screen code supplies data, this module supplies controls.

const INK := Color("131813")
const GOLD := Color("c8ac70")
const TEXT := Color("f0eadb")
const MUTED := Color("b4b8a2")
const ICONS = preload("res://scripts/ui/engraved_icons.gd")
const FONT_BOLD: Font = preload("res://assets/fonts/ZenOldMincho-Bold.ttf")
const PANEL_TEXTURE: Texture2D = preload("res://assets/ui/nest_panel_texture.png")
# Direction 2 (bright heroines x dark lair) painted UI materials, 2026-12-30.
const BTN_NORMAL: Texture2D = preload("res://assets/ui/btn_normal.png")
const BTN_HOVER: Texture2D = preload("res://assets/ui/btn_hover.png")
const BTN_PRESSED: Texture2D = preload("res://assets/ui/btn_pressed.png")
const BTN_ACCENT: Texture2D = preload("res://assets/ui/btn_accent.png")
const BTN_SMALL: Texture2D = preload("res://assets/ui/btn_small.png")
const PANEL_PARCHMENT: Texture2D = preload("res://assets/ui/panel_parchment.png")
# Parchment-button ink colours (doujin parchment window style, 2026-12-30).
const INK_PURPLE := Color("3c2340")
const INK_PURPLE_HOVER := Color("7a1c66")
const INK_PURPLE_PRESSED := Color("2a1730")
const INK_DISABLED := Color("8a7d8c")
const ACCENT_TEXT := Color("fff6ec")
const PANEL_DARK: Texture2D = preload("res://assets/ui/panel_dark.png")
const CARD_FRAME: Texture2D = preload("res://assets/ui/card_frame.png")
const TEXTWINDOW: Texture2D = preload("res://assets/ui/textwindow.png")
const NAMEPLATE: Texture2D = preload("res://assets/ui/nameplate.png")
const TOPBAR: Texture2D = preload("res://assets/ui/topbar.png")
const GAUGE_BACK: Texture2D = preload("res://assets/ui/gauge_back.png")
const KEY_VISUAL: Texture2D = preload("res://assets/ui/key_visual.png")
const HEROINE_PINK := Color("f2a7c3")
# Exported builds do not ship the raw .svg source inside the PCK (it is imported
# as a texture), so FileAccess on res:// returns "". Keep the frame artwork
# embedded here so the recolorable nine-patch works in every build flavour.
const BUTTON_FRAME_SVG := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"96\" height=\"64\" viewBox=\"0 0 96 64\">\n<defs><linearGradient id=\"leather\" x2=\"0\" y2=\"1\"><stop stop-color=\"#35402b\"/><stop offset=\".48\" stop-color=\"#232b1f\"/><stop offset=\"1\" stop-color=\"#171e16\"/></linearGradient></defs>\n<path d=\"M7 1H89L95 7V57L89 63H7L1 57V7Z\" fill=\"url(#leather)\" stroke=\"#9e8656\" stroke-width=\"2\"/>\n<path d=\"M9 5H87L91 9V55L87 59H9L5 55V9Z\" fill=\"none\" stroke=\"#574d35\"/>\n<path d=\"M13 8H83M13 56H83\" stroke=\"#b8a276\" stroke-opacity=\".28\"/>\n<path d=\"M16 18l13-1M53 25l20 1M22 45l21-1M63 48l14-1\" stroke=\"#b4aa89\" stroke-opacity=\".06\"/>\n<g fill=\"#b9a16a\" stroke=\"#1c2016\"><circle cx=\"9\" cy=\"10\" r=\"2\"/><circle cx=\"87\" cy=\"10\" r=\"2\"/><circle cx=\"9\" cy=\"54\" r=\"2\"/><circle cx=\"87\" cy=\"54\" r=\"2\"/></g>\n</svg>\n"
static var frames: Dictionary = {}

static func _tex_style(texture: Texture2D, ml: float, mr: float, mt: float, mb: float, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.modulate_color = tint
	style.set_texture_margin(SIDE_LEFT, ml)
	style.set_texture_margin(SIDE_RIGHT, mr)
	style.set_texture_margin(SIDE_TOP, mt)
	style.set_texture_margin(SIDE_BOTTOM, mb)
	return style

static func button_frame(primary: bool, state: String = "normal") -> StyleBox:
	var key := str(primary) + state
	if frames.has(key): return frames[key]
	var style: StyleBoxTexture
	if primary:
		# Red stamp accent: keep the seal motif in the left margin intact.
		style = _tex_style(BTN_ACCENT, 118, 16, 58, 58)
		if state == "hover": style.modulate_color = Color(1.16, 1.1, 1.08)
		elif state == "pressed": style.modulate_color = Color(.74, .7, .7)
		elif state == "disabled": style.modulate_color = Color(.5, .48, .48)
		style.content_margin_left = 124
		style.content_margin_right = 18
	else:
		match state:
			"hover": style = _tex_style(BTN_HOVER, 78, 78, 52, 52)
			"pressed": style = _tex_style(BTN_PRESSED, 60, 60, 50, 50)
			"disabled":
				style = _tex_style(BTN_NORMAL, 60, 60, 50, 50)
				style.modulate_color = Color(.82, .8, .82)
			_: style = _tex_style(BTN_NORMAL, 60, 60, 50, 50)
		style.content_margin_left = 26
		style.content_margin_right = 26
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	frames[key] = style
	return style

static func small_button_frame(state: String = "normal") -> StyleBox:
	var key := "small" + state
	if frames.has(key): return frames[key]
	var style: StyleBoxTexture
	match state:
		"hover": style = _tex_style(BTN_SMALL, 44, 44, 38, 38)
		"pressed": style = _tex_style(BTN_SMALL, 44, 44, 38, 38)
		"disabled":
			style = _tex_style(BTN_SMALL, 44, 44, 38, 38)
			style.modulate_color = Color(.82, .8, .82)
		_: style = _tex_style(BTN_SMALL, 44, 44, 38, 38)
	if state == "hover": style.modulate_color = Color(1.1, 1.02, 1.08)
	elif state == "pressed": style.modulate_color = Color(.8, .78, .8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	frames[key] = style
	return style

static func parchment_panel() -> StyleBoxTexture:
	var style := _tex_style(PANEL_PARCHMENT, 120, 120, 120, 120)
	style.content_margin_left = 60
	style.content_margin_right = 60
	style.content_margin_top = 46
	style.content_margin_bottom = 46
	return style

static func _tint_from(fill: Color) -> Color:
	# Painted textures are dark; lift the requested fill into a multiply tint so
	# callers keep a hint of their colour coding without flat colour boxes.
	return Color(
		clampf(0.38 + fill.r * 1.05, 0.3, 1.2),
		clampf(0.38 + fill.g * 1.05, 0.3, 1.2),
		clampf(0.38 + fill.b * 1.05, 0.3, 1.2), 1.0)

static func panel(fill: Color = Color("131813ed"), border: Color = GOLD) -> StyleBoxTexture:
	var style := _tex_style(PANEL_DARK, 100, 100, 100, 100, _tint_from(fill))
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

static func flat(fill: Color = Color("131813ed"), border: Color = GOLD) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.border_width_bottom = 3
	style.border_width_top = 2
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.shadow_color = Color(0, 0, 0, 0.22)
	style.shadow_size = 4
	return style

static func panel_texture(tint: Color = Color(0.55, 0.52, 0.48, 1.0)) -> StyleBoxTexture:
	var style := _tex_style(PANEL_DARK, 100, 100, 100, 100, tint)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

static func card_style(tint: Color = Color.WHITE) -> StyleBoxTexture:
	var style := _tex_style(CARD_FRAME, 64, 64, 64, 64, tint)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

static func textwindow_style() -> StyleBoxTexture:
	var style := _tex_style(TEXTWINDOW, 40, 40, 30, 30)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	return style

static func topbar_style() -> StyleBoxTexture:
	var style := _tex_style(TOPBAR, 60, 60, 16, 16)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

static func gauge_back_style() -> StyleBoxTexture:
	var style := _tex_style(GAUGE_BACK, 44, 44, 4, 4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	return style

static func key_visual() -> Texture2D:
	return KEY_VISUAL

static func name_plate() -> StyleBoxTexture:
	var style := _tex_style(NAMEPLATE, 110, 110, 24, 24)
	style.content_margin_left = 96
	style.content_margin_right = 96
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style

static func label(copy: String, font_size: int = 18, color: Color = TEXT) -> Label:
	var result := Label.new()
	result.text = copy
	if font_size >= 26:
		result.add_theme_font_override("font", FONT_BOLD)
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

static func button(copy: String, action: Callable, primary := false) -> Button:
	var result := Button.new()
	result.text = copy
	var icon_key := ICONS.for_caption(copy)
	if not icon_key.is_empty():
		result.icon = ICONS.texture(icon_key)
		result.expand_icon = true
		result.add_theme_constant_override("icon_max_width", 25)
		result.add_theme_constant_override("h_separation", 9)
	result.custom_minimum_size.y = 40
	result.add_theme_font_size_override("font_size", 16)
	if primary:
		result.add_theme_color_override("font_color", ACCENT_TEXT)
		result.add_theme_color_override("font_hover_color", ACCENT_TEXT)
		result.add_theme_color_override("font_pressed_color", Color("ffd9d0"))
	else:
		result.add_theme_color_override("font_color", INK_PURPLE)
		result.add_theme_color_override("font_hover_color", INK_PURPLE_HOVER)
		result.add_theme_color_override("font_pressed_color", INK_PURPLE_PRESSED)
	result.add_theme_color_override("font_disabled_color", INK_DISABLED)
	result.add_theme_stylebox_override("normal", button_frame(primary))
	result.add_theme_stylebox_override("hover", button_frame(primary, "hover"))
	result.add_theme_stylebox_override("pressed", button_frame(primary, "pressed"))
	result.add_theme_stylebox_override("disabled", button_frame(primary, "disabled"))
	var focus := flat(Color.TRANSPARENT, Color("ff5f9e"))
	focus.set_border_width_all(2)
	result.add_theme_stylebox_override("focus", focus)
	if action.is_valid(): result.pressed.connect(action)
	return result

static func small_button(copy: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = copy
	result.custom_minimum_size.y = 30
	result.add_theme_font_size_override("font_size", 14)
	result.add_theme_color_override("font_color", INK_PURPLE)
	result.add_theme_color_override("font_hover_color", INK_PURPLE_HOVER)
	result.add_theme_color_override("font_pressed_color", INK_PURPLE_PRESSED)
	result.add_theme_color_override("font_disabled_color", INK_DISABLED)
	result.add_theme_stylebox_override("normal", small_button_frame())
	result.add_theme_stylebox_override("hover", small_button_frame("hover"))
	result.add_theme_stylebox_override("pressed", small_button_frame("pressed"))
	result.add_theme_stylebox_override("disabled", small_button_frame("disabled"))
	var focus := flat(Color.TRANSPARENT, Color("ff5f9e"))
	focus.set_border_width_all(2)
	result.add_theme_stylebox_override("focus", focus)
	if action.is_valid(): result.pressed.connect(action)
	return result

static func anchor(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0

static func art(texture: Texture2D, cover := false) -> TextureRect:
	var result := TextureRect.new()
	result.texture = texture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result
