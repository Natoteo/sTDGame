extends Node3D
class_name GridView

const SimulationScript = preload("res://scripts/Simulation.gd")

const TILE_SIZE: float = 1.0
const FLOOR_HEIGHT: float = 0.04

var _sim: RefCounted
var _static_root: Node3D
var _items_root: Node3D
var _enemies_root: Node3D
var _effects_root: Node3D
var _last_revision: int = -1
var _belt_base_nodes: Array = []
var _belt_arrow_nodes: Array = []
var _tower_body: MeshInstance3D
var _tower_barrel: MeshInstance3D

var _mat_floor: StandardMaterial3D
var _mat_grid_line: StandardMaterial3D
var _mat_source: StandardMaterial3D
var _mat_belt_empty: StandardMaterial3D
var _mat_belt_flowing: StandardMaterial3D
var _mat_belt_stalled: StandardMaterial3D
var _mat_tower_empty: StandardMaterial3D
var _mat_tower_ready: StandardMaterial3D
var _mat_core: StandardMaterial3D
var _mat_item: StandardMaterial3D
var _mat_enemy: StandardMaterial3D
var _mat_enemy_low: StandardMaterial3D
var _mat_shot: StandardMaterial3D


func setup(sim: RefCounted) -> void:
	_sim = sim
	_make_materials()
	_static_root = Node3D.new()
	_static_root.name = "StaticTiles"
	add_child(_static_root)
	_items_root = Node3D.new()
	_items_root.name = "Items"
	add_child(_items_root)
	_enemies_root = Node3D.new()
	_enemies_root.name = "Enemies"
	add_child(_enemies_root)
	_effects_root = Node3D.new()
	_effects_root.name = "Effects"
	add_child(_effects_root)
	rebuild_static()
	update_view()


func update_view() -> void:
	if _sim == null:
		return
	if _sim.get_revision() != _last_revision:
		rebuild_static()
	_update_belt_materials()
	_update_tower_visual()
	_rebuild_items()
	_rebuild_enemies()
	_rebuild_effects()


func grid_to_world(grid_pos: Vector2) -> Vector3:
	var width: float = float(_sim.get_width())
	var height: float = float(_sim.get_height())
	return Vector3(
		(grid_pos.x - width * 0.5 + 0.5) * TILE_SIZE,
		0.0,
		(grid_pos.y - height * 0.5 + 0.5) * TILE_SIZE
	)


func world_to_tile(world_pos: Vector3) -> Vector2i:
	var width: float = float(_sim.get_width())
	var height: float = float(_sim.get_height())
	var x: int = int(floor(world_pos.x / TILE_SIZE + width * 0.5))
	var y: int = int(floor(world_pos.z / TILE_SIZE + height * 0.5))
	return Vector2i(x, y)


func rebuild_static() -> void:
	_clear_children(_static_root)
	_tower_body = null
	_tower_barrel = null
	_belt_base_nodes.clear()
	_belt_arrow_nodes.clear()
	_belt_base_nodes.resize(_sim.get_width() * _sim.get_height())
	_belt_arrow_nodes.resize(_sim.get_width() * _sim.get_height())
	for i: int in range(_belt_base_nodes.size()):
		_belt_base_nodes[i] = null
		_belt_arrow_nodes[i] = null

	for y: int in range(_sim.get_height()):
		for x: int in range(_sim.get_width()):
			_add_floor_tile(x, y)
			var tile_type: int = _sim.get_tile_type(x, y)
			match tile_type:
				SimulationScript.TileType.SOURCE:
					_add_source(x, y)
				SimulationScript.TileType.BELT:
					_add_belt(x, y)
				SimulationScript.TileType.TOWER:
					_add_tower(x, y)
				SimulationScript.TileType.CORE:
					_add_core(x, y)
	_add_grid_lines()
	_last_revision = _sim.get_revision()


