extends ColorRect
## The panel that slides up with a title, some text and one or more buttons.


## actions is a list of [label, Callable]. The first one is the main button.
func open(title: String, body: String, actions: Array) -> void:
	%Title.text = title
	%Body.text = body
	for old in %Buttons.get_children():
		%Buttons.remove_child(old)
		old.queue_free()
	for i in actions.size():
		var button := Button.new()
		button.text = actions[i][0]
		button.custom_minimum_size.y = 50 if i == 0 else 46
		if i == 0:
			var white := button.get_theme_stylebox("normal", "Button").duplicate() as StyleBoxFlat
			white.bg_color = Color.WHITE
			for state in ["normal", "hover"]:
				button.add_theme_stylebox_override(state, white)
			for colour in ["font_color", "font_hover_color", "font_focus_color"]:
				button.add_theme_color_override(colour, Color("17110d"))
		button.pressed.connect(func() -> void:
			hide()
			actions[i][1].call())
		%Buttons.add_child(button)
	show()
	# Shrink to the new text, from the bottom edge up.
	$Panel.offset_top = 0


func set_body(body: String) -> void:
	%Body.text = body
