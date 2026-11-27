class_name AIPlayer
extends RefCounted

const C = preload("res://scripts/constants.gd")

enum Difficulty { EASY, MEDIUM, HARD }

## Hunt / target AI for Sea Battle with difficulty tiers.
var difficulty: int = Difficulty.MEDIUM
var _rng := RandomNumberGenerator.new()
var _shots: Dictionary = {}
var _targets: Array[Vector2i] = []
var _hits_streak: Array[Vector2i] = []
var _remaining: Array[int] = []

func _init() -> void:
	_rng.randomize()
	_remaining = C.FLEET.duplicate()

func reset() -> void:
	_shots.clear()
	_targets.clear()
	_hits_streak.clear()
	_remaining = C.FLEET.duplicate()

func set_difficulty(level: int) -> void:
	difficulty = clampi(level, Difficulty.EASY, Difficulty.HARD)

func choose_shot(enemy) -> Vector2i:
	_sync_blocked(enemy)
	var cleaned: Array[Vector2i] = []
	for p in _targets:
		if not _shots.has(p) and enemy.in_bounds(p) and not _is_blocked(enemy, p):
			cleaned.append(p)
	_targets = cleaned

	var shot: Vector2i
	# Easy: often ignore target queue and shoot randomly.
	if difficulty == Difficulty.EASY and not _targets.is_empty() and _rng.randf() < 0.55:
		shot = _random_hunt(enemy, false)
	elif not _targets.is_empty():
		if difficulty == Difficulty.EASY:
			var idx: int = _rng.randi_range(0, _targets.size() - 1)
			shot = _targets[idx]
			_targets.remove_at(idx)
		else:
			shot = _targets.pop_front()
	else:
		shot = _random_hunt(enemy, difficulty != Difficulty.EASY)

	_shots[shot] = true
	return shot

func notify_result(pos: Vector2i, result: String, enemy) -> void:
	if result == "miss":
		return
	if result == "sunk":
		_note_sunk(pos, enemy)
		_hits_streak.clear()
		_targets.clear()
		return
	if result == "hit":
		_hits_streak.append(pos)
		if difficulty == Difficulty.EASY and _rng.randf() < 0.35:
			return
		_queue_neighbors(pos, enemy)
		if _hits_streak.size() >= 2:
			_prioritize_line(enemy)

func _note_sunk(pos: Vector2i, enemy) -> void:
	var length := 1
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for dir in dirs:
		var p: Vector2i = pos + dir
		while enemy.in_bounds(p) and enemy.get_cell(p) == C.CELL_SUNK:
			length += 1
			p += dir
	var idx := _remaining.find(length)
	if idx >= 0:
		_remaining.remove_at(idx)
	elif not _remaining.is_empty():
		_remaining.sort()
		_remaining.pop_back()

func _queue_neighbors(pos: Vector2i, enemy) -> void:
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for dir in dirs:
		var n: Vector2i = pos + dir
		if enemy.in_bounds(n) and not _shots.has(n) and n not in _targets and not _is_blocked(enemy, n):
			_targets.append(n)

func _prioritize_line(enemy) -> void:
	if _hits_streak.size() < 2:
		return
	var a: Vector2i = _hits_streak[_hits_streak.size() - 2]
	var b: Vector2i = _hits_streak[_hits_streak.size() - 1]
	var delta: Vector2i = b - a
	if abs(delta.x) + abs(delta.y) != 1:
		return
	var preferred: Array[Vector2i] = []
	var axis: Vector2i = delta
	for origin in _hits_streak:
		for sign in [-1, 1]:
			var cand: Vector2i = origin + axis * sign
			if enemy.in_bounds(cand) and not _shots.has(cand) and not _is_blocked(enemy, cand) and cand not in preferred:
				preferred.append(cand)
	if difficulty == Difficulty.HARD:
		_targets = preferred.duplicate()
		return
	var rest: Array[Vector2i] = []
	for t in _targets:
		if t not in preferred:
			rest.append(t)
	_targets = preferred + rest

func _random_hunt(enemy, use_parity: bool) -> Vector2i:
	if difficulty == Difficulty.HARD:
		var best: Vector2i = _probability_shot(enemy)
		if best.x >= 0:
			return best
	var parity_candidates: Array[Vector2i] = []
	var any_candidates: Array[Vector2i] = []
	for y in C.GRID_SIZE:
		for x in C.GRID_SIZE:
			var p := Vector2i(x, y)
			if _shots.has(p) or _is_blocked(enemy, p):
				continue
			any_candidates.append(p)
			if (x + y) % 2 == 0:
				parity_candidates.append(p)
	var pool: Array[Vector2i] = any_candidates
	if use_parity and not parity_candidates.is_empty():
		pool = parity_candidates
	if pool.is_empty():
		return Vector2i.ZERO
	return pool[_rng.randi_range(0, pool.size() - 1)]

func _probability_shot(enemy) -> Vector2i:
	var best_score := 0
	var best_cells: Array[Vector2i] = []
	var lengths: Array = _remaining if not _remaining.is_empty() else C.FLEET
	for y in C.GRID_SIZE:
		for x in C.GRID_SIZE:
			var p := Vector2i(x, y)
			if _shots.has(p) or _is_blocked(enemy, p):
				continue
			var score := 0
			for ship_len in lengths:
				score += _fits_through(enemy, p, int(ship_len), true)
				score += _fits_through(enemy, p, int(ship_len), false)
			if score <= 0:
				continue
			if score > best_score:
				best_score = score
				best_cells = [p]
			elif score == best_score:
				best_cells.append(p)
	if best_cells.is_empty():
		return Vector2i(-1, -1)
	return best_cells[_rng.randi_range(0, best_cells.size() - 1)]

func _fits_through(enemy, pivot: Vector2i, ship_len: int, horizontal: bool) -> int:
	var count := 0
	for offset in range(ship_len):
		var ok := true
		for i in range(ship_len):
			var p: Vector2i
			if horizontal:
				p = Vector2i(pivot.x - offset + i, pivot.y)
			else:
				p = Vector2i(pivot.x, pivot.y - offset + i)
			if not enemy.in_bounds(p) or _shots.has(p) or _is_blocked(enemy, p):
				ok = false
				break
		if not ok:
			continue
		var min_x: int = pivot.x - offset if horizontal else pivot.x
		var max_x: int = min_x + (ship_len - 1 if horizontal else 0)
		var min_y: int = pivot.y if horizontal else pivot.y - offset
		var max_y: int = min_y + (0 if horizontal else ship_len - 1)
		if pivot.x >= min_x and pivot.x <= max_x and pivot.y >= min_y and pivot.y <= max_y:
			count += 1
	return count

func _sync_blocked(enemy) -> void:
	for y in C.GRID_SIZE:
		for x in C.GRID_SIZE:
			var p := Vector2i(x, y)
			var cell: int = enemy.get_cell(p)
			if cell == C.CELL_MISS or cell == C.CELL_SUNK or cell == C.CELL_HIT:
				_shots[p] = true

func _is_blocked(enemy, p: Vector2i) -> bool:
	var cell: int = enemy.get_cell(p)
	return cell == C.CELL_MISS or cell == C.CELL_HIT or cell == C.CELL_SUNK
