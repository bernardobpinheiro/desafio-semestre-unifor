extends Control
## Depois da escolha no quarto (#21 / #56): dorme as horas escolhidas, salva e vai para o
## dia seguinte (ou para o boletim, se o semestre acabou).

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var l: Label = Label.new()
	l.text = "Dia %d concluído · jogo salvo." % Jogo.dia
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color("#aab3e0"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 340)
	l.size = Vector2(1280, 30)
	add_child(l)
	Som.efeito("hora_de_dormir")
	Jogo.dormir(int(Jogo.variaveis.get("horas_sono", 8)))
	await get_tree().create_timer(1.6).timeout
	get_tree().change_scene_to_file("res://boletim.tscn" if Jogo.semestre_acabou() else "res://agenda.tscn")
