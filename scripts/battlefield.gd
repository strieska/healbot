extends Control

class Fighter:
 var rig: Node3D
 var hand: Node3D
 var heal_ring: MeshInstance3D
 var rest_height := 0.0

const PARTY_COLORS := [
 Color("56bf78"), Color("3cacc1"), Color("f5a444"), Color("a77ae6"),
]
const WOOD := Color("754255")
const GOLD := Color("ffcb73")
const SKIN := Color("f6ae7b")

var combat: Combat
var _fighters: Array[Fighter] = []
var _materials: Dictionary = {}
var _elapsed := 0.0
var _boss_hit := 0.0
var _last_boss_hp := 0.0

func _ready() -> void:
 clip_contents = true
 var backdrop := ColorRect.new()
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var sky_material := ShaderMaterial.new()
 sky_material.shader = preload("res://assets/art/arena_sky.gdshader")
 backdrop.material = sky_material
 add_child(backdrop)
 var container := SubViewportContainer.new()
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 container.stretch = true
 container.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(container)
 var viewport := SubViewport.new()
 viewport.size = Vector2i(640, 320)
 viewport.transparent_bg = true
 viewport.own_world_3d = true
 viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
 container.add_child(viewport)
 var world := Node3D.new()
 viewport.add_child(world)
 _light_scene(world)
 _create_island(world)

 for i in range(combat.party.size()):
  var x := -3.1 + (i % 2) * 1.57
  var z := 0.75 if i < 2 else -0.78
  var tank := combat.party[i].display_name.ends_with(" · Tank")
  _create_hero(world, Vector3(x, 0.16, z), PARTY_COLORS[i], i == 0, tank)
 _create_boss(world, Vector3(2.42, 0.16, -0.12))
 _last_boss_hp = combat.boss_hp

func _light_scene(world: Node3D) -> void:
 var environment := WorldEnvironment.new()
 var sky := Environment.new()
 sky.background_mode = Environment.BG_COLOR
 sky.background_color = Color("63bcc2")
 sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 sky.ambient_light_color = Color("deebcc")
 sky.ambient_light_energy = 0.56
 environment.environment = sky
 world.add_child(environment)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-48, -32, 0)
 sun.light_color = Color("ffe1ad")
 sun.light_energy = 0.70
 sun.shadow_enabled = true
 sun.directional_shadow_max_distance = 26
 world.add_child(sun)
 var fill := DirectionalLight3D.new()
 fill.rotation_degrees = Vector3(-18, 147, 0)
 fill.light_color = Color("97d1f6")
 fill.light_energy = 0.22
 world.add_child(fill)
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 7.7
 camera.position = Vector3(1.05, 7.8, 12.0)
 world.add_child(camera)
 camera.look_at(Vector3(0, 0.65, 0))
 camera.current = true

func _create_island(world: Node3D) -> void:
 # A deep rock base gives the lawn the silhouette of a tabletop diorama.
 _cylinder(world, Vector3(0, -0.87, 0), 5.93, 5.25, 1.32, Color("537380")).scale.z = 0.65
 _cylinder(world, Vector3(0, -0.34, 0), 6.01, 5.82, 0.38, Color("4a916d")).scale.z = 0.66
 _cylinder(world, Vector3(0, -0.12, 0), 6.02, 5.99, 0.25, Color("8bc166")).scale.z = 0.65

 var dirt := _cylinder(world, Vector3(0, 0.032, 0), 4.55, 4.56, 0.15, Color("baa27d"))
 dirt.scale.z = 0.60
 var tiles := [Color("e5bd89"), Color("f5d6a5"), Color("edc995"), Color("dbad7c")]
 for row in range(-2, 3):
  for col in range(-4, 5):
   var x := float(col) * 0.88 + 0.18 * float(posmod(row, 2))
   var z := float(row) * 0.68
   if pow(x / 4.2, 2) + pow(z / 2.2, 2) > 1:
    continue
   var tile := _box(world, Vector3(x, 0.096, z), Vector3(0.82, 0.12, 0.62), tiles[posmod(row + col * 3, tiles.size())])
   tile.rotation.y = 0.027 * float(posmod(row * 2 + col, 5) - 2)

 _tree(world, Vector3(-4.7, 0, -1.6), 1.25, Color("ff8c90"), Color("e45f82"))
 _tree(world, Vector3(4.62, 0, -1.47), 1.15, Color("f8a265"), Color("e97a61"))
 _tree(world, Vector3(-3.65, 0, -2.72), 0.72, Color("71c698"), Color("45a674"))
 _tree(world, Vector3(4.98, 0, 1.25), 0.66, Color("6dc59e"), Color("4ba885"))
 _banner(world, Vector3(-3.0, 0.0, -2.35), Color("37a89a"))
 _banner(world, Vector3(3.42, 0.0, -2.36), Color("d16f84"))

 var rng := RandomNumberGenerator.new()
 rng.seed = 1789
 for i in range(32):
  var angle := TAU * float(i) / 32.0
  var distance := rng.randf_range(4.72, 5.27)
  var pos := Vector3(cos(angle) * distance, 0.04, sin(angle) * distance * 0.64)
  if i % 4 == 0:
   _ball(world, pos, Vector3(0.46, 0.29, 0.46), Color("91aaa6"), 7)
  else:
   _flower(world, pos, Color("ffe6a3") if i % 2 == 0 else Color("f4909f"))

