extends RefCounted
## Unit tests for the pure board camera framing math.

const ViewFrame := preload("res://core/view_frame.gd")


func _approx(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


func test_full_fit_without_target() -> String:
	var frame := ViewFrame.fit(Vector2(720, 760), Rect2(0, 0, 720, 760))
	if not _approx(float(frame["zoom"]), 1.0):
		return "expected zoom 1.0, got %s" % str(frame["zoom"])
	if (frame["offset"] as Vector2).length() > 0.001:
		return "expected zero offset, got %s" % str(frame["offset"])
	return ""


func test_target_focuses_and_clamps_zoom() -> String:
	var content := Rect2(0, 0, 720, 760)
	var target := Rect2(300, 300, 100, 80)
	var frame := ViewFrame.fit(Vector2(720, 760), content, target)
	var zoom := float(frame["zoom"])
	if zoom > ViewFrame.DEFAULT_MAX_ZOOM + 0.001 or zoom < ViewFrame.DEFAULT_MIN_ZOOM - 0.001:
		return "zoom out of range: %s" % str(zoom)
	var visible: Rect2 = frame["visible_rect"]
	if not visible.has_point(target.get_center()):
		return "visible rect %s does not contain target centre %s" % [str(visible), str(target.get_center())]
	if not _approx((target.get_center() * zoom + (frame["offset"] as Vector2)).x, 360.0, 0.01):
		return "target not horizontally centred"
	return ""


func test_larger_board_fits_when_empty_target() -> String:
	var content := Rect2(0, 0, 720, 1000)
	var frame := ViewFrame.fit(Vector2(720, 760), content)
	if not _approx(float(frame["zoom"]), 0.76, 0.001):
		return "expected zoom 0.76 for 1000 high content, got %s" % str(frame["zoom"])
	var visible: Rect2 = frame["visible_rect"]
	if not visible.encloses(content):
		return "visible rect %s should enclose %s" % [str(visible), str(content)]
	return ""


func test_clamps_to_min_zoom_and_clamps_offset() -> String:
	var content := Rect2(0, 0, 1440, 1520)
	var frame := ViewFrame.fit(Vector2(720, 760), content)
	if not _approx(float(frame["zoom"]), ViewFrame.DEFAULT_MIN_ZOOM):
		return "expected min zoom clamp, got %s" % str(frame["zoom"])
	var visible: Rect2 = frame["visible_rect"]
	if visible.position.x < -0.001 or visible.position.y < -0.001:
		return "visible rect escaped content start: %s" % str(visible)
	if visible.end.x > content.end.x + 0.001 or visible.end.y > content.end.y + 0.001:
		return "visible rect escaped content end: %s" % str(visible)
	return ""


func test_target_at_content_edge_is_visible() -> String:
	var content := Rect2(0, 0, 720, 760)
	var target := Rect2(0, 0, 80, 60)
	var frame := ViewFrame.fit(Vector2(720, 760), content, target)
	var visible: Rect2 = frame["visible_rect"]
	if not visible.has_point(target.get_center()):
		return "edge target not visible: %s" % str(visible)
	var offset: Vector2 = frame["offset"]
	if offset.x > 0.001 or offset.y > 0.001:
		return "camera offset should be clamped to content: %s" % str(offset)
	return ""


func test_union_of_targets() -> String:
	var bounds := ViewFrame.bounds_of_rects([Rect2(100, 40, 80, 60), Rect2(400, 200, 120, 90)], Rect2())
	if bounds != Rect2(100, 40, 420, 250):
		return "unexpected union bounds %s" % str(bounds)
	var fallback := ViewFrame.bounds_of_rects([], Rect2(1, 2, 3, 4))
	if fallback != Rect2(1, 2, 3, 4):
		return "fallback not returned for empty list"
	return ""
