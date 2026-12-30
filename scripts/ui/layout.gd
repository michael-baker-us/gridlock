class_name StreetLayout
extends RefCounted
## Dimensions are in canvas units. The touch size accounts for the window transform.
const HEADER_HEIGHT := 38.0
const MESSAGE_HEIGHT := 36.0
const EDGE := 14.0
const INK := Color("#142e36")
const PAPER := Color("#fff8e6")
const YELLOW := Color("#ffc343")
const MUTED := Color("#425b59")
const DIVIDER := Color("#c4c9b9")

const SIDE_BY_SIDE := 1000
static var web_pixel_ratio := 1.0

# Preserve the portrait composition. On a short landscape screen enlarge
# controls while leaving space for the tallest sheet and the city preview.
static func web_canvas(css_size: Vector2i) -> Vector2i:
	var height := 844
	if css_size.x > css_size.y and css_size.y < 720:
		var minimum := ceili(float(SIDE_BY_SIDE) * css_size.y / css_size.x)
		# 672 fits the five menu rows, tabs, heading, footer and insets.
		height = clampi(maxi(minimum, roundi(css_size.y * 844.0 / 720.0)), 672, 844)
	return Vector2i(390, height)

static func wide(size: Vector2) -> bool:
	return size.x >= SIDE_BY_SIDE

static func touch_size(viewport: Viewport) -> float:
	var scale_factor := viewport.get_stretch_transform().get_scale().x
	# Size for CSS pixels on the web and points on native Retina screens.
	if OS.has_feature("web"):
		scale_factor /= web_pixel_ratio
	elif OS.has_feature("mobile"):
		scale_factor /= maxf(1.0, DisplayServer.screen_get_scale())
	# On very short windows, keep the densest menu and its footer on screen.
	return clampf(ceilf(44.0 / maxf(0.1, scale_factor)), 46.0, 66.0)

static func top_margin(viewport: Viewport) -> float:
	return maxf(64.0, touch_size(viewport) + 20.0)

static func bottom_margin() -> float:
	return 58.0

static func pause_rect(size: Vector2, safe_top: float, target: float) -> Rect2:
	return Rect2(size.x - EDGE - target, safe_top + 1, target, target)

static func text_scale(viewport: Viewport) -> float:
	# Keep labels readable on a short portrait window while rows retain their
	# larger touch regions. Long labels can still fit to their allocated width.
	return clampf(touch_size(viewport) / 52.0, 1.0, 1.28)
