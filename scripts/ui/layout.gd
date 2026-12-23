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

static func touch_size(viewport: Viewport) -> float:
	var scale_factor := viewport.get_stretch_transform().get_scale().x
	# Native Retina window pixels can be larger than logical points.
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		scale_factor /= maxf(1.0, DisplayServer.screen_get_scale())
	return maxf(46.0, ceilf(44.0 / maxf(0.1, scale_factor)))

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
