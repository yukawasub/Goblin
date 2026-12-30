extends RefCounted
## Shared visual vocabulary. Screen code supplies data, this module supplies controls.

const INK := Color("131813")
const GOLD := Color("c8ac70")
const TEXT := Color("f0eadb")
const MUTED := Color("b4b8a2")
const ICONS = preload("res://scripts/ui/engraved_icons.gd")
const FONT_BOLD: Font = preload("res://assets/fonts/ZenOldMincho-Bold.ttf")
const PANEL_TEXTURE: Texture2D = preload("res://assets/ui/nest_panel_texture.png")
# Exported builds do not ship the raw .svg source inside the PCK (it is imported
# as a texture), so FileAccess on res:// returns "". Keep the frame artwork
# embedded here so the recolorable nine-patch works in every build flavour.
const BUTTON_FRAME_SVG := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"96\" height=\"64\" viewBox=\"0 0 96 64\">\n<defs><linearGradient id=\"leather\" x2=\"0\" y2=\"1\"><stop stop-color=\"#35402b\"/><stop offset=\".48\" stop-color=\"#232b1f\"/><stop offset=\"1\" stop-color=\"#171e16\"/></linearGradient></defs>\n<path d=\"M7 1H89L95 7V57L89 63H7L1 57V7Z\" fill=\"url(#leather)\" stroke=\"#9e8656\" stroke-width=\"2\"/>\n<path d=\"M9 5H87L91 9V55L87 59H9L5 55V9Z\" fill=\"none\" stroke=\"#574d35\"/>\n<path d=\"M13 8H83M13 56H83\" stroke=\"#b8a276\" stroke-opacity=\".28\"/>\n<path d=\"M16 18l13-1M53 25l20 1M22 45l21-1M63 48l14-1\" stroke=\"#b4aa89\" stroke-opacity=\".06\"/>\n<g fill=\"#b9a16a\" stroke=\"#1c2016\"><circle cx=\"9\" cy=\"10\" r=\"2\"/><circle cx=\"87\" cy=\"10\" r=\"2\"/><circle cx=\"9\" cy=\"54\" r=\"2\"/><circle cx=\"87\" cy=\"54\" r=\"2\"/></g>\n</svg>\n"
static var frames: Dictionary = {}

static func button_frame(primary: bool, state: String = "normal") -> StyleBox:
	var key := str(primary) + state
	if frames.has(key): return frames[key]
	var source := BUTTON_FRAME_SVG
	if primary:
		source = source.replace("#35402b", "#d1bb80").replace("#232b1f", "#b89e65").replace("#171e16", "#99824f")
	var image := Image.new()
	if image.load_svg_from_string(source) != OK or image.is_empty():
		# Never hand the renderer an empty nine-patch texture: fall back to a flat box.
		var fallback := panel(Color("232b1f") if not primary else Color("b89e65"), GOLD)
		frames[key] = fallback
		return fallback
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(image)
	for side in range(4): style.set_texture_margin(side, 12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	if state == "hover": style.modulate_color = Color(1.2,1.2,1.12)
	elif state == "pressed": style.modulate_color = Color(.72,.77,.65)
	elif state == "disabled": style.modulate_color = Color(.48,.5,.45)
	frames[key] = style
	return style

static func panel(fill: Color = Color("131813ed"), border: Color = GOLD) -> StyleBoxFlat:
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
	var style := StyleBoxTexture.new()
	style.texture = PANEL_TEXTURE
	style.modulate_color = tint
	for side in range(4): style.set_texture_margin(side, 28)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

static func name_plate() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("2a1e12f2")
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.border_width_bottom = 3
	style.content_margin_left = 16
	style.content_margin_right = 16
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
	result.add_theme_color_override("font_color", INK if primary else TEXT)
	result.add_theme_color_override("font_hover_color", TEXT)
	result.add_theme_color_override("font_pressed_color", TEXT)
	result.add_theme_color_override("font_disabled_color", Color("777e70"))
	result.add_theme_stylebox_override("normal", button_frame(primary))
	result.add_theme_stylebox_override("hover", button_frame(primary, "hover"))
	result.add_theme_stylebox_override("pressed", button_frame(primary, "pressed"))
	result.add_theme_stylebox_override("disabled", button_frame(false, "disabled"))
	var focus := panel(Color.TRANSPARENT, Color("f1d598"))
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
