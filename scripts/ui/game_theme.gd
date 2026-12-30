extends RefCounted
## Shared visual vocabulary. Screen code supplies data, this module supplies controls.

const INK := Color("131813")
const GOLD := Color("c8ac70")
const TEXT := Color("f0eadb")
const MUTED := Color("b4b8a2")
const ICONS = preload("res://scripts/ui/engraved_icons.gd")
const FONT_BOLD: Font = preload("res://assets/fonts/ZenOldMincho-Bold.ttf")
const PANEL_TEXTURE: Texture2D = preload("res://assets/ui/nest_panel_texture.png")
# Simple stone slab buttons (2026-12-30, simplified pass): plain dark
# stone with a fine grain, straight regular edges and a single thin light
# border line. No ornaments at all -- no bones, clasps, carvings, ribbons
# or gems. Primary actions use the same slab in dark red. Quality comes
# from the stone texture and spacing, not from decoration.
const BTN_STONE: Texture2D = preload("res://assets/ui/btn_stone.png")
const BTN_STONE_SMALL: Texture2D = preload("res://assets/ui/btn_stone_small.png")
const BTN_STONE_ACCENT: Texture2D = preload("res://assets/ui/btn_stone_accent.png")
const BTN_STONE_ICON: Texture2D = preload("res://assets/ui/btn_stone_icon.png")
const PANEL_STONE: Texture2D = preload("res://assets/ui/panel_stone.png")
const BTN_TEXT := Color("ece5d3")
const BTN_TEXT_DISABLED := Color("8d8578")
const ACCENT_DARK_RED := Color("7d2226")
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

static func _stone_style(texture: Texture2D, state: String, ml: float, mr: float, mt: float, mb: float) -> StyleBoxTexture:
	var style := _tex_style(texture, ml, mr, mt, mb)
	match state:
		"hover": style.modulate_color = Color(1.18, 1.14, 1.1)
		"pressed": style.modulate_color = Color(0.72, 0.7, 0.7)
		"disabled": style.modulate_color = Color(0.55, 0.53, 0.52)
	return style

static func button_frame(primary: bool, state: String = "normal") -> StyleBox:
	var key := str(primary) + state
	if frames.has(key): return frames[key]
	var texture := BTN_STONE_ACCENT if primary else BTN_STONE
	var style := _stone_style(texture, state, 16, 16, 14, 14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	frames[key] = style
	return style

static func small_button_frame(state: String = "normal") -> StyleBox:
	var key := "small" + state
	if frames.has(key): return frames[key]
	var style := _stone_style(BTN_STONE_SMALL, state, 14, 14, 10, 10)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	frames[key] = style
	return style

static func icon_button_frame(state: String = "normal") -> StyleBox:
	var key := "icon" + state
	if frames.has(key): return frames[key]
	# Square tile: stretch the whole texture (it is already square);
	# nine-patch margins would distort the thin border line.
	var style := _stone_style(BTN_STONE_ICON, state, 0, 0, 0, 0)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	frames[key] = style
	return style

static func focus_style() -> StyleBoxFlat:
	# Minimal focus indication: a single 1px dark red line, no fill.
	var style := StyleBoxFlat.new()
	style.bg_color = Color.TRANSPARENT
	style.border_color = ACCENT_DARK_RED
	style.set_border_width_all(1)
	return style

static func title_panel_style() -> StyleBoxTexture:
	# Title menu panel in the same simple stone family as the buttons:
	# a thin frame band (30px in the source) plus a small safety margin.
	var style := _tex_style(PANEL_STONE, 40, 40, 40, 40)
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 32
	style.content_margin_bottom = 32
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
	result.custom_minimum_size.y = 44
	result.add_theme_font_size_override("font_size", 16)
	result.add_theme_color_override("font_color", BTN_TEXT)
	result.add_theme_color_override("font_hover_color", BTN_TEXT)
	result.add_theme_color_override("font_pressed_color", BTN_TEXT)
	result.add_theme_color_override("font_disabled_color", BTN_TEXT_DISABLED)
	result.add_theme_stylebox_override("normal", button_frame(primary))
	result.add_theme_stylebox_override("hover", button_frame(primary, "hover"))
	result.add_theme_stylebox_override("pressed", button_frame(primary, "pressed"))
	result.add_theme_stylebox_override("disabled", button_frame(primary, "disabled"))
	result.add_theme_stylebox_override("focus", focus_style())
	if action.is_valid(): result.pressed.connect(action)
	return result

static func small_button(copy: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = copy
	result.custom_minimum_size.y = 32
	result.add_theme_font_size_override("font_size", 14)
	result.add_theme_color_override("font_color", BTN_TEXT)
	result.add_theme_color_override("font_hover_color", BTN_TEXT)
	result.add_theme_color_override("font_pressed_color", BTN_TEXT)
	result.add_theme_color_override("font_disabled_color", BTN_TEXT_DISABLED)
	result.add_theme_stylebox_override("normal", small_button_frame())
	result.add_theme_stylebox_override("hover", small_button_frame("hover"))
	result.add_theme_stylebox_override("pressed", small_button_frame("pressed"))
	result.add_theme_stylebox_override("disabled", small_button_frame("disabled"))
	result.add_theme_stylebox_override("focus", focus_style())
	if action.is_valid(): result.pressed.connect(action)
	return result

static func icon_button(icon_key: String, action: Callable, tooltip := "") -> Button:
	# Square stone tile with a single engraved pictogram, as in the reference.
	var result := Button.new()
	result.text = ""
	result.tooltip_text = tooltip
	var icon := ICONS.texture(icon_key)
	if icon != null:
		result.icon = icon
		result.expand_icon = true
		result.add_theme_constant_override("icon_max_width", 26)
	result.custom_minimum_size = Vector2(52, 52)
	result.add_theme_stylebox_override("normal", icon_button_frame())
	result.add_theme_stylebox_override("hover", icon_button_frame("hover"))
	result.add_theme_stylebox_override("pressed", icon_button_frame("pressed"))
	result.add_theme_stylebox_override("disabled", icon_button_frame("disabled"))
	result.add_theme_stylebox_override("focus", focus_style())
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
