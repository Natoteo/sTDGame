extends RefCounted
class_name Simulation

enum TileType { EMPTY, SOURCE, BELT, TOWER, CORE }
enum Direction { NONE, RIGHT, LEFT, UP, DOWN }
enum BeltFlow { EMPTY, FLOWING, STALLED }

const GRID_WIDTH: int = 15
const GRID_HEIGHT: int = 15
const TICKS_PER_SECOND: int = 10
const SOURCE_INTERVAL_TICKS: int = 6
const FLOW_MEMORY_TICKS: int = 5
const STALL_MEMORY_TICKS: int = 5
const TOTAL_WAVES: int = 3
const WAVE_PAUSE_TICKS: int = 28
const ENEMY_SPAWN_GAP_TICKS: int = 10
const TOWER_RANGE: float = 8.0
const TOWER_DAMAGE: int = 2
const TOWER_COOLDOWN_TICKS: int = 4
const TOWER_MAX_AMMO: int = 10
const CORE_MAX_HP: int = 10

const SOURCE_POS: Vector2i = Vector2i(7, 0)
const TOWER_POS: Vector2i = Vector2i(7, 6)
const CORE_POS: Vector2i = Vector2i(7, 7)
const ENEMY_SPAWNS: Array[Vector2] = [
	Vector2(0.0, 0.0),
	Vector2(7.0, 0.0),
	Vector2(14.0, 0.0),
	Vector2(14.0, 7.0),
	Vector2(14.0, 14.0),
	Vector2(7.0, 14.0),
	Vector2(0.0, 14.0),
	Vector2(0.0, 7.0),
]

class Tile:
	var type: int = TileType.EMPTY
	var direction: int = Direction.NONE
	var has_item: bool = false
	var flow_state: int = BeltFlow.EMPTY
	var flow_ticks: int = 0
	var stall_ticks: int = 0

	func _init(p_type: int = TileType.EMPTY, p_direction: int = Direction.NONE) -> void:
		type = p_type
		direction = p_direction


class Enemy:
	var spawn_position: Vector2 = Vector2.ZERO
	var travel_progress: float = 0.0
	var speed_per_tick: float = 0.05
	var hp: int = 4
	var max_hp: int = 4

	func _init(p_hp: int, p_speed_per_tick: float, p_spawn_position: Vector2) -> void:
		hp = p_hp
		max_hp = p_hp
		speed_per_tick = p_speed_per_tick
		spawn_position = p_spawn_position


var _tiles: Array[Tile] = []
var _enemies: Array[Enemy] = []
var _source_timer: int = 0
var _tower_ammo: int = 0
var _tower_cooldown: int = 0
var _core_hp: int = CORE_MAX_HP
var _active_wave: int = 0
var _wave_in_progress: bool = false
var _wave_spawn_remaining: int = 0
var _wave_spawn_timer: int = 0
var _pause_ticks_remaining: int = 10
var _won: bool = false
var _lost: bool = false
var _revision: int = 0
var _last_shot_ticks: int = 0
var _last_shot_target: Vector2 = Vector2(float(CORE_POS.x), float(CORE_POS.y))
var _spawn_cursor: int = 0


func _init() -> void:
	_reset_grid()


func tick() -> void:
	if _won or _lost:
		return

	_age_belt_flow()
	_spawn_source_item()
	_move_belt_items()
	_tick_waves()
	_tick_tower()
	_move_enemies()
	_last_shot_ticks = max(0, _last_shot_ticks - 1)

	if _core_hp <= 0:
		_core_hp = 0
		_lost = true


func get_width() -> int:
	return GRID_WIDTH


func get_height() -> int:
	return GRID_HEIGHT


func get_revision() -> int:
	return _revision


func get_tile_type(x: int, y: int) -> int:
	if not _is_inside(x, y):
		return TileType.EMPTY
	var tile: Tile = _tile_at(x, y)
	return tile.type


func get_tile_direction(x: int, y: int) -> int:
	if not _is_inside(x, y):
		return Direction.NONE
	var tile: Tile = _tile_at(x, y)
	return tile.direction


func get_belt_flow(x: int, y: int) -> int:
	if not _is_inside(x, y):
		return BeltFlow.EMPTY
	var tile: Tile = _tile_at(x, y)
	return tile.flow_state


func tower_ammo() -> int:
	return _tower_ammo


func core_hp() -> int:
	return _core_hp


func core_max_hp() -> int:
	return CORE_MAX_HP


func current_wave() -> int:
	return _active_wave


func total_waves() -> int:
	return TOTAL_WAVES


func is_won() -> bool:
	return _won


func is_lost() -> bool:
	return _lost


func get_last_shot_ticks() -> int:
	return _last_shot_ticks


func get_last_shot_target() -> Vector2:
	return _last_shot_target


func get_tower_grid_position() -> Vector2:
	return Vector2(float(TOWER_POS.x), float(TOWER_POS.y))


func get_item_positions() -> Array[Vector2i]:
	var positions: Array[Vector2i] = []
	for y: int in range(GRID_HEIGHT):
		for x: int in range(GRID_WIDTH):
			var tile: Tile = _tile_at(x, y)
			if tile.has_item:
				positions.append(Vector2i(x, y))
	return positions


