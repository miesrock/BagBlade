## GridData: 背包网格的纯数据层，不含任何节点引用
class_name GridData
extends RefCounted

const ItemRes = preload("res://scripts/ItemResource.gd")

const GRID_SIZE = 8
const CELL_SIZE = 16  # 每格像素大小（原生分辨率下）

## grid[row][col] = { item: ItemResource, instance_id: int } or null
var grid: Array = []

## 已放置道具列表：{ item, rotation_steps, origin_row, origin_col, cells: [[r,c],...], current_durability }
var placed_items: Array = []

func _init() -> void:
	_clear_grid()

func _clear_grid() -> void:
	grid = []
	for r in range(GRID_SIZE):
		var row = []
		for c in range(GRID_SIZE):
			row.append(null)
		grid.append(row)

## 尝试放置道具，返回 true 成功，false 失败
func try_place(item, rotation_steps: int, origin_row: int, origin_col: int) -> bool:
	var layout = item.get_rotated_layout(rotation_steps)
	var cells = _get_cells(layout, origin_row, origin_col)
	if cells.is_empty():
		return false
	# 碰撞检测
	for cell in cells:
		var r = cell[0]
		var c = cell[1]
		if r < 0 or r >= GRID_SIZE or c < 0 or c >= GRID_SIZE:
			return false
		if grid[r][c] != null:
			return false
	# 放置
	var instance_id = placed_items.size()
	var dur = item.durability
	var entry = {
		"item": item,
		"rotation_steps": rotation_steps,
		"origin_row": origin_row,
		"origin_col": origin_col,
		"cells": cells,
		"current_durability": dur,
		"instance_id": instance_id
	}
	placed_items.append(entry)
	for cell in cells:
		grid[cell[0]][cell[1]] = entry
	return true

## 移除指定 instance_id 的道具
func remove_item(instance_id: int) -> void:
	for entry in placed_items:
		if entry["instance_id"] == instance_id:
			for cell in entry["cells"]:
				grid[cell[0]][cell[1]] = null
			placed_items.erase(entry)
			return

## 检查某格是否有道具
func get_entry_at(row: int, col: int):
	if row < 0 or row >= GRID_SIZE or col < 0 or col >= GRID_SIZE:
		return null
	return grid[row][col]

## 是否已有核心
func has_core() -> bool:
	for entry in placed_items:
		if entry["item"].is_core:
			return true
	return false

## 获取核心的格子列表
func get_core_cells() -> Array:
	for entry in placed_items:
		if entry["item"].is_core:
			return entry["cells"]
	return []

## 将 layout 转为实际 (row, col) 格子列表
func _get_cells(layout: Array, origin_row: int, origin_col: int) -> Array:
	var cells = []
	for r in range(layout.size()):
		for c in range(layout[r].size()):
			if layout[r][c] == 1:
				cells.append([origin_row + r, origin_col + c])
	return cells
