class_name MenuButtonTrim
extends Control

enum Icon { ENCOUNTER, PARTY, EXIT, BACK, CONFIRM, RETRY, PAUSE, RESUME, EQUIPMENT, TALENTS }

const BRASS := Color("efc178")
const LIGHT := Color("ffdea1")
const BADGE := Color("173a3e")

var icon: Icon
var _icon_only: bool

func _init(symbol: Icon, icon_only := false) -> void:
	icon = symbol
	_icon_only = icon_only
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var center := size * 0.5 if _icon_only else Vector2(28, size.y * 0.5)
	var gem := PackedVector2Array([
		center + Vector2(0, -17), center + Vector2(17, 0), center + Vector2(0, 17), center + Vector2(-17, 0),
	])
	draw_colored_polygon(gem, BADGE)
	gem.append(gem[0])
	draw_polyline(gem, BRASS, 1.5, true)
	_mark(center)
	if _icon_only:
		return

	var stud := Vector2(size.x - 12, center.y)
	draw_circle(stud, 3.2, Color("83583e"), true, -1.0, true)
	draw_circle(stud + Vector2(0, -0.5), 1.7, LIGHT, true, -1.0, true)
	draw_line(Vector2(49, 6), Vector2(size.x - 23, 6), Color("ffda923a"), 1.0, true)
	draw_line(Vector2(49, size.y - 7), Vector2(size.x - 23, size.y - 7), Color("11242590"), 1.0, true)

func _mark(at: Vector2) -> void:
	match icon:
		Icon.TALENTS:
			_stroke(at, Vector2(0, -7), Vector2(0, 0))
			_stroke(at, Vector2(-7, 0), Vector2(7, 0))
			_stroke(at, Vector2(-7, 0), Vector2(-7, 6))
			_stroke(at, Vector2(7, 0), Vector2(7, 6))
			for point in [Vector2(0, -7), Vector2(-7, 6), Vector2(7, 6)]:
				draw_circle(at + point, 2.4, LIGHT, true, -1.0, true)
		Icon.ENCOUNTER:
			_stroke(at, Vector2(-5, 6), Vector2(7, -7))
			_stroke(at, Vector2(-7, 0), Vector2(0, 7))
			_stroke(at, Vector2(3, -7), Vector2(7, -7))
			_stroke(at, Vector2(7, -7), Vector2(7, -3))
		Icon.PARTY:
			for x in [-6, 6]:
				draw_circle(at + Vector2(x, -3), 2.4, BRASS, true, -1.0, true)
				_stroke(at, Vector2(x - 2, 4), Vector2(x + 2, 4))
			draw_circle(at + Vector2(0, -5), 2.7, LIGHT, true, -1.0, true)
			_stroke(at, Vector2(-3, 5), Vector2(3, 5), 3.0)
		Icon.EXIT:
			draw_rect(Rect2(at + Vector2(-7, -8), Vector2(9, 16)), BRASS, false, 1.8, true)
			_stroke(at, Vector2(-3, 0), Vector2(8, 0))
			_stroke(at, Vector2(4, -4), Vector2(8, 0))
			_stroke(at, Vector2(4, 4), Vector2(8, 0))
		Icon.BACK:
			_stroke(at, Vector2(-8, 0), Vector2(8, 0))
			_stroke(at, Vector2(-8, 0), Vector2(-2, -6))
			_stroke(at, Vector2(-8, 0), Vector2(-2, 6))
		Icon.CONFIRM:
			_stroke(at, Vector2(-7, 0), Vector2(-2, 5), 2.8)
			_stroke(at, Vector2(-2, 5), Vector2(7, -5), 2.8)
		Icon.RETRY:
			draw_arc(at, 6.7, -0.45, TAU - 1.35, 18, LIGHT, 2.3, true)
			_stroke(at, Vector2(0, -6), Vector2(5, -6))
			_stroke(at, Vector2(5, -6), Vector2(5, -9))
		Icon.PAUSE:
			_stroke(at, Vector2(-3, -6), Vector2(-3, 6), 2.8)
			_stroke(at, Vector2(3, -6), Vector2(3, 6), 2.8)
		Icon.RESUME:
			draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -7), at + Vector2(7, 0), at + Vector2(-5, 7)]), LIGHT)
		Icon.EQUIPMENT:
			for tooth in range(8):
				var radial := Vector2.from_angle(tooth * TAU / 8.0)
				_stroke(at, radial * 6.0, radial * 10.0, 3.0)
			draw_circle(at, 7.5, LIGHT, true, -1.0, true)
			draw_circle(at, 3.0, BADGE, true, -1.0, true)

func _stroke(at: Vector2, start: Vector2, end: Vector2, width := 2.0) -> void:
	draw_line(at + start, at + end, LIGHT, width, true)
