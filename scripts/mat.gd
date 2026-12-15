## mat.gd — tiny shared helpers for building primitive meshes.
## Everything in this prototype is made from Godot primitives + flat colours,
## so there are zero third-party assets to license (see ASSETS.md).
class_name Mat
extends RefCounted

## Flat-colour material. Materials are cheap; callers cache the ones they reuse.
static func solid(color: Color, roughness: float = 0.9, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

## Translucent material (mission beacons, marker rings).
static func ghost(color: Color, alpha: float = 0.35) -> StandardMaterial3D:
	var m := solid(Color(color.r, color.g, color.b, alpha), 0.4, 1.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	return m

## Add a box mesh under `parent`. With `collision=true` it also gets a
## StaticBody3D so the player / car bump into it (world layer 1).
static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material,
		node_name: String = "Box", collision: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	if collision:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		mi.add_child(body)
	return mi

## Add a cylinder mesh (trees, lamp posts, wheels, markers).
static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3,
		material: Material, node_name: String = "Cylinder", sides: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.material = material
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi

## Add a sphere mesh (heads, tree canopies, lamps).
static func sphere(parent: Node3D, radius: float, pos: Vector3, material: Material,
		node_name: String = "Sphere") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	mesh.material = material
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi

## Procedural building facade: a small window-grid texture generated in code
## (128x256, a few KB). Sharing 4 of these across every building keeps draw
## calls and texture memory tiny on a mid-range phone.
static func facade_texture(base: Color, lit_ratio: float, seed_value: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var img := Image.create(128, 256, false, Image.FORMAT_RGB8)
	img.fill(base)
	var cols := 6
	var rows := 12
	for cx in cols:
		for ry in rows:
			var lit := rng.randf() < lit_ratio
			var c := Color(1.0, 0.85, 0.55) if lit else Color(0.16, 0.20, 0.30)
			var x0 := 8 + cx * 20
			var y0 := 10 + ry * 20
			for px in range(x0, x0 + 12):
				for py in range(y0, y0 + 13):
					img.set_pixel(px, py, c)
	return ImageTexture.create_from_image(img)

static func facade_material(base: Color, lit_ratio: float, seed_value: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = facade_texture(base, lit_ratio, seed_value)
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m
