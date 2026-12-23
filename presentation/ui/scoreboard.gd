class_name Scoreboard
extends Node3D









const BOARD_WIDTH: float = 2.40
const BOARD_HEIGHT: float = 1.20
const VIEWPORT_WIDTH: int = 1024
const VIEWPORT_HEIGHT: int = 512

const PANEL_COLOR := Color(0.043, 0.055, 0.067)
const FRAME_COLOR := Color(0.086, 0.106, 0.125)
const TEXT_COLOR := Color(0.925, 0.937, 0.910)
const DIM_TEXT_COLOR := Color(0.522, 0.573, 0.596)
const SERVE_COLOR := Color(0.925, 0.804, 0.180)
const NAME_FONT_SIZE: int = 44
const SCORE_FONT_SIZE: int = 52
const LABEL_FONT_SIZE: int = 26




const COLUMN_WIDTHS: Array[float] = [104.0, 104.0, 250.0]
const COLUMN_CAPTIONS: Array[String] = ["SETS", "GAMES", "POINT"]



const ADVANTAGE_SHORT: String = "Ad"



const SIDE_OFFSET: float = 1.90
const BOARD_BASE_HEIGHT: float = 1.45
const POST_RADIUS: float = 0.045

var side_names: Array[String] = ["You", "Opponent"]

var _viewport: SubViewport
var _rows: Array[Dictionary] = []
var _status: Label


func _ready() -> void:
	_build_viewport()
	_build_surface()
	_build_stand()


func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(VIEWPORT_WIDTH, VIEWPORT_HEIGHT)
	_viewport.transparent_bg = false
	
	
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_viewport.disable_3d = true
	add_child(_viewport)

	var panel := ColorRect.new()
	panel.color = PANEL_COLOR
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewport.add_child(panel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for edge in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(edge, 26)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	column.add_child(_build_header())
	for side in range(2):
		var row := _build_row(side)
		column.add_child(row["node"] as Control)
		_rows.append(row)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	_status.add_theme_color_override("font_color", DIM_TEXT_COLOR)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)


func _build_header() -> Control:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	for column in range(COLUMN_CAPTIONS.size()):
		var label := Label.new()
		label.text = COLUMN_CAPTIONS[column]
		label.custom_minimum_size = Vector2(COLUMN_WIDTHS[column], 0.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
		label.add_theme_color_override("font_color", DIM_TEXT_COLOR)
		header.add_child(label)
	return header


func _build_row(side: int) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)

	var serve_dot := Label.new()
	serve_dot.text = ""
	serve_dot.custom_minimum_size = Vector2(28.0, 0.0)
	serve_dot.add_theme_font_size_override("font_size", SCORE_FONT_SIZE)
	serve_dot.add_theme_color_override("font_color", SERVE_COLOR)
	row.add_child(serve_dot)

	var name_label := Label.new()
	name_label.text = side_names[side]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	name_label.add_theme_color_override("font_color", TEXT_COLOR)
	row.add_child(name_label)

	var cells: Array[Label] = []
	for column in range(COLUMN_WIDTHS.size()):
		var cell := Label.new()
		cell.text = "0"
		cell.custom_minimum_size = Vector2(COLUMN_WIDTHS[column], 0.0)
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.clip_text = true
		cell.add_theme_font_size_override("font_size", SCORE_FONT_SIZE)
		cell.add_theme_color_override("font_color", TEXT_COLOR)
		row.add_child(cell)
		cells.append(cell)

	return {"node": row, "serve": serve_dot, "name": name_label, "cells": cells}


func _build_surface() -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(BOARD_WIDTH, BOARD_HEIGHT)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _viewport.get_texture()
	
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var screen := MeshInstance3D.new()
	screen.name = "Screen"
	screen.mesh = mesh
	screen.material_override = material
	screen.position = Vector3(0.0, BOARD_BASE_HEIGHT, 0.0)
	add_child(screen)

	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(BOARD_WIDTH + 0.10, BOARD_HEIGHT + 0.10, 0.06)
	var frame := MeshInstance3D.new()
	frame.name = "Frame"
	frame.mesh = frame_mesh
	frame.material_override = CourtMaterials.painted_metal(CourtMaterials.POST_GREEN)
	frame.position = Vector3(0.0, BOARD_BASE_HEIGHT, -0.04)
	add_child(frame)


func _build_stand() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = POST_RADIUS
	mesh.bottom_radius = POST_RADIUS
	mesh.height = BOARD_BASE_HEIGHT - BOARD_HEIGHT * 0.5
	mesh.radial_segments = CourtVisualConstants.POST_SIDES
	var stand := MeshInstance3D.new()
	stand.name = "Stand"
	stand.mesh = mesh
	stand.material_override = CourtMaterials.painted_metal(CourtMaterials.POST_GREEN)
	stand.position = Vector3(0.0, mesh.height * 0.5, -0.04)
	add_child(stand)



func place_beside_court(player_end_sign: float) -> void:
	position = Vector3(
		CourtVisualConstants.APRON_HALF_WIDTH - SIDE_OFFSET,
		0.0,
		player_end_sign * CourtConstants.SERVICE_LINE_DISTANCE
	)
	look_at(
		Vector3(0.0, BOARD_BASE_HEIGHT, player_end_sign * CourtConstants.HALF_COURT_LENGTH),
		Vector3.UP
	)
	
	
	rotate_object_local(Vector3.UP, PI)


func show_status(message: String) -> void:
	_status.text = message
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func refresh(state: MatchState) -> void:
	for side in range(2):
		var row: Dictionary = _rows[side]
		(row["name"] as Label).text = side_names[side]
		(row["serve"] as Label).text = (
			"●" if not state.match_over and state.serving_side_index() == side else ""
		)
		var cells: Array = row["cells"]
		(cells[0] as Label).text = str(state.sets[side])
		(cells[1] as Label).text = str(state.games[side])
		
		(cells[2] as Label).text = (
			point_text(state, side)
		)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


static func point_text(state: MatchState, side: int) -> String:
	if state.in_tiebreak:
		return str(state.points[side])
	var name: String = String(state.point_name(side))
	if name == "love":
		return "0"
	return ADVANTAGE_SHORT if name == String(CourtConstants.POINT_NAME_ADVANTAGE) else name
