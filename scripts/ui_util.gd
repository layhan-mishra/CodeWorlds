class_name UIUtil
extends RefCounted
## Small helpers shared by the battle screen, codimal menu and starter picker
## (all of which build their UI in code, like battle.gd and tutorial.gd always have).

const HP_GREEN := Color(0.35, 0.85, 0.4)
const HP_YELLOW := Color(0.95, 0.8, 0.3)
const HP_RED := Color(0.95, 0.35, 0.3)
const XP_BLUE := Color(0.4, 0.65, 1.0)

static var _theme: Theme
static var _mono: SystemFont


## Theme with a smaller default font that fits the 640x360 viewport.
static func small_theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font_size = 12
	return _theme


static func mono_font() -> SystemFont:
	if _mono == null:
		_mono = SystemFont.new()
		_mono.font_names = PackedStringArray(["Consolas", "Courier New", "DejaVu Sans Mono", "Monospace"])
	return _mono


static func box_style(bg: Color, border: Color, margin: float = 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(margin)
	return s


static func label(text: String, font_size: int = 12, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	if color != Color.WHITE:
		l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, on_pressed: Callable, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.pressed.connect(on_pressed)
	return b


## Pixel-art sprite scaled to `rect_size`, crisp (nearest filtering).
static func sprite_rect(tex: Texture2D, rect_size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.custom_minimum_size = rect_size
	r.size = rect_size
	return r


static func bar(width: float, fill_color: Color = HP_GREEN, height: float = 8.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(width, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.15, 0.2)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b


## Sets an HP bar's value and colours it green / yellow / red by how full it is.
static func set_hp_bar(b: ProgressBar, value: int, max_value: int, animate: bool = false) -> void:
	b.max_value = maxi(1, max_value)
	var ratio := float(value) / b.max_value
	var fill := b.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		fill.bg_color = HP_GREEN if ratio > 0.5 else (HP_YELLOW if ratio > 0.2 else HP_RED)
	if animate:
		b.create_tween().tween_property(b, "value", float(value), 0.3)
	else:
		b.value = value
