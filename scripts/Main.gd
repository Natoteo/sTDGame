extends Node3D

const SimulationScript = preload("res://scripts/Simulation.gd")
const GridViewScript = preload("res://scripts/GridView.gd")
const FIXED_STEP: float = 0.1

var _sim: RefCounted
var _grid_view: Node3D
var _tick_accumulator: float = 0.0
var _hud_label: Label
var _camera: Camera3D


func _ready() -> void:
	_sim = SimulationScript.new()
	_create_world()
	_create_hud()
	_update_hud()


func _process(delta: float) -> void:
	_tick_accumulator += delta
	while _tick_accumulator >= FIXED_STEP:
		_sim.tick()
		_tick_accumulator -= FIXED_STEP
	_grid_view.update_view()
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			var tile: Vector2i = _mouse_to_tile(mouse_event.position)
			_sim.toggle_belt_at(tile.x, tile.y)
			_grid_view.update_view()
			get_viewport().set_input_as_handled()


func _create_world() -> void:
	_grid_view = GridViewScript.new()
	_grid_view.name = "GridView"
	add_child(_grid_view)
	_grid_view.setup(_sim)

	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.name = "Sun"
	light.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	light.light_energy = 2.2
	add_child(light)

	_camera = Camera3D.new()
	_camera.name = "FixedCamera"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 18.0
	_camera.position = Vector3(0.0, 12.0, 10.8)
	_camera.rotation_degrees = Vector3(-55.0, 0.0, 0.0)
	add_child(_camera)
	_camera.current = true


func _create_hud() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	_hud_label = Label.new()
	_hud_label.offset_left = 16.0
	_hud_label.offset_top = 12.0
	_hud_label.offset_right = 720.0
	_hud_label.offset_bottom = 88.0
	_hud_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(_hud_label)


func _update_hud() -> void:
	var state_text: String = ""
	if _sim.is_won():
		state_text = " | SIEG"
	elif _sim.is_lost():
		state_text = " | NIEDERLAGE"
	_hud_label.text = "Welle %d/%d | Munition %d | Core-HP %d/%d%s" % [
		_sim.current_wave(),
		_sim.total_waves(),
		_sim.tower_ammo(),
		_sim.core_hp(),
		_sim.core_max_hp(),
		state_text,
	]


func _mouse_to_tile(mouse_position: Vector2) -> Vector2i:
	var from: Vector3 = _camera.project_ray_origin(mouse_position)
	var direction: Vector3 = _camera.project_ray_normal(mouse_position)
	if abs(direction.y) < 0.001:
		return Vector2i(-1, -1)
	var distance: float = -from.y / direction.y
	var world_position: Vector3 = from + direction * distance
	return _grid_view.world_to_tile(world_position)



