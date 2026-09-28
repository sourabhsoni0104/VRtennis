extends PanelContainer






func _get_drag_data(_position: Vector2) -> Variant:
	var x :TextureRect = $TextureRect
	var data: = {texture = x.texture}
	var drag_texture := x.duplicate()
	drag_texture.size = x.size
	drag_texture.position = x.global_position * -0.2

	
	var control := Panel.new()
	control.add_child(drag_texture)
	
	set_drag_preview(control)
	return data



func _can_drop_data(_position: Vector2, data :Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.has("texture")




func _drop_data(_position: Vector2, data :Variant) -> void:
	var drag_texture :Texture = data["texture"]
	if drag_texture != null:
		$TextureRect.texture = drag_texture



func _gui_input(_event :InputEvent) -> void:
	
	
	
	
	
	
	pass
