class_name MatchMenu
extends CanvasLayer

## Choose a match, pause it, and see how it went.

signal start_requested(level: int, surface: int, sets: int)
signal resume_requested
signal marker_toggled(shown: bool)

const LEVELS: Array[String] = ["Beginner", "Club", "County", "Tour", "Champion"]
const SURFACES: Array[String] = ["Hard", "Clay", "Grass"]
const LENGTHS: Array = [["One set", 1], ["Best of three", 3]]
const CONTROLS: Array = [
	["W A S D", "Move"], ["Shift", "Sprint"], ["Mouse", "Aim left, right and up"], ["Left click", "Topspin"],
	["E", "Slice"], ["F", "Lob"], ["C", "Drop shot"], ["Space", "Hold to serve"], ["Q", "Split step as they hit"], ["Esc", "Pause"],
]

var level: int = 2
var surface: int = CourtGeometry.Surface.HARD
var sets: int = 1
var show_marker: bool = true

var _panel: VBoxContainer


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := ColorRect.new()
	back.color = Color(UiKit.INK, 0.90)
	back.anchor_bottom = 1.0
	back.offset_right = 620.0
	add_child(back)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 44.0
	scroll.offset_right = -30.0
	scroll.offset_top = 18.0
	scroll.offset_bottom = -8.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	back.add_child(scroll)
	_panel = VBoxContainer.new()
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_theme_constant_override("separation", 6)
	scroll.add_child(_panel)
	visible = false


func open_start() -> void:
	_clear("CourtSide")
	_add_choices()
	_add_main_button("Play", _start)
	_add_controls()


func open_pause() -> void:
	_clear("Paused")
	_add_main_button("Carry on", _resume)
	_add_marker_toggle()
	_add_controls()
	var fresh := UiKit.button("New match", 24)
	fresh.pressed.connect(open_start)
	_panel.add_child(fresh)
	_add_quit()


func open_result(won: bool, score: String, stats: MatchStats) -> void:
	_clear("You win" if won else "Bot wins")
	_panel.add_child(UiKit.text(score, 40, UiKit.BALL, true))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 4)
	for heading in ["", "You", "Bot"]:
		grid.add_child(UiKit.text(heading, 24, UiKit.QUIET))
	for row in stats.rows():
		for column in range(3):
			var cell := UiKit.text(row[column], 27, UiKit.CHALK, column > 0)
			cell.custom_minimum_size.x = 190.0 if column == 0 else 100.0
			grid.add_child(cell)
	_panel.add_child(grid)
	_panel.add_child(UiKit.text("Longest rally: %d shots" % stats.longest_rally, 27))
	_add_main_button("Play again", _start)
	_add_choices()


func _clear(title: String) -> void:
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	_panel.add_child(UiKit.text(title, 62, UiKit.CHALK, true))
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _add_choices() -> void:
	_add_row("Opponent", LEVELS, level - 1, func(index: int) -> void: level = index + 1)
	_add_row("Court", SURFACES, surface, func(index: int) -> void: surface = index)
	var names: Array[String] = []
	var chosen: int = 0
	for index in range(LENGTHS.size()):
		names.append(LENGTHS[index][0])
		if LENGTHS[index][1] == sets:
			chosen = index
	_add_row("Length", names, chosen, func(index: int) -> void: sets = LENGTHS[index][1])
	_add_marker_toggle()


func _add_row(title: String, names: Array[String], chosen: int, pick: Callable) -> void:
	_panel.add_child(UiKit.text(title, 24, UiKit.QUIET))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	_panel.add_child(row)
	var buttons: Array[Button] = []
	for index in range(names.size()):
		var option := UiKit.button(names[index], 22, index == chosen)
		buttons.append(option)
		row.add_child(option)
		option.pressed.connect(func() -> void:
			pick.call(index)
			for other in range(buttons.size()):
				UiKit.paint(buttons[other], other == index)
		)


func _add_marker_toggle() -> void:
	var toggle := UiKit.button(_marker_text(), 24, show_marker)
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	toggle.pressed.connect(func() -> void:
		show_marker = not show_marker
		toggle.text = _marker_text()
		UiKit.paint(toggle, show_marker)
		marker_toggled.emit(show_marker)
	)
	_panel.add_child(toggle)


func _marker_text() -> String:
	return "Landing marker on" if show_marker else "Landing marker off"


func _add_main_button(content: String, action: Callable) -> void:
	var made := UiKit.button(content, 32, true)
	made.pressed.connect(action)
	_panel.add_child(made)
	made.grab_focus.call_deferred()


func _add_controls() -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 0)
	for pair in CONTROLS:
		grid.add_child(UiKit.text(pair[0], 21, UiKit.BALL, true))
		var meaning := UiKit.text(pair[1], 21)
		meaning.custom_minimum_size.x = 148.0
		grid.add_child(meaning)
	_panel.add_child(grid)


func _add_quit() -> void:
	var leave := UiKit.button("Quit", 24)
	leave.pressed.connect(func() -> void: get_tree().quit())
	_panel.add_child(leave)


func _start() -> void:
	visible = false
	start_requested.emit(level, surface, sets)


func _resume() -> void:
	visible = false
	resume_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and get_tree().paused and event.is_action_pressed(&"ui_cancel") and _panel.get_child(0).text == "Paused":
		get_viewport().set_input_as_handled()
		_resume()
