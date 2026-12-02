extends Control
## Toca uma sequência de cenas do roteiro com o leitor de cenas e depois segue o jogo.
## Quem chama preenche antes:
##     Jogo.fila_cenas = ["chegada_pensamento", "bia_se_apresenta"]
##     Jogo.legenda_cenas = "Fortaleza, fevereiro."   (opcional)
##     Jogo.depois_das_cenas = "res://agenda.tscn"
##     get_tree().change_scene_to_file("res://historia.tscn")

var leitor: LeitorCenas = LeitorCenas.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # deixa o clique chegar na caixa de diálogo
	var fundo: TextureRect = TextureRect.new()
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	leitor.fundo = fundo
	add_child(leitor)
	var cortina: ColorRect = ColorRect.new()
	cortina.color = Color.BLACK
	cortina.set_anchors_preset(Control.PRESET_FULL_RECT)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cortina)
	Som.musica("tema_principal")
	Som.ambiente("dia_passaros")
	_tocar(cortina)


func _tocar(cortina: ColorRect) -> void:
	await get_tree().process_frame
	if Jogo.legenda_cenas != "":
		var l: Label = Label.new()
		l.text = Jogo.legenda_cenas
		l.add_theme_font_size_override("font_size", 30)
		l.add_theme_color_override("font_color", Color("#e8ecff"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_CENTER)
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		l.grow_vertical = Control.GROW_DIRECTION_BOTH
		l.modulate.a = 0.0
		add_child(l)
		var tw: Tween = create_tween()
		tw.tween_property(l, "modulate:a", 1.0, 0.8)
		tw.tween_interval(2.0)
		tw.tween_property(l, "modulate:a", 0.0, 0.6)
		await tw.finished
		l.queue_free()
		Jogo.legenda_cenas = ""
	var fila: Array = Jogo.fila_cenas.duplicate()
	Jogo.fila_cenas = []
	for i: int in range(fila.size()):
		var c: Dictionary = leitor.cena(fila[i])
		if c.get("cenario") != null:
			leitor.fundo.texture = load("res://assets/cenarios/%s.png" % c["cenario"]) as Texture2D
		await create_tween().tween_property(cortina, "color:a", 0.0, 0.6).finished
		await leitor.tocar(fila[i])
		await create_tween().tween_property(cortina, "color:a", 1.0, 0.5).finished
	get_tree().change_scene_to_file(Jogo.depois_das_cenas)
