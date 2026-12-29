extends RefCounted
## Shared visual vocabulary. Screen code supplies data, this module supplies controls.

const INK := Color("131813")
const GOLD := Color("c8ac70")
const TEXT := Color("f0eadb")
const MUTED := Color("b4b8a2")
const ICONS = preload("res://scripts/ui/engraved_icons.gd")
static var frames: Dictionary = {}

static func button_frame(primary: bool, state: String = "normal") -> StyleBoxTexture:
	var key := str(primary) + state
	if frames.has(key): return frames[key]
	var source := FileAccess.get_file_as_string("res://assets/ui/engraved/button_frame.svg")
	if primary:
		source = source.replace("#35402b", "#d1bb80").replace("#232b1f", "#b89e65").replace("#171e16", "#99824f")
	var image := Image.new()
	image.load_svg_from_string(source)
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

static func label(copy: String, font_size: int = 18, color: Color = TEXT) -> Label:
	var result := Label.new()
	result.text = copy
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
