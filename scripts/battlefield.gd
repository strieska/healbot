extends Control

var elapsed := 0.0
var actors: Array[Node3D] = []
var arms: Array[Node3D] = []
var viewport: SubViewport

func _ready() -> void:
 clip_contents = true
 var container := SubViewportContainer.new()
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 container.stretch = true
 container.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(container)
 viewport = SubViewport.new()
 viewport.size = Vector2i(640, 360)
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 viewport.transparent_bg = false
 container.add_child(viewport)
 var world := Node3D.new()
 viewport.add_child(world)
 var environment := WorldEnvironment.new()
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("9ec5d0")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("c4d9d4")
 env.ambient_light_energy = 0.8
 environment.environment = env
 world.add_child(environment)
 var light := DirectionalLight3D.new()
 light.rotation_degrees = Vector3(-55, -35, 0)
 light.light_energy = 1.1
 world.add_child(light)
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 7.3
 camera.position = Vector3(0, 7, 11)
 world.add_child(camera)
 camera.look_at(Vector3(0, 0.6, 0))
 camera.current = true
 box(world, Vector3(0, -0.3, 0), Vector3(15, 0.5, 7), Color("55785f"))
 box(world, Vector3(0, -0.01, 0), Vector3(11, 0.12, 3.5), Color("aa9c78"))
 # Low-poly boulders and trees frame the arena.
 for spec in [[-6.0, -2.0], [-4.7, -2.6], [4.6, -2.5], [6.0, -1.7]]:
  tree(world, Vector3(spec[0], 0, spec[1]))
 for spec in [[-5.3, 1.7], [5.4, 1.5], [3.8, -1.9]]:
  ball(world, Vector3(spec[0], 0.25, spec[1]), 0.45, Color("87948a"))
 var colors := [Color("a884c7"), Color("468d83"), Color("bd8a58"), Color("6790ba")]
 for i in range(4):
  create_actor(world, Vector3(-3.8 + i * 0.85, 0, (i % 2) * 0.55 - 0.3), colors[i], false)
 create_actor(world, Vector3(3.0, 0, 0), Color("934e53"), true)

func material(color: Color) -> StandardMaterial3D:
 var mat := StandardMaterial3D.new()
 mat.albedo_color = color
 mat.roughness = 0.9
 return mat

func box(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 var mesh := BoxMesh.new()
 mesh.size = dimensions
 node.mesh = mesh
 node.material_override = material(color)
 node.position = pos
 parent.add_child(node)
 return node

func ball(parent: Node3D, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 var mesh := SphereMesh.new()
 mesh.radius = radius
 mesh.height = radius * 2
 mesh.radial_segments = 12
 mesh.rings = 6
 node.mesh = mesh
 node.material_override = material(color)
 node.position = pos
 parent.add_child(node)
 return node

func tree(parent: Node3D, pos: Vector3) -> void:
 box(parent, pos + Vector3(0, 0.6, 0), Vector3(0.25, 1.2, 0.25), Color("715c47"))
 ball(parent, pos + Vector3(0, 1.5, 0), 0.8, Color("47745c"))
 ball(parent, pos + Vector3(0.35, 1.4, 0), 0.55, Color("56866a"))

func create_actor(parent: Node3D, pos: Vector3, color: Color, boss: bool) -> void:
 var actor := Node3D.new()
 actor.position = pos
 if boss:
  actor.scale = Vector3.ONE * 1.45
 parent.add_child(actor)
 actors.append(actor)
 var dark := color.darkened(0.45)
 box(actor, Vector3(-0.15, 0.27, 0), Vector3(0.22, 0.55, 0.27), dark)
 box(actor, Vector3(0.15, 0.27, 0), Vector3(0.22, 0.55, 0.27), dark)
 box(actor, Vector3(0, 0.82, 0), Vector3(0.65, 0.65, 0.37), color)
 ball(actor, Vector3(0, 1.4, 0), 0.24, Color("ddb899") if not boss else Color("c9806c"))
 box(actor, Vector3(-0.36, 0.84, 0), Vector3(0.19, 0.55, 0.2), color.lightened(0.15))
 var arm := Node3D.new()
 arm.position = Vector3(0.35, 1.05, 0)
 actor.add_child(arm)
 box(arm, Vector3(0.05, -0.2, 0), Vector3(0.2, 0.52, 0.2), color.lightened(0.15))
 box(arm, Vector3(0.12, -0.45, 0), Vector3(0.07, 0.7, 0.07), Color("e4d8b7"))
 arms.append(arm)
 if boss:
  box(actor, Vector3(-0.18, 1.68, 0), Vector3(0.1, 0.3, 0.1), Color("ead6ab"))
  box(actor, Vector3(0.18, 1.68, 0), Vector3(0.1, 0.3, 0.1), Color("ead6ab"))

func _process(delta: float) -> void:
 elapsed += delta
 for i in range(actors.size()):
  actors[i].rotation_degrees.z = sin(elapsed * 3.0 + i) * 3.0
  arms[i].rotation_degrees.z = sin(elapsed * 5.0 + i * 1.3) * 28.0 - 20.0
