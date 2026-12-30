class_name AdventurerModel
extends Node3D

# Figures face local +Z. One unit is about half an adult character's height.
const GOLD := Color("dc9d43")
const LINEN := Color("fff0cb")
const LEATHER := Color("614052")
const STEEL := Color("bad1db")
const PUPIL := Color("332743")
const WOOD := Color("76474a")
const PALETTES := {
	"comp_001": [Color("347e9f"), Color("a64726"), Color("f5b88b")],
	"comp_002": [Color("3b9394"), Color("3a2730"), Color("a96e57")],
	"comp_003": [Color("358c88"), Color("e6ac52"), Color("f4bf96")],
	"comp_004": [Color("bc7f40"), Color("8c7d7e"), Color("c38165")],
	"comp_005": [Color("ba5c3a"), Color("953f31"), Color("ecab7f")],
	"comp_006": [Color("6847a6"), Color("442048"), Color("ce9179")],
	"comp_007": [Color("66934c"), Color("463036"), Color("aa7055")],
	"comp_008": [Color("5e569d"), Color("352942"), Color("e5ad97")],
}

var _right_arm: Node3D
var _orb: MeshInstance3D
var _cast_pose := 0.0
var _materials: Dictionary = {}
var _round_mesh: SphereMesh
var _box_mesh: BoxMesh

func build(member: Companion) -> void:
	var healer := member == null
	var id := "" if healer else member.id
	var tank := not healer and member.role == Companion.Role.TANK
	var robe := healer or id == "comp_006"
	var colors: Array = [Color("25845e"), Color("ac4d30"), Color("e6a483")] if healer else PALETTES.get(id, PALETTES["comp_005"])
	var cloth: Color = colors[0]
	var hair: Color = colors[1]
	var skin: Color = colors[2]
	var hip := 0.21 if healer else 0.23
	var shoulder := 0.27 if healer else (0.36 if tank else 0.31)
	_round_mesh = SphereMesh.new()
	_round_mesh.radial_segments = 16
	_round_mesh.rings = 10
	_box_mesh = BoxMesh.new()

	_legs(hip, cloth, healer, tank)
	_body(shoulder, hip, cloth, skin, healer, tank, robe)
	_head(id, cloth, hair, skin, healer)
	_arm(-1, shoulder, cloth, skin, healer, tank)
	var grip := _arm(1, shoulder, cloth, skin, healer, tank)
	if healer or id == "comp_006":
		_staff(grip, healer)
	elif id == "comp_007":
		_bow(grip)
	else:
		_sword(grip)
	if tank:
		_shield(cloth)

func animate(phase: float, casting: bool, delta: float) -> void:
	_cast_pose = move_toward(_cast_pose, 1.0 if casting else 0.0, delta * 4.0)
	_right_arm.rotation.z = sin(phase * 0.72) * 0.08 + _cast_pose * 0.43
	_right_arm.rotation.x = sin(phase * 0.41) * 0.05 - _cast_pose * 0.22
	if _orb != null:
		var pulse := 1.0 + _cast_pose * (0.19 + sin(phase * 3.0) * 0.11)
		_orb.scale = Vector3(0.13, 0.17, 0.12) * pulse

func _legs(hip: float, cloth: Color, healer: bool, tank: bool) -> void:
	var leggings := cloth.darkened(0.55) if healer else Color("39354b")
	for side in [-1, 1]:
		var x: float = hip * side * 0.57
		var foot := Vector3(x * 1.46, 0.11, 0.09 if side == 1 else -0.07)
		var knee := Vector3(x * 1.25, 0.58, foot.z + 0.035)
		var upper := Vector3(x, 1.13, -0.01)
		_limb(self, knee, upper, 0.106, 0.135, leggings)
		_ellipsoid(self, knee, Vector3(0.208, 0.224, 0.205), leggings)
		_limb(self, foot + Vector3(0, 0.015, 0), knee, 0.079, 0.105, LEATHER)
		_ellipsoid(self, foot + Vector3(0, -0.035, 0.06), Vector3(0.205, 0.17, 0.34), LEATHER.darkened(0.23))
		_limb(self, knee + Vector3(0, -0.08, 0), knee + Vector3(0, 0.02, 0), 0.103, 0.109, GOLD if healer else cloth)
		if tank:
			_ellipsoid(self, knee + Vector3(0, -0.02, 0.081), Vector3(0.21, 0.26, 0.075), STEEL)