func get_enemy_count() -> int:
	return _enemies.size()


func get_enemy_position(index: int) -> Vector2:
	if index < 0 or index >= _enemies.size():
		return Vector2.ZERO
	return _enemy_position(_enemies[index])


func get_enemy_hp_ratio(index: int) -> float:
	if index < 0 or index >= _enemies.size():
		return 0.0
	var enemy: Enemy = _enemies[index]
	return clamp(float(enemy.hp) / float(enemy.max_hp), 0.0, 1.0)


func toggle_belt_at(x: int, y: int) -> bool:
	if not _is_inside(x, y):
		return false
	var tile: Tile = _tile_at(x, y)
	if tile.type == TileType.EMPTY:
		tile.type = TileType.BELT
		tile.direction = _direction_toward_tower(x, y)
		tile.has_item = false
		_revision += 1
		return true
	if tile.type == TileType.BELT:
		tile.type = TileType.EMPTY
		tile.direction = Direction.NONE
		tile.has_item = false
		tile.flow_state = BeltFlow.EMPTY
		tile.flow_ticks = 0
		tile.stall_ticks = 0
		_revision += 1
		return true
	return false


func _reset_grid() -> void:
	_tiles.clear()
	for y: int in range(GRID_HEIGHT):
		for x: int in range(GRID_WIDTH):
			_tiles.append(Tile.new())

	_set_tile(SOURCE_POS.x, SOURCE_POS.y, TileType.SOURCE, Direction.DOWN)
	for y: int in range(SOURCE_POS.y + 1, TOWER_POS.y):
		_set_tile(SOURCE_POS.x, y, TileType.BELT, Direction.DOWN)
	_set_tile(TOWER_POS.x, TOWER_POS.y, TileType.TOWER, Direction.NONE)
	_set_tile(CORE_POS.x, CORE_POS.y, TileType.CORE, Direction.NONE)
	_revision += 1


func _set_tile(x: int, y: int, type: int, direction: int) -> void:
	var tile: Tile = _tile_at(x, y)
	tile.type = type
	tile.direction = direction
	tile.has_item = false
	tile.flow_state = BeltFlow.EMPTY
	tile.flow_ticks = 0
	tile.stall_ticks = 0


func _age_belt_flow() -> void:
	for tile: Tile in _tiles:
		if tile.type != TileType.BELT:
			continue
		tile.flow_ticks = max(0, tile.flow_ticks - 1)
		tile.stall_ticks = max(0, tile.stall_ticks - 1)
		if tile.stall_ticks > 0:
			tile.flow_state = BeltFlow.STALLED
		elif tile.flow_ticks > 0:
			tile.flow_state = BeltFlow.FLOWING
		else:
			tile.flow_state = BeltFlow.EMPTY


func _spawn_source_item() -> void:
	_source_timer -= 1
	if _source_timer > 0:
		return
	_source_timer = SOURCE_INTERVAL_TICKS

	var next_pos: Vector2i = SOURCE_POS + _direction_vector(Direction.DOWN)
	if not _is_inside(next_pos.x, next_pos.y):
		return

	var next_tile: Tile = _tile_at(next_pos.x, next_pos.y)
	if next_tile.type == TileType.BELT and not next_tile.has_item:
		next_tile.has_item = true
		_mark_flowing(next_pos.x, next_pos.y)


func _move_belt_items() -> void:
	var moves: Array[Vector2i] = []
	var removals: Array[Vector2i] = []
	var additions: Array[Vector2i] = []

	for y: int in range(GRID_HEIGHT - 1, -1, -1):
		for x: int in range(GRID_WIDTH - 1, -1, -1):
			var tile: Tile = _tile_at(x, y)
			if tile.type != TileType.BELT or not tile.has_item:
				continue

			var next_pos: Vector2i = Vector2i(x, y) + _direction_vector(tile.direction)
			if not _is_inside(next_pos.x, next_pos.y):
				_mark_stalled(x, y)
				continue

			var next_tile: Tile = _tile_at(next_pos.x, next_pos.y)
			if next_tile.type == TileType.BELT and not next_tile.has_item:
				removals.append(Vector2i(x, y))
				additions.append(next_pos)
				moves.append(Vector2i(x, y))
			elif next_tile.type == TileType.TOWER and _tower_ammo < TOWER_MAX_AMMO:
				removals.append(Vector2i(x, y))
				moves.append(Vector2i(x, y))
				_tower_ammo += 1
			else:
				_mark_stalled(x, y)

	for pos: Vector2i in removals:
		_tile_at(pos.x, pos.y).has_item = false
	for pos: Vector2i in additions:
		_tile_at(pos.x, pos.y).has_item = true
	for pos: Vector2i in moves:
		_mark_flowing(pos.x, pos.y)
	for pos: Vector2i in additions:
		_mark_flowing(pos.x, pos.y)


