extends Node3D
class_name ImpactFX

## Explosao leve de esferas via Tween: sem shaders/particulas para manter simples.

static func burst(parent: Node, world_position: Vector3, color: Color, count: int = 8, spread: float = 2.0, lifetime: float = 0.35) -> void:
	if parent == null or not parent.is_inside_tree():
		return

	var root: Node3D = Node3D.new()
	parent.add_child(root)
	root.global_position = world_position

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i: int in count:
		var piece: MeshInstance3D = MeshInstance3D.new()
		var mesh: SphereMesh = SphereMesh.new()
		mesh.radius = 0.09
		mesh.height = 0.18
		mesh.material = mat
		piece.mesh = mesh
		root.add_child(piece)

		var dir: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(0.3, 1.0), randf_range(-1.0, 1.0)).normalized()
		var tween: Tween = piece.create_tween()
		tween.tween_property(piece, "position", dir * randf_range(spread * 0.4, spread), lifetime)
		tween.parallel().tween_property(piece, "scale", Vector3.ONE * 0.05, lifetime)

	var cleanup: Tween = root.create_tween()
	cleanup.tween_interval(lifetime + 0.05)
	cleanup.tween_callback(root.queue_free)