func _body(shoulder: float, hip: float, cloth: Color, skin: Color, healer: bool, tank: bool, robe: bool) -> void:
	_loft([Vector3(0.99, hip * 0.86, 0.118), Vector3(1.11, hip, 0.145), Vector3(1.24, hip * 0.9, 0.132)], cloth.darkened(0.42))
	if healer:
		# Fitted sleeveless breastplate with a narrow strip at the waist and opaque leggings.
		_loft([Vector3(1.21, 0.163, 0.129), Vector3(1.32, 0.148, 0.12), Vector3(1.42, 0.18, 0.146)], skin)
		_loft([Vector3(1.33, 0.148, 0.125), Vector3(1.44, 0.184, 0.165), Vector3(1.62, 0.224, 0.171), Vector3(1.71, 0.185, 0.135), Vector3(1.76, 0.10, 0.101)], cloth)
		_loft([Vector3(1.327, 0.151, 0.129), Vector3(1.35, 0.154, 0.132)], GOLD)
		_stem(self, Vector3(0, 1.68, 0.144), Vector3(0, 1.44, 0.165), 0.013, GOLD)
		for side in [-1, 1]:
			_stem(self, Vector3(0, 1.53, 0.172), Vector3(0.106 * side, 1.626, 0.148), 0.012, GOLD)
	else:
		_loft([Vector3(1.17, hip * 0.89, 0.145), Vector3(1.34, hip * 0.91, 0.161), Vector3(1.62, shoulder * 0.94, 0.19), Vector3(1.73, shoulder * 0.92, 0.152), Vector3(1.81, 0.12, 0.11)], cloth)
		if tank:
			_ellipsoid(self, Vector3(0, 1.56, 0.139), Vector3(0.53, 0.37, 0.17), cloth.lightened(0.3))
			_stem(self, Vector3(-0.15, 1.66, 0.207), Vector3(0.15, 1.43, 0.207), 0.026, STEEL)
		elif not robe:
			_stem(self, Vector3(-0.16, 1.70, 0.154), Vector3(0.14, 1.21, 0.14), 0.033, LEATHER)
	_loft([Vector3(1.15, hip * 1.025, 0.149), Vector3(1.221, hip * 0.96, 0.15)], LEATHER)
	_gem(self, Vector3(0.022, 1.186, 0.161), Vector3(0.10, 0.071, 0.035), GOLD)
	if robe:
		for side in [-1, 1]:
			var leaf := PackedVector2Array([Vector2(0, 0), Vector2(0.145, -0.018), Vector2(0.155, -0.291), Vector2(0.105, -0.408), Vector2(-0.028, -0.267)])
			var panel := _panel(self, leaf, Vector3(side * 0.052, 1.17, 0.161), LINEN if healer else cloth.lightened(0.13))
			panel.scale.x = float(side)
			panel.rotation.y = side * 0.18
			panel.rotation.x = -0.15
			for i in range(leaf.size()):
				var a := leaf[i]
				var b := leaf[(i + 1) % leaf.size()]
				_stem(panel, Vector3(a.x, a.y, 0.008), Vector3(b.x, b.y, 0.008), 0.011, GOLD)
	elif tank:
		_box(self, Vector3(0, 1.016, 0.135), Vector3(0.21, 0.28, 0.033), cloth.lightened(0.17))
		_gem(self, Vector3(0, 1.04, 0.162), Vector3(0.10, 0.10, 0.026), GOLD)