func _tick_waves() -> void:
	if _wave_in_progress:
		if _wave_spawn_remaining > 0:
			_wave_spawn_timer -= 1
			if _wave_spawn_timer <= 0:
				_spawn_enemy_for_wave(_active_wave)
				_wave_spawn_remaining -= 1
				_wave_spawn_timer = ENEMY_SPAWN_GAP_TICKS
		if _wave_spawn_remaining <= 0:
			_wave_in_progress = false
		return

	if _enemies.size() > 0:
		return

	if _active_wave >= TOTAL_WAVES:
		_won = true
		return

	_pause_ticks_remaining -= 1
	if _pause_ticks_remaining <= 0:
		_active_wave += 1
		_wave_spawn_remaining = _wave_count(_active_wave)
		_wave_spawn_timer = 0
		_wave_in_progress = true
		_pause_ticks_remaining = WAVE_PAUSE_TICKS


func _tick_tower() -> void:
	_tower_cooldown = max(0, _tower_cooldown - 1)
	if _tower_cooldown > 0 or _tower_ammo <= 0:
		return

	var target_index: int = _find_enemy_in_tower_range()
	if target_index == -1:
		return

	var enemy: Enemy = _enemies[target_index]
	enemy.hp -= TOWER_DAMAGE
	_tower_ammo -= 1
	_tower_cooldown = TOWER_COOLDOWN_TICKS
	_last_shot_ticks = 2
	_last_shot_target = _enemy_position(enemy)
	if enemy.hp <= 0:
		_enemies.remove_at(target_index)


func _move_enemies() -> void:
	for i: int in range(_enemies.size() - 1, -1, -1):
		var enemy: Enemy = _enemies[i]
		var reached_core: bool = _advance_enemy(enemy)
		if reached_core:
			_core_hp -= 1
			_enemies.remove_at(i)


func _advance_enemy(enemy: Enemy) -> bool:
	enemy.travel_progress += enemy.speed_per_tick
	return enemy.travel_progress >= enemy.spawn_position.distance_to(_core_position())


func _spawn_enemy_for_wave(wave: int) -> void:
	var spawn_position: Vector2 = ENEMY_SPAWNS[_spawn_cursor % ENEMY_SPAWNS.size()]
	_spawn_cursor += 1
	_enemies.append(Enemy.new(_wave_hp(wave), _wave_speed(wave), spawn_position))


func _wave_count(wave: int) -> int:
	match wave:
		1:
			return 5
		2:
			return 8
		3:
			return 12
	return 0


func _wave_hp(wave: int) -> int:
	match wave:
		1:
			return 4
		2:
			return 6
		3:
			return 9
	return 4


func _wave_speed(wave: int) -> float:
	match wave:
		1:
			return 0.045
		2:
			return 0.052
		3:
			return 0.060
	return 0.045


func _find_enemy_in_tower_range() -> int:
	var best_index: int = -1
	var best_progress: float = -1.0
	var tower_position: Vector2 = Vector2(float(TOWER_POS.x), float(TOWER_POS.y))
	for i: int in range(_enemies.size()):
		var position: Vector2 = _enemy_position(_enemies[i])
		if tower_position.distance_to(position) <= TOWER_RANGE and _enemies[i].travel_progress >= best_progress:
			best_index = i
			best_progress = _enemies[i].travel_progress
	return best_index


func _enemy_position(enemy: Enemy) -> Vector2:
	var from_point: Vector2 = enemy.spawn_position
	var to_point: Vector2 = _core_position()
	var segment_length: float = from_point.distance_to(to_point)
	if segment_length <= 0.001:
		return to_point
	return from_point.lerp(to_point, clamp(enemy.travel_progress / segment_length, 0.0, 1.0))


func _core_position() -> Vector2:
	return Vector2(float(CORE_POS.x), float(CORE_POS.y))


func _mark_flowing(x: int, y: int) -> void:
	var tile: Tile = _tile_at(x, y)
	if tile.type == TileType.BELT:
		tile.flow_ticks = FLOW_MEMORY_TICKS
		tile.stall_ticks = 0
		tile.flow_state = BeltFlow.FLOWING


func _mark_stalled(x: int, y: int) -> void:
	var tile: Tile = _tile_at(x, y)
	if tile.type == TileType.BELT:
		tile.stall_ticks = STALL_MEMORY_TICKS
		tile.flow_state = BeltFlow.STALLED


func _direction_toward_tower(x: int, y: int) -> int:
	var dx: int = TOWER_POS.x - x
	var dy: int = TOWER_POS.y - y
	if abs(dx) >= abs(dy):
		return Direction.RIGHT if dx >= 0 else Direction.LEFT
	return Direction.DOWN if dy >= 0 else Direction.UP


func _direction_vector(direction: int) -> Vector2i:
	match direction:
		Direction.RIGHT:
			return Vector2i(1, 0)
		Direction.LEFT:
			return Vector2i(-1, 0)
		Direction.UP:
			return Vector2i(0, -1)
		Direction.DOWN:
			return Vector2i(0, 1)
	return Vector2i.ZERO


func _tile_at(x: int, y: int) -> Tile:
	return _tiles[y * GRID_WIDTH + x]


func _is_inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < GRID_WIDTH and y < GRID_HEIGHT
