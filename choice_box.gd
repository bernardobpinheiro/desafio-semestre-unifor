extends CanvasLayer
class_name ChoiceBox

signal chosen(index: int)

var box: VBoxContainer
var _count := 0

func _ready() -> void:
	layer = 11
	box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	box.offset_left = -480
	box.offset_right = -24
	box.offset_bottom = -150      # logo acima da caixa de diálogo
	box.offset_top = -151
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	hide()

# Uso: var i = await choices.ask(["Opção 1", "Opção 2"], "ESCOLHA")
# Clique no botão ou tecle 1, 2, 3...
func ask(options: Array, title := "") -> int:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	if title != "":
		var h := Label.new()
		h.text = title
		h.add_theme_font_size_override("font_size", 12)
		h.add_theme_color_override("font_color", Color("#f0a15c"))
		box.add_child(h)
	_count = options.size()
	for i in options.size():
		var b := Button.new()
		b.text = options[i]
		b.custom_minimum_size = Vector2(0, 42)
		UIStyle.style_button(b, Color("#2b3358"), Color("#3d4a82"))
		b.pressed.connect(_on_pressed.bind(i))
		box.add_child(b)
	show()
	var idx: int = await chosen
	hide()
	_count = 0
	return idx

func _on_pressed(i: int) -> void:
	chosen.emit(i)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _count == 0:
		return
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo:
		var idx: int = k.keycode - KEY_1
		if idx >= 0 and idx < _count:
			get_viewport().set_input_as_handled()
			chosen.emit(idx)
