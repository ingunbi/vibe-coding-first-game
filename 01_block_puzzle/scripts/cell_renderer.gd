class_name CellRenderer
extends RefCounted

# 흑백 인쇄와 색맹 사용자 모두 구분할 수 있도록 색과 무늬를 함께 그린다.
static func draw_cell(canvas: CanvasItem, rect: Rect2, col: Color, pattern: int) -> void:
	canvas.draw_rect(rect, col)
	canvas.draw_rect(rect, Color(0.12, 0.14, 0.18), false, 2.0)
	var ink := Color(0.10, 0.10, 0.12, 0.45)
	match pattern:
		0:
			canvas.draw_rect(rect.grow(-6), ink, false, 2.0)
		1:
			canvas.draw_line(rect.position + Vector2(5, rect.size.y - 5), rect.position + Vector2(rect.size.x - 5, 5), ink, 2.0)
		2:
			canvas.draw_circle(rect.get_center(), rect.size.x * 0.18, ink)
		3:
			var mid_y := rect.get_center().y
			canvas.draw_line(Vector2(rect.position.x + 5, mid_y), Vector2(rect.end.x - 5, mid_y), ink, 2.5)
		4:
			var c := rect.get_center()
			canvas.draw_line(Vector2(c.x - 7, c.y), Vector2(c.x + 7, c.y), ink, 2.0)
			canvas.draw_line(Vector2(c.x, c.y - 7), Vector2(c.x, c.y + 7), ink, 2.0)
