extends Node3D

var role := "StorySage"
var monster := false
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var walking := false
var stride := 0.0

func _ready() -> void:
	if monster and role != "StorySage":
		_build_monster()
		set_process(false)
		return
	var elder := role in ["StorySage", "StoryGrandpa"]
	var cloth := Color("#66513e") if elder else Color("#466667")
	var trim := Color("#aa906b")
	var skin := Color("#b58965")
	var boots := Color("#382b25")
	var grey := Color("#bcb4aa")
	_mesh(CylinderMesh.new(), self, Vector3(0, 0.85, 0), Vector3(0.53, 0.64, 0.38), cloth)
	_mesh(SphereMesh.new(), self, Vector3(0, 1.19, 0.06), Vector3(0.56, 0.53, 0.39), cloth)
	_mesh(CylinderMesh.new(), self, Vector3(0, 0.99, 0), Vector3(0.54, 0.085, 0.40), trim)
	_mesh(SphereMesh.new(), self, Vector3(0, 1.51, 0.14), Vector3(0.30, 0.39, 0.31), skin)
	if elder:
		_mesh(SphereMesh.new(), self, Vector3(0, 1.41, 0.25), Vector3(0.23, 0.28, 0.19), grey)
	_mesh(SphereMesh.new(), self, Vector3(0, 1.55, 0.285), Vector3(0.09, 0.10, 0.09), skin)
	for x in [-0.068, 0.068]:
		_mesh(SphereMesh.new(), self, Vector3(x, 1.58, 0.278), Vector3(0.04, 0.025, 0.02), boots)
	if elder:
		_mesh(CylinderMesh.new(), self, Vector3(0, 1.66, 0.13), Vector3(0.53, 0.042, 0.50), boots)
		var hat := CylinderMesh.new()
		hat.top_radius = 0.12
		hat.bottom_radius = 0.5
		_mesh(hat, self, Vector3(0, 1.73, 0.12), Vector3(0.48, 0.14, 0.44), trim)
	else:
		_mesh(SphereMesh.new(), self, Vector3(0, 1.65, 0.10), Vector3(0.33, 0.23, 0.34), boots)
	left_leg = _limb(Vector3(-0.13, 0.66, 0))
	right_leg = _limb(Vector3(0.13, 0.66, 0))
	for leg in [left_leg, right_leg]:
		_mesh(CapsuleMesh.new(), leg, Vector3(0, -0.27, 0), Vector3(0.19, 0.58, 0.20), cloth.darkened(0.18))
		_mesh(SphereMesh.new(), leg, Vector3(0, -0.59, 0.06), Vector3(0.20, 0.14, 0.32), boots)
	left_arm = _limb(Vector3(-0.24, 1.21, 0.06))
	right_arm = _limb(Vector3(0.24, 1.21, 0.06))
	for arm in [left_arm, right_arm]:
		_mesh(CapsuleMesh.new(), arm, Vector3(0, -0.19, 0), Vector3(0.18, 0.46, 0.20), cloth)
		_mesh(SphereMesh.new(), arm, Vector3(0, -0.42, 0.015), Vector3(0.12, 0.15, 0.13), skin)

func _build_monster() -> void:
	var hide_color := Color("#785385") if role.begins_with("Boss") else Color("#627652")
	_mesh(SphereMesh.new(), self, Vector3(0, 0.63, 0), Vector3(0.94, 1.12, 0.64), hide_color)
	for side in [-1.0, 1.0]:
		_mesh(SphereMesh.new(), self, Vector3(side * 0.27, 0.15, 0.04), Vector3(0.31, 0.30, 0.41), hide_color.darkened(0.35))
		_mesh(SphereMesh.new(), self, Vector3(side * 0.17, 0.82, 0.28), Vector3(0.12, 0.14, 0.10), Color("#ffe5a2"))
		var horn := CylinderMesh.new()
		horn.top_radius = 0.0
		horn.bottom_radius = 0.5
		_mesh(horn, self, Vector3(side * 0.28, 1.2, 0), Vector3(0.19, 0.38, 0.19), Color("#c5b4a4"))

func set_walking(active: bool) -> void:
	walking = active

func _process(delta: float) -> void:
	if walking:
		stride += delta * 8.0
	var swing := sin(stride) * 0.42 if walking else 0.0
	left_leg.rotation.x = lerpf(left_leg.rotation.x, swing, minf(delta * 15.0, 1.0))
	right_leg.rotation.x = -left_leg.rotation.x
	left_arm.rotation.x = -left_leg.rotation.x * 0.6
	right_arm.rotation.x = left_leg.rotation.x * 0.6

func _limb(origin: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = origin
	add_child(pivot)
	return pivot

func _mesh(shape: PrimitiveMesh, parent: Node3D, origin: Vector3, size: Vector3, color: Color) -> void:
	# The primitive defaults to a different height depending on its shape.
	if shape is CylinderMesh:
		shape.height = 1.0
	elif shape is CapsuleMesh:
		shape.height = 1.0
	var part := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.94
	part.material_override = material
	part.mesh = shape
	part.position = origin
	part.scale = size
	parent.add_child(part)
