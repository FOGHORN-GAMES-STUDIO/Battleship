class_name BoardModel
extends RefCounted

const C = preload("res://scripts/constants.gd")

## Grid cell values use C.CELL_*
var cells: Array = []
## Each ship: { cells: Array[Vector2i], hits: Dictionary, sunk: bool }
var ships: Array = []

func _init() -> void:
	clear()

func clear() -> void:
	cells.clear()
	ships.clear()
	for _y in C.GRID_SIZE:
		var row: Array = []
		row.resize(C.GRID_SIZE)
		row.fill(C.CELL_EMPTY)
		cells.append(row)

func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < C.GRID_SIZE and pos.y < C.GRID_SIZE

func get_cell(pos: Vector2i) -> int:
	if not in_bounds(pos):
		return -1
	return cells[pos.y][pos.x]

func set_cell(pos: Vector2i, value: int) -> void:
	if in_bounds(pos):
		cells[pos.y][pos.x] = value

func ship_cells(origin: Vector2i, length: int, horizontal: bool) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for i in length:
		if horizontal:
			result.append(origin + Vector2i(i, 0))
		else:
			result.append(origin + Vector2i(0, i))
	return result

func can_place(origin: Vector2i, length: int, horizontal: bool) -> bool:
	var positions := ship_cells(origin, length, horizontal)
	for pos in positions:
		if not in_bounds(pos):
			return false
		if get_cell(pos) != C.CELL_EMPTY:
			return false
		# Russian rules: ships may not touch, even diagonally
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n := pos + Vector2i(dx, dy)
				if not in_bounds(n):
					continue
				if get_cell(n) == C.CELL_SHIP:
					return false
	return true

func place_ship(origin: Vector2i, length: int, horizontal: bool) -> bool:
	if not can_place(origin, length, horizontal):
		return false
	var positions := ship_cells(origin, length, horizontal)
	var hits: Dictionary = {}
	for pos in positions:
		set_cell(pos, C.CELL_SHIP)
		hits[pos] = false
	ships.append({
		"cells": positions,
		"hits": hits,
		"sunk": false,
	})
	return true

func auto_place_fleet() -> void:
	clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for length in C.FLEET:
		var placed := false
		for _attempt in 200:
			var horizontal := rng.randi() % 2 == 0
			var max_x := C.GRID_SIZE - (length if horizontal else 1)
			var max_y := C.GRID_SIZE - (1 if horizontal else length)
			var origin := Vector2i(rng.randi_range(0, max_x), rng.randi_range(0, max_y))
			if place_ship(origin, length, horizontal):
				placed = true
				break
		if not placed:
			# Restart whole fleet if stuck
			auto_place_fleet()
			return

func remaining_ships() -> int:
	var count := 0
	for ship in ships:
		if not ship["sunk"]:
			count += 1
	return count

## Returns: "invalid" | "miss" | "hit" | "sunk"
func fire(pos: Vector2i) -> String:
	if not in_bounds(pos):
		return "invalid"
	var current := get_cell(pos)
	if current == C.CELL_MISS or current == C.CELL_HIT or current == C.CELL_SUNK:
		return "invalid"
	if current == C.CELL_EMPTY:
		set_cell(pos, C.CELL_MISS)
		return "miss"
	# Hit a ship
	set_cell(pos, C.CELL_HIT)
	for ship in ships:
		var ship_cells: Array = ship["cells"]
		if not ship_cells.has(pos):
			continue
		ship["hits"][pos] = true
		var all_hit := true
		for c in ship_cells:
			if not ship["hits"][c]:
				all_hit = false
				break
		if all_hit:
			ship["sunk"] = true
			for c in ship_cells:
				set_cell(c, C.CELL_SUNK)
			_mark_sunk_halo(ship_cells)
			return "sunk"
		return "hit"
	return "miss"

func _mark_sunk_halo(ship_cells: Array) -> void:
	for pos in ship_cells:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n: Vector2i = pos + Vector2i(dx, dy)
				if in_bounds(n) and get_cell(n) == C.CELL_EMPTY:
					set_cell(n, C.CELL_MISS)

func all_sunk() -> bool:
	if ships.is_empty():
		return false
	for ship in ships:
		if not ship["sunk"]:
			return false
	return true