func _head(id: String, cloth: Color, hair: Color, skin: Color, healer: bool) -> void:
	_ellipsoid(self, Vector3(0, 1.785, 0.0), Vector3(0.145, 0.17, 0.145), skin)
	_loft([Vector3(1.752, 0.111, 0.094), Vector3(1.796, 0.095, 0.09)], GOLD if healer else cloth.lightened(0.22))
	var head := Node3D.new()
	head.scale = Vector3.ONE * 0.87
	head.position.y = 1.79 * (1.0 - head.scale.y)
	add_child(head)
	_ellipsoid(head, Vector3(0, 1.991, 0.004), Vector3(0.327, 0.413, 0.30), hair.darkened(0.12))
	_ellipsoid(head, Vector3(0, 1.960, 0.061), Vector3(0.267, 0.342, 0.23), skin)
	_ellipsoid(head, Vector3(0, 1.916, 0.091), Vector3(0.208, 0.214, 0.18), skin)
	for side in [-1, 1]:
		var x: float = 0.064 * side
		_ellipsoid(head, Vector3(x, 1.976, 0.165), Vector3(0.051, 0.048, 0.029), LINEN)
		_ellipsoid(head, Vector3(x + 0.009, 1.976, 0.183), Vector3(0.023, 0.036, 0.015), Color("42705c") if healer else PUPIL)
		_stem(head, Vector3(x - 0.023, 2.013, 0.163), Vector3(x + 0.023, 2.018, 0.163), 0.010, hair.darkened(0.27))
		if healer:
			var ear_root := Vector3(side * 0.112, 1.958, 0.026)
			var ear_tip := Vector3(side * 0.232, 2.037, -0.022)
			_limb(head, ear_root, ear_tip, 0.038, 0.006, skin)
			_ellipsoid(head, ear_root.lerp(ear_tip, 0.52) + Vector3(0, -0.004, 0.013), Vector3(0.049, 0.022, 0.028), skin.darkened(0.15))
			_gem(head, ear_root + Vector3(side * 0.03, -0.026, 0.023), Vector3(0.028, 0.038, 0.014), GOLD)
		else:
			_ellipsoid(head, Vector3(side * 0.138, 1.943, 0.024), Vector3(0.062, 0.086, 0.066), skin)
	_ellipsoid(head, Vector3(0, 1.944, 0.18), Vector3(0.048, 0.061, 0.059), skin.lightened(0.07))
	_ellipsoid(head, Vector3(0, 1.888, 0.175), Vector3(0.053, 0.013, 0.021), skin.darkened(0.28))

	if id in ["comp_002", "comp_004"]:
		_ellipsoid(head, Vector3(0, 1.848, 0.114), Vector3(0.225, 0.236, 0.163), hair)
		_ellipsoid(head, Vector3(0, 1.904, 0.179), Vector3(0.136, 0.055, 0.055), hair.lightened(0.1))
	elif id == "comp_006":
		_limb(head, Vector3(0, 2.093, 0.0), Vector3(0.0, 2.121, 0.0), 0.267, 0.235, cloth.darkened(0.22))
		_limb(head, Vector3(0, 2.120, 0.0), Vector3(-0.09, 2.394, -0.062), 0.162, 0.009, cloth)
		_limb(head, Vector3(0, 2.117, 0.0), Vector3(-0.015, 2.159, -0.007), 0.163, 0.149, GOLD)
	elif id == "comp_007":
		_ellipsoid(head, Vector3(0, 2.085, 0.034), Vector3(0.344, 0.214, 0.331), cloth)
		_ellipsoid(head, Vector3(0.0, 2.059, 0.123), Vector3(0.39, 0.052, 0.261), cloth.darkened(0.23))
	else:
		var front_lock := _ellipsoid(head, Vector3(-0.061, 2.098, 0.109), Vector3(0.215, 0.137, 0.155), hair.lightened(0.11))
		front_lock.rotation.z = 0.38
		if healer:
			var braid_path: Array[Vector3] = [
				Vector3(-0.104, 2.071, -0.104), Vector3(-0.158, 1.997, -0.087),
				Vector3(-0.185, 1.92, -0.029), Vector3(-0.184, 1.836, 0.040),
				Vector3(-0.179, 1.751, 0.081), Vector3(-0.166, 1.666, 0.115),
			]
			for i in range(braid_path.size()):
				var width := 0.136 - i * 0.012
				var braid := _ellipsoid(head, braid_path[i], Vector3(width, 0.124, width), hair.lightened(0.10 if i % 2 == 0 else 0.0))
				braid.rotation.z = 0.44 if i % 2 == 0 else -0.44
			_gem(head, braid_path.back() - Vector3(0, 0.054, 0), Vector3(0.052, 0.049, 0.049), GOLD)
		elif id == "comp_003":
			for i in range(5):
				var braid := _ellipsoid(head, Vector3(-0.10 - i * 0.018, 1.98 - i * 0.074, -0.125 + i * 0.024), Vector3(0.14 - i * 0.016, 0.135 - i * 0.01, 0.126 - i * 0.016), hair.lightened(0.09 if i % 2 == 0 else 0.0))
				braid.rotation.z = 0.43 if i % 2 == 0 else -0.43
			_gem(head, Vector3(-0.181, 1.668, -0.026), Vector3(0.055, 0.066, 0.051), GOLD)
	if healer:
		_stem(head, Vector3(-0.096, 2.061, 0.146), Vector3(0.105, 2.059, 0.143), 0.012, GOLD)
		_gem(head, Vector3(0.016, 2.063, 0.163), Vector3(0.039, 0.047, 0.023), Color("8cea94"))

