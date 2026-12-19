extends Control

var points: Array[Vector2] = []
var target_rect := Rect2()

func _draw() -> void:
 if points.is_empty():
  return
 if target_rect.has_area():
  draw_rect(target_rect, Color(1.0, 0.87, 0.42, 0.2), true)
  draw_rect(target_rect, Color("ffe399"), false, 4.0)
 for i in range(1, points.size()):
  var opacity := float(i) / float(points.size())
  draw_line(points[i - 1], points[i], Color(1.0, 0.8, 0.35, opacity * 0.85), 7.0, true)
 draw_circle(points.back(), 14.0, Color(1.0, 0.85, 0.45, 0.35))
 draw_arc(points.back(), 14.0, 0, TAU, 24, Color("ffe8aa"), 3.0, true)
