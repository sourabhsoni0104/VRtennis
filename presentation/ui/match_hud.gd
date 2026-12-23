class_name MatchHud
extends CanvasLayer

## The flat screen view of the match: score, calls and one line of help.
## A headset player reads the board beside the court instead.

const CALL_SECONDS: float = 1.7
const SAFE_SERVE_CHARGE: float = 0.78

var side_names: Array[String] = ["You", "Bot"]

var _cells: Array = []
var _serve_marks: Array[ColorRect] = []
var _name_labels: Array[Label] = []
var _call: Label
var _detail: Label
var _hint: Label
var _call_left: float = 0.0
var _power_back: ColorRect
var _power_fill: ColorRect


func _ready() -> void:
	_build_score()
	_build_calls()
	_build_power()


func _process(delta: float) -> void:
	_call_left = maxf(0.0, _call_left - delta)
	var alpha: float = clampf(_call_left / 0.25, 0.0, 1.0)
	_call.modulate.a = alpha
	_detail.modulate.a = alpha


func _build_score() -> void:
	var panel := PanelContainer.new()
	panel.name = "Score"
	panel.position = Vector2(24.0, 22.0)
	panel.add_theme_stylebox_override("panel", UiKit.fill(Color(UiKit.INK, 0.92), 3))
	add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	panel.add_child(rows)
	for side in range(2):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		rows.add_child(row)
		var mark := ColorRect.new()
		mark.color = UiKit.BALL
		mark.custom_minimum_size = Vector2(7.0, 46.0)
		row.add_child(mark)
		_serve_marks.append(mark)
		var name_label := UiKit.text(side_names[side], 28)
		name_label.custom_minimum_size.x = 132.0
		row.add_child(_padded(name_label, 14.0))
		_name_labels.append(name_label)
		var cells: Array[Label] = []
		for column in range(3):
			var last: bool = column == 2
			var cell := UiKit.text("0", 32, UiKit.INK if last else UiKit.CHALK, true)
			cell.custom_minimum_size = Vector2(62.0 if last else 42.0, 46.0)
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if last:
				cell.add_theme_stylebox_override("normal", UiKit.fill(UiKit.CHALK))
			row.add_child(cell)
			cells.append(cell)
		_cells.append(cells)


func _padded(child: Control, left: float) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", int(left))
	child.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	margin.add_child(child)
	return margin


func _build_calls() -> void:
	_call = _centred(UiKit.text("", 76, UiKit.CHALK, true), 0.13)
	_detail = _centred(UiKit.text("", 32), 0.245)
	_hint = _centred(UiKit.text("", 27), 0.90)
	for label in [_call, _detail, _hint]:
		label.add_theme_color_override("font_outline_color", Color(UiKit.INK, 0.85))
		label.add_theme_constant_override("outline_size", 10)


func _build_power() -> void:
	_power_back = _bar(self, Color(UiKit.INK, 0.8), 0.38, 0.62)
	_power_back.anchor_top = 0.865
	_power_back.anchor_bottom = 0.865
	_power_back.offset_bottom = 16.0
	_power_fill = _bar(_power_back, UiKit.BALL, 0.0, 0.0)
	_power_fill.anchor_bottom = 1.0
	var mark := _bar(_power_back, UiKit.CHALK, SAFE_SERVE_CHARGE, SAFE_SERVE_CHARGE)
	mark.anchor_bottom = 1.0
	mark.offset_right = 3.0
	_power_back.visible = false


func _bar(parent: Node, color: Color, left: float, right: float) -> ColorRect:
	var made := ColorRect.new()
	made.color = color
	made.anchor_left = left
	made.anchor_right = right
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


func _centred(label: Label, height: float) -> Label:
	label.anchor_right = 1.0
	label.anchor_top = height
	label.anchor_bottom = height
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func announce(call_text: String, detail: String = "") -> void:
	_call.text = call_text
	_detail.text = detail
	_call_left = CALL_SECONDS


## Shows how hard a held serve will be hit. Past the mark it may miss.
func serve_power(charge: float) -> void:
	_power_back.visible = charge >= 0.0
	_power_fill.anchor_right = clampf(charge, 0.0, 1.0)
	_power_fill.color = UiKit.BALL if charge <= SAFE_SERVE_CHARGE else Color(0.95, 0.42, 0.24)


func hint(message: String) -> void:
	_hint.text = message


func refresh(state: MatchState) -> void:
	for side in range(2):
		_name_labels[side].text = side_names[side]
		_serve_marks[side].color = (
			UiKit.BALL if not state.match_over and state.serving_side_index() == side else Color.TRANSPARENT
		)
		var cells: Array[Label] = _cells[side]
		cells[0].text = str(state.sets[side])
		cells[1].text = str(state.games[side])
		cells[2].text = Scoreboard.point_text(state, side)
