class_name EncounterMap
extends ScrollContainer

signal encounter_selected(index: int)

const BIOMES := [
 {"texture": preload("res://assets/art/map_coastlands.jpg"), "encounters": EncounterCatalog.COASTLANDS},
 {"texture": preload("res://assets/art/map_forest.jpg"), "encounters": EncounterCatalog.FOREST},
 {"texture": preload("res://assets/art/map_volcanic.jpg"), "encounters": EncounterCatalog.VOLCANIC_LANDS},
 {"texture": preload("res://assets/art/map_ruins.jpg"), "encounters": EncounterCatalog.SHADOWED_RUINS},
]
const REGION_FADE := preload("res://assets/art/map_region_fade.gdshader")
const POINT_SPACING := 138.0
const EDGE_BLEND := 100.0
const ROUTE_HEIGHTS := [0.61, 0.48, 0.40, 0.50, 0.65, 0.58, 0.45, 0.51]
const PIN_SIZE := Vector2(48, 48)

var selected_index := -1
var unlocked_count := 1
var _terrain: Control
var _trail: Control
var _pins: Array[Button] = []
var _route := Curve2D.new()
var _panning := false
var _pan_origin := 0.0

func _ready() -> void:
 horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
 vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 follow_focus = true
 size_flags_vertical = Control.SIZE_EXPAND_FILL
 _terrain = Control.new()
 _terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _terrain.size_flags_vertical = Control.SIZE_EXPAND_FILL
 _terrain.custom_minimum_size.x = EncounterCatalog.ALL.size() * POINT_SPACING
 _terrain.resized.connect(_layout_route)
 add_child(_terrain)
 _build_biomes()

 _trail = Control.new()
 _trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _trail.draw.connect(_draw_dots)
 _terrain.add_child(_trail)
 for index in range(EncounterCatalog.ALL.size()):
  _add_pin(index)
 _layout_route()
 # Wait for the container to calculate its viewport and scroll range.
 await get_tree().process_frame
 if is_inside_tree():
  var latest := _pins[unlocked_count - 1]
  var center := latest.position.x + latest.size.x * 0.5
  scroll_horizontal = roundi(center - size.x * 0.5)

func _build_biomes() -> void:
 var region_start := 0.0
 for biome in BIOMES:
  var width: float = biome.encounters.size() * POINT_SPACING
  var overlap := EDGE_BLEND if region_start > 0 else 0.0
  var background := TextureRect.new()
  background.texture = biome.texture
  background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
  background.mouse_filter = Control.MOUSE_FILTER_IGNORE
  background.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
  background.offset_left = region_start - overlap
  background.offset_right = region_start + width
  if overlap > 0.0:
   var fade := ShaderMaterial.new()
   fade.shader = REGION_FADE
   fade.set_shader_parameter("fade_width", overlap)
   background.material = fade
  _terrain.add_child(background)
  region_start += width

func _add_pin(index: int) -> void:
 var pin := Button.new()
 pin.text = "1-%d" % (index + 1)
 pin.size = PIN_SIZE
 pin.custom_minimum_size = PIN_SIZE
 pin.accessibility_name = "Encounter " + pin.text
 pin.disabled = index >= unlocked_count
 if index >= EncounterCatalog.PLAYABLE_COUNT:
  pin.tooltip_text = "Coming later"
 elif pin.disabled:
  pin.tooltip_text = "Clear 1-%d to unlock" % index
 pin.add_theme_font_size_override("font_size", 16)
 pin.add_theme_color_override("font_color", GameUI.CREAM)
 pin.add_theme_color_override("font_hover_color", GameUI.CREAM)
 pin.add_theme_color_override("font_disabled_color", Color("e1e3e3"))
 var color := Color("a13d42") if index == selected_index else Color("632e36")
 pin.add_theme_stylebox_override("normal", GameUI.surface(color, GameUI.GOLD, 24, 0))
 pin.add_theme_stylebox_override("hover", GameUI.surface(Color("b8464a"), GameUI.GOLD, 24, 0))
 pin.add_theme_stylebox_override("pressed", GameUI.surface(Color("45242e"), GameUI.GOLD, 24, 0))
 pin.add_theme_stylebox_override("focus", GameUI.surface(Color.TRANSPARENT, Color.WHITE, 24, 0, false))
 pin.add_theme_stylebox_override("disabled", GameUI.surface(Color("505458"), Color("adb1b5"), 24, 0))
 pin.pressed.connect(func(): encounter_selected.emit(index))
 _terrain.add_child(pin)
 _pins.append(pin)

func _layout_route() -> void:
 if _trail == null:
  return
 _route.clear_points()
 for index in range(_pins.size()):
  var x := POINT_SPACING * (index + 0.5)
  var y: float = _terrain.size.y * ROUTE_HEIGHTS[index % ROUTE_HEIGHTS.size()]
  var point := Vector2(x, y)
  _pins[index].position = point - PIN_SIZE * 0.5
  if index < unlocked_count:
   var tangent := Vector2(POINT_SPACING * 0.33, 0.0)
   _route.add_point(point, -tangent, tangent)
 _trail.queue_redraw()

func _draw_dots() -> void:
 var distance := 0.0
 var length := _route.get_baked_length()
 while distance < length:
  var point := _route.sample_baked(distance)
  _trail.draw_circle(point, 4.4, Color("43222c"), true, -1.0, true)
  _trail.draw_circle(point, 3.1, Color("ff665a"), true, -1.0, true)
  distance += 14.0

func _gui_input(event: InputEvent) -> void:
 if event is InputEventMouseButton:
  if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
   var direction := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
   scroll_horizontal += roundi(POINT_SPACING * direction * maxf(event.factor, 1.0))
   accept_event()
  elif event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
   _panning = event.pressed
   _pan_origin = scroll_horizontal + event.position.x
   accept_event()
 elif event is InputEventMouseMotion and _panning:
  scroll_horizontal = roundi(_pan_origin - event.position.x)
  accept_event()