func _arm(side: int, shoulder: float, cloth: Color, skin: Color, healer: bool, tank: bool) -> Node3D:
	var arm := Node3D.new()
	arm.position = Vector3(side * shoulder * 0.93, 1.669, 0.0)
	add_child(arm)
	var elbow := Vector3(side * 0.078, -0.26, 0.028)
	var wrist := Vector3(side * 0.084, -0.425 if side == -1 else -0.365, 0.172 if side == -1 else 0.237)
	_limb(arm, Vector3.ZERO, elbow, 0.092, 0.064, skin if healer else cloth)
	_ellipsoid(arm, Vector3(side * 0.014, -0.032, 0), Vector3(0.184 if healer else 0.219, 0.193, 0.177), skin if healer else cloth.lightened(0.20))
	if tank:
		_ellipsoid(arm, Vector3(side * 0.035, 0.02, -0.012), Vector3(0.28, 0.19, 0.258), STEEL)
	_limb(arm, elbow, wrist, 0.071, 0.057, skin if healer else cloth.darkened(0.23))
	_ellipsoid(arm, elbow, Vector3(0.136, 0.139, 0.136), skin if healer else cloth.darkened(0.1))
	_limb(arm, elbow.lerp(wrist, 0.28), wrist, 0.069, 0.056, GOLD.darkened(0.13) if healer else LEATHER)
	_ellipsoid(arm, wrist, Vector3(0.112, 0.131, 0.115), skin if healer else LEATHER.darkened(0.16))
	var grip := Node3D.new()
	grip.position = wrist + Vector3(0, 0, 0.037)
	arm.add_child(grip)
	if side == 1:
		_right_arm = arm
	return grip

func _staff(grip: Node3D, healer: bool) -> void:
	_limb(grip, Vector3(0, -0.96, 0), Vector3(0, 0.69, 0.0), 0.034, 0.029, WOOD)
	_limb(grip, Vector3(0, 0.48, 0), Vector3(0, 0.59, 0), 0.041, 0.047, GOLD)
	var setting := TorusMesh.new()
	setting.inner_radius = 0.104
	setting.outer_radius = 0.132
	setting.rings = 14
	setting.ring_segments = 8
	var ring := _part(grip, setting, Vector3(0, 0.693, 0), GOLD)
	ring.rotation.x = PI * 0.5
	ring.scale.z = 1.13
	var light := Color("ffe28a") if healer else Color("dab2ff")
	_orb = _ellipsoid(grip, Vector3(0, 0.693, 0.014), Vector3(0.13, 0.17, 0.12), light, true)
	if healer:
		_box(grip, Vector3(0, 0.693, 0.076), Vector3(0.085, 0.027, 0.011), LINEN)
		_box(grip, Vector3(0, 0.693, 0.076), Vector3(0.027, 0.085, 0.011), LINEN)

