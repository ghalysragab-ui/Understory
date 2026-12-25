extends RefCounted
## Cross sections of the unadorned walker. In metres, from bottom to top:
## height, half width, half depth and forward/back offset. Limb sections
## run from the distal joint (0) to the proximal joint (1).
const SECTIONS := {
	"torso":
	[
		[-0.095, 0, 0, 0],
		[-0.082, 0.142, 0.095, 0.016],
		[0, 0.175, 0.13, 0.014],
		[0.12, 0.145, 0.108, 0],
		[0.21, 0.149, 0.11, 0],
		[0.37, 0.188, 0.124, -0.012],
		[0.455, 0.202, 0.12, -0.009],
		[0.515, 0.213, 0.091, 0],
		[0.551, 0.146, 0.085, 0.008],
		[0.582, 0.066, 0.071, 0.006],
		[0.598, 0, 0, 0]
	],
	"head":
	[
		[-0.148, 0, 0, 0],
		[-0.127, 0.063, 0.073, 0.02],
		[-0.048, 0.068, 0.079, 0.012],
		[-0.025, 0.081, 0.112, -0.012],
		[0.072, 0.095, 0.114, -0.011],
		[0.137, 0.082, 0.098, 0],
		[0.17, 0.052, 0.07, 0],
		[0.18, 0, 0, 0]
	],
	"thigh":
	[
		[-0.128, 0, 0, -0.008],
		[-0.065, 0.059, 0.062, -0.008],
		[0.012, 0.066, 0.076, -0.008],
		[0.195, 0.071, 0.079, 0],
		[0.52, 0.089, 0.106, -0.008],
		[0.8, 0.098, 0.119, 0.009],
		[1.03, 0.092, 0.107, 0.016],
		[1.15, 0, 0, 0]
	],
	"shin":
	[
		[-0.07, 0, 0, 0],
		[0, 0.048, 0.053, 0],
		[0.15, 0.041, 0.048, 0.004],
		[0.49, 0.061, 0.074, 0.018],
		[0.69, 0.068, 0.079, 0.019],
		[0.92, 0.057, 0.062, 0.005],
		[1.02, 0.053, 0.059, 0],
		[1.12, 0, 0, 0]
	],
	"foot":
	[
		[0, 0, 0, 0],
		[0.002, 0.056, 0.13, 0.005],
		[0.013, 0.061, 0.14, 0],
		[0.03, 0.061, 0.139, 0],
		[0.036, 0.059, 0.136, 0],
		[0.064, 0.06, 0.132, 0],
		[0.078, 0.056, 0.117, 0.008],
		[0.1, 0.047, 0.075, 0.044],
		[0.137, 0.047, 0.055, 0.061],
		[0.145, 0, 0, 0.061]
	],
	"arm":
	[
		[-0.155, 0, 0, 0],
		[-0.065, 0.044, 0.047, 0],
		[0.08, 0.044, 0.047, 0],
		[0.44, 0.057, 0.066, -0.006],
		[0.81, 0.068, 0.068, 0],
		[0.99, 0.07, 0.072, 0],
		[1.13, 0.053, 0.059, 0],
		[1.2, 0, 0, 0]
	],
	"forearm":
	[
		[-0.07, 0, 0, 0],
		[0, 0.031, 0.038, 0],
		[0.18, 0.032, 0.039, 0],
		[0.65, 0.046, 0.056, 0],
		[0.84, 0.049, 0.054, 0],
		[1.01, 0.043, 0.045, 0],
		[1.12, 0, 0, 0]
	],
	"hand":
	[
		[-0.17, 0, 0, 0.019],
		[-0.157, 0.018, 0.03, 0.018],
		[-0.117, 0.024, 0.045, 0.009],
		[-0.075, 0.031, 0.049, 0],
		[-0.033, 0.029, 0.048, 0],
		[0.006, 0.029, 0.036, 0],
		[0.024, 0, 0, 0]
	],
	"thumb":
	[
		[-0.074, 0, 0, 0],
		[-0.066, 0.012, 0.014, 0],
		[-0.045, 0.014, 0.016, 0],
		[-0.009, 0.021, 0.02, 0],
		[0.012, 0, 0, 0]
	],
}
const SIDES := 16
var material := ShaderMaterial.new()
var meshes := {}


func _init():
	material.shader = preload("res://player.gdshader")


func attach(parent: Node3D, part: String) -> MeshInstance3D:
	if not meshes.has(part):
		meshes[part] = _shape(part)
	var piece := MeshInstance3D.new()
	piece.mesh = meshes[part]
	piece.material_override = material
	parent.add_child(piece)
	return piece


func _shape(part: String) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = SECTIONS[part]
	for j in rings.size():
		var ring: Array = rings[j]
		for i in SIDES:
			var a := TAU * i / SIDES
			var x := cos(a)
			var z := sin(a)
			if part == "foot":
				# Broad toe box and narrower heel.
				x = signf(x) * pow(absf(x), 0.68) * (0.96 - z * 0.15)
				z = signf(z) * pow(absf(z), 0.76)
			surface.add_vertex(Vector3(x * ring[1], ring[0], z * ring[2] + ring[3]))
			if j == 0:
				continue
			var k := j * SIDES + i
			var next := j * SIDES + (i + 1) % SIDES
			for index in [k - SIDES, next - SIDES, next, k - SIDES, next, k]:
				surface.add_index(index)
	surface.generate_normals()
	return surface.commit()
