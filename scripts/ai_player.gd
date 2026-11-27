class_name AIPlayer
extends RefCounted

const C = preload("res://scripts/constants.gd")

## Hunt / target AI for Sea Battle
var _rng := RandomNumberGenerator.new()
var _shots: Dictionary = {}
var _targets: Array[Vector2i] = []
var _hits_streak: Array[Vector2i] = []

func _init() -> void:
	_rng.randomize()

func reset() -> void:
	_shots.clear()
	_targets.clear()
	_hits_streak.clear()

func choose_shot(enemy) -> Vector2i:
	var cleaned: Array[Vector2i] = []
	for p in _targets:
		if not _shots.has(p) and enemy.in_bounds(p):
			cleaned.append(p)
	_targets = cleaned

	var shot: Vector2i
	if not _targets.is_empty():
		shot = _targets.pop_front()
	else:
		shot = _random_hunt(enemy)

	_shots[shot] = true
	return shot

func notify_result(pos: Vector2i, result: String, enemy) -> void:
	if result == "miss":
		return
	if result == "sunk":
		_hits_streak.clear()
		_targets.clear()
		return
	if result == "hit":
		_hits_streak.append(pos)
		_queue_neighbors(pos, enemy)
		if _hits_streak.size() >= 2:
			_prioritize_line(enemy)

func _queue_neighbors(pos: Vector2i, enemy) -> void:
	var dirs: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for dir in dirs:
		var n: Vector2i = pos + dir
		if enemy.in_bounds(n) and not _shots.has(n) and n not in _targets:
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
	var origins: Array[Vector2i] = [a, b]
	for origin in origins:
		var n: Vector2i = origin + delta
		var p: Vector2i = origin - delta
		var cands: Array[Vector2i] = [n, p]
		for cand in cands:
			if enemy.in_bounds(cand) and not _shots.has(cand) and cand not in preferred:
				preferred.append(cand)
	var rest: Array[Vector2i] = []
	for t in _targets:
		if t not in preferred:
			rest.append(t)
	_targets = preferred + rest

func _random_hunt(enemy) -> Vector2i:
	var parity_candidates: Array[Vector2i] = []
	var any_candidates: Array[Vector2i] = []
	for y in C.GRID_SIZE:
		for x in C.GRID_SIZE:
			var p := Vector2i(x, y)
			if _shots.has(p):
				continue
			if enemy.get_cell(p) == C.CELL_MISS:
				_shots[p] = true
				continue
			any_candidates.append(p)
			if (x + y) % 2 == 0:
				parity_candidates.append(p)
	var pool := parity_candidates if not parity_candidates.is_empty() else any_candidates
	if pool.is_empty():
		return Vector2i.ZERO
	return pool[_rng.randi_range(0, pool.size() - 1)]
