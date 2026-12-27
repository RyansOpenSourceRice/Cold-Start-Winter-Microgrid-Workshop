extends RefCounted
## Pure camera framing math for the workshop board. No engine node dependency.
## A view shows a rect of the logical board at a zoom in [min_zoom, max_zoom],
## centred on the active target when there is one, otherwise fitted to content.

const DEFAULT_MIN_ZOOM := 0.75
const DEFAULT_MAX_ZOOM := 1.15
const TARGET_PADDING := 28.0


static func fit(view_size: Vector2, content_bounds: Rect2, target_bounds: Rect2 = Rect2(), min_zoom: float = DEFAULT_MIN_ZOOM, max_zoom: float = DEFAULT_MAX_ZOOM) -> Dictionary:
	var view := Vector2(maxf(view_size.x, 1.0), maxf(view_size.y, 1.0))
	var content := content_bounds
	if content.size.x <= 0.0 or content.size.y <= 0.0:
		content = Rect2(Vector2.ZERO, view)
	var fit_zoom := minf(view.x / content.size.x, view.y / content.size.y)
	var has_target := target_bounds.size.x > 0.0 and target_bounds.size.y > 0.0
	var zoom := fit_zoom
	var focus := content.get_center()
	if has_target:
		var wanted := target_bounds.grow(TARGET_PADDING)
		zoom = minf(max_zoom, minf(view.x / maxf(wanted.size.x, 1.0), view.y / maxf(wanted.size.y, 1.0)))
		focus = target_bounds.get_center()
	zoom = clampf(zoom, min_zoom, maxf(min_zoom, max_zoom))
	return _frame_at(view, content, zoom, focus)


static func frame_at(view_size: Vector2, content_bounds: Rect2, zoom: float, focus: Vector2, min_zoom: float = DEFAULT_MIN_ZOOM, max_zoom: float = DEFAULT_MAX_ZOOM) -> Dictionary:
	var view := Vector2(maxf(view_size.x, 1.0), maxf(view_size.y, 1.0))
	var content := content_bounds
	if content.size.x <= 0.0 or content.size.y <= 0.0:
		content = Rect2(Vector2.ZERO, view)
	var clamped_zoom := clampf(zoom, min_zoom, maxf(min_zoom, max_zoom))
	return _frame_at(view, content, clamped_zoom, focus)


static func _frame_at(view: Vector2, content: Rect2, zoom: float, focus: Vector2) -> Dictionary:
	var offset := clamp_offset(view, content, zoom, view * 0.5 - focus * zoom)
	var visible := Rect2(-offset / zoom, view / zoom)
	return {"offset": offset, "zoom": zoom, "visible_rect": visible}


## Clamp a camera offset so the content stays centred when smaller than the view
## and otherwise never leaves empty space at the board edges.
static func clamp_offset(view_size: Vector2, content: Rect2, zoom: float, offset: Vector2) -> Vector2:
	var view := Vector2(maxf(view_size.x, 1.0), maxf(view_size.y, 1.0))
	var out := offset
	var scaled_size := content.size * zoom
	if scaled_size.x <= view.x:
		out.x = (view.x - scaled_size.x) * 0.5 - content.position.x * zoom
	else:
		out.x = clampf(out.x, view.x - content.end.x * zoom, -content.position.x * zoom)
	if scaled_size.y <= view.y:
		out.y = (view.y - scaled_size.y) * 0.5 - content.position.y * zoom
	else:
		out.y = clampf(out.y, view.y - content.end.y * zoom, -content.position.y * zoom)
	return out


static func bounds_of_rects(rects: Array, fallback: Rect2 = Rect2()) -> Rect2:
	var out := Rect2()
	var first := true
	for item in rects:
		var r: Rect2 = item
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			continue
		if first:
			out = r
			first = false
		else:
			out = out.merge(r)
	if first:
		return fallback
	return out
