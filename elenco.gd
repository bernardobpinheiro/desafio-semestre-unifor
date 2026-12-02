extends Node2D
# Elenco: Alex, Bia, Rafa, Tiago e Dra. Lúcia (Iara e D. Socorro saíram do roteiro).

const IDS := ["alex", "bia", "rafa", "tiago", "lucia"]

func _ready() -> void:
	var bgl := CanvasLayer.new()
	bgl.layer = -10
	add_child(bgl)
	var bg := ColorRect.new()
	bg.color = Color("#f2efe6")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bgl.add_child(bg)

	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)

	var title := Label.new()
	title.text = "Elenco"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#1c2340"))
	title.position = Vector2(40, 30)
	ui.add_child(title)

	for n in IDS.size():
		var p := Personagem.create(IDS[n])
		p.position = Vector2(288 + n * 176, 470)
		p.scale = Vector2(0.95, 0.95)
		p.set_expression("neutral" if IDS[n] == "tiago" else "happy")
		add_child(p)

		var nm := Label.new()
		nm.text = p.display_name
		nm.add_theme_font_size_override("font_size", 18)
		nm.add_theme_color_override("font_color", Color("#1c2340"))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.size = Vector2(170, 26)
		nm.position = Vector2(p.position.x - 85, 490)
		ui.add_child(nm)

		var rl := Label.new()
		rl.text = p.role
		rl.add_theme_font_size_override("font_size", 13)
		rl.add_theme_color_override("font_color", Color("#777777"))
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.size = Vector2(170, 20)
		rl.position = Vector2(p.position.x - 85, 518)
		ui.add_child(rl)

	var back := Button.new()
	back.text = "Voltar ao menu"
	back.custom_minimum_size = Vector2(220, 44)
	back.position = Vector2(530, 600)
	UIStyle.style_button(back, Color("#1f2540"), Color("#34407a"))
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://tela_inicial.tscn"))
	ui.add_child(back)
