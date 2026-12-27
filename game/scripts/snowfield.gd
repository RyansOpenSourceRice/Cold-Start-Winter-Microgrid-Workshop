extends Control
## Cheap winter backdrop drawn in code: night sky, moon, snow hills, snowflakes.
## Cosmetic only: it never touches game state.

func _draw() -> void:
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.043, 0.071, 0.118))
	draw_rect(Rect2(0, s.y * 0.55, s.x, s.y * 0.45), Color(0.07, 0.12, 0.2))
	draw_circle(Vector2(s.x * 0.86, s.y * 0.075), 44, Color(0.97, 0.88, 0.6, 0.9))
	draw_circle(Vector2(s.x * 0.86, s.y * 0.075), 68, Color(0.97, 0.88, 0.6, 0.12))

	var hill := PackedVector2Array([
		Vector2(0, s.y),
		Vector2(0, s.y * 0.78),
		Vector2(s.x * 0.22, s.y * 0.68),
		Vector2(s.x * 0.44, s.y * 0.8),
		Vector2(s.x * 0.68, s.y * 0.66),
		Vector2(s.x, s.y * 0.78),
		Vector2(s.x, s.y),
	])
	draw_colored_polygon(hill, Color(0.82, 0.9, 0.97))

	var front := PackedVector2Array([
		Vector2(0, s.y),
		Vector2(0, s.y * 0.88),
		Vector2(s.x * 0.3, s.y * 0.82),
		Vector2(s.x * 0.62, s.y * 0.9),
		Vector2(s.x, s.y * 0.84),
		Vector2(s.x, s.y),
	])
	draw_colored_polygon(front, Color(0.93, 0.96, 0.99))

	var rng := 7
	for i in 46:
		rng = (rng * 1664525 + 1013904223) % 4294967296
		var x := float(rng % 1000) / 1000.0 * s.x
		rng = (rng * 1664525 + 1013904223) % 4294967296
		var y := float(rng % 1000) / 1000.0 * s.y * 0.85
		rng = (rng * 1664525 + 1013904223) % 4294967296
		var r := 2.0 + float(rng % 5)
		draw_circle(Vector2(x, y), r, Color(0.9, 0.95, 1.0, 0.55))
