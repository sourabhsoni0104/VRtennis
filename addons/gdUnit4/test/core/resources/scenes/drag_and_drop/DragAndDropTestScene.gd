extends Control

@onready var texture := preload("res://addons/gdUnit4/test/core/resources/scenes/drag_and_drop/icon.png")

func _ready() -> void:
	
	$left/TextureRect.texture = texture



func _gui_input(_event :InputEvent) -> void:
	
	pass


func _on_Button_button_down() -> void:
	
	pass


func _on_quit_pressed() -> void:
	get_tree().quit()