func _tree(parent: Node3D, at: Vector3, factor: float, bright: Color, dark: Color) -> void:
 var tree := Node3D.new()
 tree.position = at
 tree.scale = Vector3.ONE * factor
 parent.add_child(tree)
 var trunk := _cylinder(tree, Vector3(0, 0.58, 0), 0.12, 0.22, 1.22, WOOD, 8)
 trunk.rotation.z = 0.1
 _ball(tree, Vector3(-0.15, 1.58, 0), Vector3(1.54, 1.42, 1.29), dark, 11)
 _ball(tree, Vector3(-0.43, 1.70, 0.03), Vector3(0.98, 1.15, 1.11), bright, 10)
 _ball(tree, Vector3(0.39, 1.64, -0.20), Vector3(1.17, 1.27, 1.10), bright.lightened(0.10), 10)
 _ball(tree, Vector3(0.04, 2.12, -0.03), Vector3(0.95, 0.74, 0.89), bright, 10)

func _banner(parent: Node3D, at: Vector3, cloth: Color) -> void:
 _cylinder(parent, at + Vector3(0, 0.81, 0), 0.05, 0.09, 1.62, WOOD, 8)
 _box(parent, at + Vector3(0, 1.49, 0), Vector3(0.85, 0.065, 0.09), GOLD)
 _box(parent, at + Vector3(0, 1.15, 0.04), Vector3(0.65, 0.65, 0.07), cloth)
 var tip := _box(parent, at + Vector3(0, 0.85, 0.04), Vector3(0.46, 0.46, 0.07), cloth)
 tip.rotation.z = PI / 4
 _box(parent, at + Vector3(0, 1.12, 0.09), Vector3(0.24, 0.06, 0.035), Color("ffecd2"))
 _box(parent, at + Vector3(0, 1.12, 0.09), Vector3(0.06, 0.24, 0.035), Color("ffecd2"))

func _flower(parent: Node3D, at: Vector3, color: Color) -> void:
 _ball(parent, at, Vector3(0.34, 0.18, 0.34), Color("559955"), 7)
 for dx in [-0.08, 0.08]:
  _ball(parent, at + Vector3(dx, 0.13, dx * 0.5), Vector3(0.14, 0.11, 0.15), color, 7)

func _new_fighter(parent: Node3D, at: Vector3, yaw: float, size := 1.0) -> Fighter:
 var figure := Fighter.new()
 var base := Node3D.new()
 base.position = at
 base.rotation.y = yaw
 parent.add_child(base)
 var pad := _cylinder(base, Vector3(0, 0.021, 0), 0.48 * size, 0.48 * size, 0.032, Color("c29a73"), 20)
 pad.scale.z = 0.81
 figure.rig = Node3D.new()
 figure.rig.scale = Vector3.ONE * size
 figure.rest_height = 0.025
 base.add_child(figure.rig)
 var torus := TorusMesh.new()
 torus.inner_radius = 0.40 * size
 torus.outer_radius = 0.49 * size
 torus.rings = 24
 torus.ring_segments = 8
 figure.heal_ring = _mesh(base, torus, Vector3(0, 0.07, 0), Color("b4ff8e"))
 figure.heal_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 figure.heal_ring.hide()
 _fighters.append(figure)
 return figure