func _make_materials() -> void:
	_mat_floor = _material(Color(0.13, 0.14, 0.15), Color.BLACK, 0.0)
	_mat_grid_line = _material(Color(0.24, 0.26, 0.28), Color.BLACK, 0.0)
	_mat_source = _material(Color(0.20, 0.48, 0.95), Color(0.05, 0.18, 0.45), 1.4)
	_mat_belt_empty = _material(Color(0.62, 0.10, 0.10), Color(0.42, 0.0, 0.0), 1.8)
	_mat_belt_flowing = _material(Color(0.12, 0.75, 0.22), Color(0.0, 0.55, 0.08), 2.0)
	_mat_belt_stalled = _material(Color(0.95, 0.76, 0.08), Color(0.55, 0.40, 0.0), 2.0)
	_mat_tower_empty = _material(Color(0.34, 0.34, 0.38), Color.BLACK, 0.0)
	_mat_tower_ready = _material(Color(0.90, 0.50, 0.16), Color(0.55, 0.22, 0.02), 1.5)
	_mat_core = _material(Color(0.28, 0.95, 1.00), Color(0.02, 0.42, 0.55), 2.4)
	_mat_item = _material(Color(1.0, 0.92, 0.22), Color(0.55, 0.38, 0.0), 1.5)
	_mat_enemy = _material(Color(0.90, 0.18, 0.12), Color.BLACK, 0.0)
	_mat_enemy_low = _material(Color(0.42, 0.05, 0.04), Color.BLACK, 0.0)
	_mat_shot = _material(Color(1.0, 0.82, 0.12), Color(0.8, 0.52, 0.0), 2.8)


