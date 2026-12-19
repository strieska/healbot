class_name ElementBadge
extends PanelContainer

enum Mark { AFFINITY, MAGIC_ATTACK, PHYSICAL_ATTACK, HEALING }

const PALETTE := {
 Elements.Affinity.NEUTRAL: Color("c2d0d5"),
 Elements.Affinity.FIRE: Color("ff9c6e"),
 Elements.Affinity.NATURE: Color("aed97b"),
 Elements.Affinity.WATER: Color("7cd8ef"),
 Elements.Affinity.LIGHT: Color("ffe6a1"),
 Elements.Affinity.DARK: Color("d4b8ff"),
}

static func affinity_badge(affinity: Elements.Affinity, show_label := true) -> ElementBadge:
 return ElementBadge.new(affinity, Mark.AFFINITY, Elements.display_name(affinity) + " affinity", show_label)

static func attack_badge(type: Elements.AttackType, affinity: Elements.Affinity, show_label := true) -> ElementBadge:
 var mark := Mark.MAGIC_ATTACK if type == Elements.AttackType.MAGIC else Mark.PHYSICAL_ATTACK
 return ElementBadge.new(affinity, mark, Elements.attack_name(type, affinity), show_label)

static func healing_badge() -> ElementBadge:
 return ElementBadge.new(Elements.Affinity.LIGHT, Mark.HEALING, "Healing only", true)

func _init(affinity: Elements.Affinity, mark: Mark, caption: String, show_label: bool) -> void:
 var accent: Color = Color("f4d0a1") if mark == Mark.PHYSICAL_ATTACK else PALETTE.get(affinity, PALETTE[Elements.Affinity.NEUTRAL])
 tooltip_text = caption
 mouse_filter = Control.MOUSE_FILTER_PASS
 size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
 size_flags_vertical = Control.SIZE_SHRINK_CENTER
 var style := GameUI.surface(Color("152d35"), accent.darkened(0.42), 6, 3, false)
 style.set_border_width_all(1)
 style.set_content_margin(SIDE_LEFT, 5)
 style.set_content_margin(SIDE_RIGHT, 5)
 add_theme_stylebox_override("panel", style)

 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 4)
 row.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(row)
 var symbol := Symbol.new(affinity, mark, accent)
 row.add_child(symbol)
 if show_label:
  var label := GameUI.label(caption, 12)
  label.add_theme_color_override("font_color", accent)
  label.mouse_filter = Control.MOUSE_FILTER_IGNORE
  row.add_child(label)

class Symbol extends Control:
 var element: Elements.Affinity
 var mark: Mark
 var ink: Color

 func _init(affinity: Elements.Affinity, kind: Mark, color: Color) -> void:
  element = affinity
  mark = kind
  ink = color
  custom_minimum_size = Vector2(16, 16)
  size_flags_vertical = Control.SIZE_SHRINK_CENTER
  mouse_filter = Control.MOUSE_FILTER_IGNORE

 func _draw() -> void:
  if mark == Mark.PHYSICAL_ATTACK:
   _line(Vector2(4, 12), Vector2(13, 3), 2.0)
   _line(Vector2(3, 9), Vector2(7, 13), 1.8)
   _line(Vector2(9, 3), Vector2(13, 3))
   _line(Vector2(13, 3), Vector2(13, 7))
   return
  if mark == Mark.HEALING:
   _line(Vector2(8, 3), Vector2(8, 13), 3)
   _line(Vector2(3, 8), Vector2(13, 8), 3)
   return
  match element:
   Elements.Affinity.FIRE:
    _shape([Vector2(8, 1), Vector2(12, 6), Vector2(14, 10), Vector2(11, 14), Vector2(5, 14), Vector2(2, 10), Vector2(5, 5), Vector2(6, 9)])
   Elements.Affinity.NATURE:
    _shape([Vector2(14, 2), Vector2(13, 9), Vector2(9, 13), Vector2(4, 12), Vector2(3, 7), Vector2(7, 4)])
    draw_line(Vector2(4, 12), Vector2(11, 5), Color("254941"), 1.3, true)
    _line(Vector2(2, 14), Vector2(5, 11))
   Elements.Affinity.WATER:
    _shape([Vector2(8, 1), Vector2(13, 8), Vector2(13, 11), Vector2(11, 14), Vector2(5, 14), Vector2(3, 11), Vector2(3, 8)])
    draw_arc(Vector2(8, 10), 3, 0.4, 2.45, 10, Color("2c7890"), 1.2, true)
   Elements.Affinity.LIGHT:
    _shape([Vector2(8, 1), Vector2(10, 6), Vector2(15, 8), Vector2(10, 10), Vector2(8, 15), Vector2(6, 10), Vector2(1, 8), Vector2(6, 6)])
   Elements.Affinity.DARK:
    _shape([Vector2(10, 2), Vector2(7, 5), Vector2(7, 9), Vector2(10, 11), Vector2(14, 10), Vector2(12, 13), Vector2(8, 15), Vector2(4, 13), Vector2(2, 10), Vector2(2, 6), Vector2(5, 3)])
   _:
    draw_arc(Vector2(8, 8), 5, 0, TAU, 20, ink, 1.5, true)
    _line(Vector2(5, 8), Vector2(11, 8))

 func _line(from: Vector2, to: Vector2, width := 1.35) -> void:
  draw_line(from, to, ink, width, true)

 func _shape(points: Array[Vector2]) -> void:
  draw_colored_polygon(PackedVector2Array(points), ink)