func _sword(grip: Node3D) -> void:
	var sword := Node3D.new()
	sword.rotation.z = -0.35
	grip.add_child(sword)
	_limb(sword, Vector3(0, -0.14, 0), Vector3(0, 0.16, 0), 0.032, 0.035, WOOD)
	_ellipsoid(sword, Vector3(0, -0.147, 0), Vector3(0.096, 0.077, 0.073), GOLD)
	_box(sword, Vector3(0, 0.12, 0), Vector3(0.226, 0.05, 0.072), GOLD)
	var blade := PackedVector2Array([Vector2(-0.057, 0), Vector2(0.057, 0), Vector2(0.045, 0.51), Vector2(0, 0.66), Vector2(-0.045, 0.51)])
	_panel(sword, blade, Vector3(0, 0.13, -0.01), STEEL)
	_stem(sword, Vector3(0, 0.15, 0), Vector3(0, 0.72, 0), 0.013, Color("f4fbff"))

func _bow(grip: Node3D) -> void:
	var curve := [Vector3(-0.05, -0.47, 0.04), Vector3(0.08, -0.26, 0.04), Vector3(0.12, 0, 0.04), Vector3(0.08, 0.26, 0.04), Vector3(-0.05, 0.47, 0.04)]
	for i in range(curve.size() - 1):
		_stem(grip, curve[i], curve[i + 1], 0.027, WOOD)
	_stem(grip, curve.front(), curve.back(), 0.009, LINEN)

func _shield(cloth: Color) -> void:
	var guard := Node3D.new()
	guard.position = Vector3(-0.45, 1.285, 0.249)
	guard.rotation.z = -0.12
	guard.rotation.y = -0.23
	add_child(guard)
	var outline := PackedVector2Array([Vector2(-0.22, 0.27), Vector2(0.22, 0.27), Vector2(0.20, -0.07), Vector2(0, -0.34), Vector2(-0.20, -0.07)])
	_panel(guard, outline, Vector3.ZERO, GOLD)
	var face := _panel(guard, outline, Vector3(0, 0, 0.016), cloth.darkened(0.21))
	face.scale = Vector3(0.86, 0.88, 1)
	_gem(guard, Vector3(0, -0.006, 0.028), Vector3(0.154, 0.184, 0.048), GOLD)

func _loft(profile: Array[Vector3], color: Color) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 12
	for row in range(profile.size() - 1):
		for i in range(sides):
			var a := TAU * float(i) / sides
			var b := TAU * float(i + 1) / sides
			for corner in [Vector2(0, a), Vector2(1, b), Vector2(1, a), Vector2(0, a), Vector2(0, b), Vector2(1, b)]:
				var ring := profile[row + int(corner.x)]
				var direction := Vector2(cos(corner.y), sin(corner.y))
				surface.set_normal(Vector3(direction.x / ring.y, 0, direction.y / ring.z).normalized())
				surface.add_vertex(Vector3(direction.x * ring.y, ring.x, direction.y * ring.z))
	_part(self, surface.commit(), Vector3.ZERO, color)

func _panel(parent: Node3D, shape: PackedVector2Array, at: Vector3, color: Color) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(shape):
		surface.set_normal(Vector3.BACK)
		surface.add_vertex(Vector3(shape[i].x, shape[i].y, 0))
	return _part(parent, surface.commit(), at, color, false, true)

func _stem(parent: Node3D, from: Vector3, to: Vector3, radius: float, color: Color) -> void:
	_limb(parent, from, to, radius, radius, color)

func _limb(parent: Node3D, from: Vector3, to: Vector3, bottom: float, top: float, color: Color) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.height = from.distance_to(to)
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.radial_segments = 10
	var direction := (to - from).normalized()
	var limb := _part(parent, shape, from.lerp(to, 0.5), color)
	limb.quaternion = Quaternion(Vector3.UP, direction)
	return limb

func _ellipsoid(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var part := _part(parent, _round_mesh, at, color, glow)
	part.scale = dimensions
	return part

func _box(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var part := _part(parent, _box_mesh, at, color)
	part.scale = dimensions
	return part

func _gem(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> void:
	var gem := _box(parent, at, dimensions * Vector3(0.707, 0.707, 1.0), color)
	gem.rotation.z = PI / 4.0

func _part(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, glow := false, double_sided := false) -> MeshInstance3D:
	var key := [color, glow, double_sided]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.78
		material.metallic_specular = 0.22
		if glow:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if double_sided:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = _materials[key]
	part.position = at
	parent.add_child(part)
	return part