func _material(albedo: Color, emission: Color, emission_energy: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = 0.82
	if emission != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = emission_energy
	return mat


func _add_floor_tile(x: int, y: int) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(TILE_SIZE * 0.94, FLOOR_HEIGHT, TILE_SIZE * 0.94)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat_floor
	node.position = grid_to_world(Vector2(float(x), float(y))) + Vector3(0.0, -FLOOR_HEIGHT * 0.5, 0.0)
	_static_root.add_child(node)


func _add_grid_lines() -> void:
	var width: float = float(_sim.get_width()) * TILE_SIZE
	var height: float = float(_sim.get_height()) * TILE_SIZE
	for x: int in range(_sim.get_width() + 1):
		var line: MeshInstance3D = _box(Vector3(0.025, 0.025, height), _mat_grid_line)
		line.position = Vector3((float(x) - float(_sim.get_width()) * 0.5) * TILE_SIZE, 0.025, 0.0)
		_static_root.add_child(line)
	for y: int in range(_sim.get_height() + 1):
		var line: MeshInstance3D = _box(Vector3(width, 0.025, 0.025), _mat_grid_line)
		line.position = Vector3(0.0, 0.027, (float(y) - float(_sim.get_height()) * 0.5) * TILE_SIZE)
		_static_root.add_child(line)


func _add_source(x: int, y: int) -> void:
	var node: MeshInstance3D = _box(Vector3(0.78, 0.36, 0.78), _mat_source)
	node.position = grid_to_world(Vector2(float(x), float(y))) + Vector3(0.0, 0.18, 0.0)
	_static_root.add_child(node)


func _add_belt(x: int, y: int) -> void:
	var base: MeshInstance3D = _box(Vector3(0.82, 0.11, 0.44), _mat_belt_empty)
	base.position = grid_to_world(Vector2(float(x), float(y))) + Vector3(0.0, 0.07, 0.0)
	base.rotation_degrees.y = _direction_yaw(_sim.get_tile_direction(x, y))
	_static_root.add_child(base)
	_belt_base_nodes[_flat_index(x, y)] = base

	var arrow_root: Node3D = Node3D.new()
	arrow_root.name = "BeltArrow_%d_%d" % [x, y]
	arrow_root.position = grid_to_world(Vector2(float(x), float(y))) + Vector3(0.0, 0.18, 0.0)
	arrow_root.rotation_degrees.y = _direction_yaw(_sim.get_tile_direction(x, y))
	_static_root.add_child(arrow_root)

	var shaft: MeshInstance3D = _box(Vector3(0.42, 0.055, 0.10), _mat_belt_empty)
	shaft.position = Vector3(-0.08, 0.0, 0.0)
	arrow_root.add_child(shaft)

	var head: MeshInstance3D = _box(Vector3(0.22, 0.065, 0.28), _mat_belt_empty)
	head.position = Vector3(0.24, 0.0, 0.0)
	arrow_root.add_child(head)
	_belt_arrow_nodes[_flat_index(x, y)] = arrow_root


func _add_tower(x: int, y: int) -> void:
	var body_mesh: CylinderMesh = CylinderMesh.new()
	body_mesh.top_radius = 0.34
	body_mesh.bottom_radius = 0.42
	body_mesh.height = 0.82
	_tower_body = MeshInstance3D.new()
	_tower_body.mesh = body_mesh
	_tower_body.material_override = _mat_tower_empty
	_tower_body.position = grid_to_world(Vector2(float(x), float(y))) + Vector3(0.0, 0.41, 0.0)
	_static_root.add_child(_tower_body)

	var marker_mesh: SphereMesh = SphereMesh.new()
	marker_mesh.radius = 0.15
	marker_mesh.height = 0.30
	var marker: MeshInstance3D = MeshInstance3D.new()
	marker.mesh = marker_mesh
	marker.material_override = _mat_item
	marker.position = grid_to_world(Vector2(float(x), float(y))) + Vector3(0.0, 0.98, 0.0)
	_static_root.add_child(marker)

	var barrel_mesh: CylinderMesh = CylinderMesh.new()
	barrel_mesh.top_radius = 0.055
	barrel_mesh.bottom_radius = 0.055
	barrel_mesh.height = 0.72
	_tower_barrel = MeshInstance3D.new()
	_tower_barrel.mesh = barrel_mesh
	_tower_barrel.material_override = _mat_tower_empty
	_static_root.add_child(_tower_barrel)


func _add_core(x: int, y: int) -> void:
	var base: MeshInstance3D = _box(Vector3(0.92, 0.22, 0.92), _mat_core)
	base.position = grid_to_world(Vector2(float(x), float(y))) + Vector3(0.0, 0.11, 0.0)
	_static_root.add_child(base)

	var crystal_mesh: SphereMesh = SphereMesh.new()
	crystal_mesh.radius = 0.48
	crystal_mesh.height = 0.96
	crystal_mesh.radial_segments = 8
	crystal_mesh.rings = 4
	var crystal: MeshInstance3D = MeshInstance3D.new()
	crystal.mesh = crystal_mesh
	crystal.material_override = _mat_core
	crystal.position = grid_to_world(Vector2(float(x), float(y))) + Vector3(0.0, 0.70, 0.0)
	crystal.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	_static_root.add_child(crystal)


func _update_belt_materials() -> void:
	for y: int in range(_sim.get_height()):
		for x: int in range(_sim.get_width()):
			var base_node: MeshInstance3D = _belt_base_nodes[_flat_index(x, y)]
			var arrow_node: Node3D = _belt_arrow_nodes[_flat_index(x, y)]
			if base_node == null:
				continue
			var mat: StandardMaterial3D = _belt_material_for_flow(_sim.get_belt_flow(x, y))
			base_node.material_override = mat
			if arrow_node != null:
				_set_material_recursive(arrow_node, mat)


func _belt_material_for_flow(flow: int) -> StandardMaterial3D:
	match flow:
		SimulationScript.BeltFlow.FLOWING:
			return _mat_belt_flowing
		SimulationScript.BeltFlow.STALLED:
			return _mat_belt_stalled
	return _mat_belt_empty


func _update_tower_visual() -> void:
	if _tower_body == null or _tower_barrel == null:
		return
	var ready: bool = _sim.tower_ammo() > 0
	_tower_body.material_override = _mat_tower_ready if ready else _mat_tower_empty
	_tower_barrel.material_override = _mat_shot if _sim.get_last_shot_ticks() > 0 else (_mat_tower_ready if ready else _mat_tower_empty)

	var tower_world: Vector3 = grid_to_world(_sim.get_tower_grid_position()) + Vector3(0.0, 0.78, 0.0)
	var target_world: Vector3 = grid_to_world(_sim.get_last_shot_target()) + Vector3(0.0, 0.38, 0.0)
	var direction: Vector3 = target_world - tower_world
	if direction.length() <= 0.01:
		direction = Vector3(0.0, 0.0, 1.0)
	var barrel_length: float = 0.72
	var barrel_center: Vector3 = tower_world + direction.normalized() * (barrel_length * 0.5)
	_tower_barrel.global_transform = Transform3D(_basis_from_y_axis(direction), barrel_center)


func _rebuild_items() -> void:
	_clear_children(_items_root)
	var positions: Array[Vector2i] = _sim.get_item_positions()
	for pos: Vector2i in positions:
		var mesh: SphereMesh = SphereMesh.new()
		mesh.radius = 0.20
		mesh.height = 0.40
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = _mat_item
		node.position = grid_to_world(Vector2(float(pos.x), float(pos.y))) + Vector3(0.0, 0.32, 0.0)
		_items_root.add_child(node)


func _rebuild_enemies() -> void:
	_clear_children(_enemies_root)
	for i: int in range(_sim.get_enemy_count()):
		var hp_ratio: float = _sim.get_enemy_hp_ratio(i)
		var mesh: CapsuleMesh = CapsuleMesh.new()
		mesh.radius = 0.18
		mesh.height = 0.68
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = _mat_enemy if hp_ratio > 0.35 else _mat_enemy_low
		node.position = grid_to_world(_sim.get_enemy_position(i)) + Vector3(0.0, 0.34, 0.0)
		_enemies_root.add_child(node)


func _rebuild_effects() -> void:
	_clear_children(_effects_root)
	if _sim.get_last_shot_ticks() <= 0:
		return
	var from_world: Vector3 = grid_to_world(_sim.get_tower_grid_position()) + Vector3(0.0, 0.82, 0.0)
	var to_world: Vector3 = grid_to_world(_sim.get_last_shot_target()) + Vector3(0.0, 0.38, 0.0)
	var direction: Vector3 = to_world - from_world
	var length: float = direction.length()
	if length <= 0.01:
		return

	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.045
	mesh.bottom_radius = 0.045
	mesh.height = length
	var beam: MeshInstance3D = MeshInstance3D.new()
	beam.mesh = mesh
	beam.material_override = _mat_shot
	beam.global_transform = Transform3D(_basis_from_y_axis(direction), (from_world + to_world) * 0.5)
	_effects_root.add_child(beam)


func _basis_from_y_axis(direction: Vector3) -> Basis:
	var y_axis: Vector3 = direction.normalized()
	var x_axis: Vector3 = Vector3.UP.cross(y_axis)
	if x_axis.length() <= 0.001:
		x_axis = Vector3.RIGHT.cross(y_axis)
	x_axis = x_axis.normalized()
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)


func _box(size: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	return node


func _set_material_recursive(node: Node, material: StandardMaterial3D) -> void:
	if node is MeshInstance3D:
		var mesh_node: MeshInstance3D = node
		mesh_node.material_override = material
	for child: Node in node.get_children():
		_set_material_recursive(child, material)


func _direction_yaw(direction: int) -> float:
	match direction:
		SimulationScript.Direction.RIGHT:
			return 0.0
		SimulationScript.Direction.LEFT:
			return 180.0
		SimulationScript.Direction.UP:
			return 90.0
		SimulationScript.Direction.DOWN:
			return -90.0
	return 0.0


func _flat_index(x: int, y: int) -> int:
	return y * _sim.get_width() + x


func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		child.queue_free()