func _create_hero(parent: Node3D, at: Vector3, color: Color, healer: bool, tank: bool) -> void:
 var figure := _new_fighter(parent, at, 0.36 if healer else 0.65)
 var body := figure.rig
 var dark := color.darkened(0.45)
 for x in [-0.17, 0.17]:
  _ball(body, Vector3(x, 0.16, 0.08), Vector3(0.28, 0.31, 0.43), Color("403548"))
 _ball(body, Vector3(0, 0.55, 0), Vector3(0.73, 0.87, 0.49), color)
 _ball(body, Vector3(0, 0.41, 0.04), Vector3(0.70, 0.17, 0.49), dark)
 _box(body, Vector3(0, 0.42, 0.305), Vector3(0.14, 0.12, 0.055), GOLD)
 _ball(body, Vector3(0, 1.12, 0), Vector3(0.80, 0.75, 0.68), dark)
 _ball(body, Vector3(0, 1.07, 0.13), Vector3(0.62, 0.55, 0.52), SKIN)
 _ball(body, Vector3(0, 1.36, -0.03), Vector3(0.81, 0.38, 0.68), color)
 _ball(body, Vector3(0, 0.82, 0.09), Vector3(0.68, 0.22, 0.56), color.lightened(0.27))
 _face(body, 1.105, 0.377, 0.13, Color("3b3045"), 0.073)
 _ball(body, Vector3(0, 1.01, 0.388), Vector3(0.13, 0.10, 0.12), Color("ed8e6e"))
 _ball(body, Vector3(-0.37, 0.60, 0.02), Vector3(0.33, 0.39, 0.38), color.lightened(0.15))

 figure.hand = Node3D.new()
 figure.hand.position = Vector3(0.37, 0.62, 0.06)
 body.add_child(figure.hand)
 _ball(figure.hand, Vector3(0.02, -0.10, 0.04), Vector3(0.30, 0.34, 0.33), SKIN)
 if healer:
  _cylinder(figure.hand, Vector3(0.19, 0.08, 0.11), 0.043, 0.055, 1.15, WOOD, 8)
  _ball(figure.hand, Vector3(0.19, 0.66, 0.11), Vector3(0.34, 0.37, 0.32), GOLD)
  _ball(figure.hand, Vector3(0.19, 0.69, 0.16), Vector3(0.25, 0.31, 0.26), Color("b0fb80"))
 elif tank:
  _ball(body, Vector3(-0.39, 0.49, 0.25), Vector3(0.48, 0.66, 0.20), GOLD)
  _ball(body, Vector3(-0.39, 0.49, 0.35), Vector3(0.37, 0.53, 0.13), color)
  _ball(body, Vector3(-0.39, 0.49, 0.42), Vector3(0.13, 0.13, 0.09), GOLD)
 else:
  var blade := _ball(figure.hand, Vector3(0.18, 0.18, 0.17), Vector3(0.17, 0.76, 0.12), Color("e6f4f4"), 7)
  blade.rotation.z = -0.30
  _box(figure.hand, Vector3(0.10, -0.10, 0.17), Vector3(0.29, 0.08, 0.12), GOLD)

func _create_boss(parent: Node3D, at: Vector3) -> void:
 var figure := _new_fighter(parent, at, -0.5, 1.41)
 var body := figure.rig
 var plum := Color("795caa")
 var violet := Color("a181c9")
 for x in [-0.25, 0.25]:
  _ball(body, Vector3(x, 0.16, 0.10), Vector3(0.43, 0.33, 0.53), Color("4b416e"))
 _ball(body, Vector3(0, 0.60, 0), Vector3(1.08, 1.05, 0.64), plum)
 _ball(body, Vector3(0, 0.67, 0.24), Vector3(0.72, 0.71, 0.34), violet)
 _ball(body, Vector3(0, 1.27, 0), Vector3(1.09, 0.91, 0.73), plum)
 _ball(body, Vector3(0, 1.15, 0.26), Vector3(0.75, 0.34, 0.32), Color("65518b"))
 _face(body, 1.31, 0.362, 0.18, Color("ffdc93"), 0.139)
 for side in [-1, 1]:
  var horn := _cylinder(body, Vector3(0.37 * side, 1.72, 0.01), 0.015, 0.13, 0.48, Color("ffe2aa"), 9)
  horn.rotation.z = -0.53 * side
  _ball(body, Vector3(0.5 * side, 0.83, -0.02), Vector3(0.47, 0.50, 0.45), violet)
 _ball(body, Vector3(-0.56, 0.52, 0.16), Vector3(0.44, 0.51, 0.41), plum)
 figure.hand = Node3D.new()
 figure.hand.position = Vector3(0.53, 0.73, 0.09)
 body.add_child(figure.hand)
 _ball(figure.hand, Vector3(0.11, -0.25, 0.08), Vector3(0.48, 0.57, 0.48), plum)
 _ball(figure.hand, Vector3(0.12, -0.36, 0.25), Vector3(0.44, 0.23, 0.22), violet)

func _face(parent: Node3D, height: float, z: float, spacing: float, color: Color, size: float) -> void:
 for side in [-1, 1]:
  _ball(parent, Vector3(spacing * side, height, z), Vector3(size, size * 1.35, 0.055), color, 9)
  _ball(parent, Vector3(spacing * side + 0.01, height + 0.018, z + 0.026), Vector3(0.022, 0.025, 0.014), Color("fffae8"), 6)

func _mesh(parent: Node3D, shape: Mesh, position: Vector3, color: Color) -> MeshInstance3D:
 if not _materials.has(color):
  var material := StandardMaterial3D.new()
  material.albedo_color = color
  material.roughness = 0.83
  material.metallic_specular = 0.21
  if color == Color("b4ff8e"):
   material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  _materials[color] = material
 var instance := MeshInstance3D.new()
 instance.mesh = shape
 instance.material_override = _materials[color]
 instance.position = position
 parent.add_child(instance)
 return instance

func _box(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
 var shape := BoxMesh.new()
 shape.size = size
 return _mesh(parent, shape, position, color)

func _cylinder(parent: Node3D, position: Vector3, top: float, bottom: float, height: float, color: Color, sides := 24) -> MeshInstance3D:
 var shape := CylinderMesh.new()
 shape.top_radius = top
 shape.bottom_radius = bottom
 shape.height = height
 shape.radial_segments = sides
 return _mesh(parent, shape, position, color)

func _ball(parent: Node3D, position: Vector3, dimensions: Vector3, color: Color, sides := 12) -> MeshInstance3D:
 var shape := SphereMesh.new()
 shape.radial_segments = sides
 shape.rings = 6
 var instance := _mesh(parent, shape, position, color)
 instance.scale = dimensions
 return instance

func _process(delta: float) -> void:
 _elapsed += delta
 if _last_boss_hp > combat.boss_hp:
  _boss_hit = 0.18
  _last_boss_hp = combat.boss_hp
 _boss_hit = maxf(0.0, _boss_hit - delta)
 for i in range(_fighters.size()):
  var figure := _fighters[i]
  var boss := i == combat.party.size()
  var phase := _elapsed * 3.8 + float(i) * 1.7
  var hit := _boss_hit if boss else maxf(0.0, combat.party[i].impact_until - combat.time)
  var healing := not boss and combat.party[i].heal_until > combat.time
  figure.rig.position.y = figure.rest_height + (sin(phase) + 1.0) * (0.023 if boss else 0.044)
  figure.rig.rotation.z = sin(phase) * 0.037 + sin(hit * 36.0) * hit * 0.28
  figure.hand.rotation.z = sin(phase * 0.71) * 0.24
  figure.heal_ring.visible = healing
  if healing:
   var progress := 1.0 - (combat.party[i].heal_until - combat.time) / 0.45
   figure.heal_ring.scale = Vector3.ONE * (0.8 + progress * 0.85)
