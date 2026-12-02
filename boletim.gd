extends Control
## Boletim do semestre (epílogo): nota de cada disciplina, situação, saúde média
## e qual final o jogador ganhou (Jogo.escolher_final).

const NOTA_MINIMA: float = 7.0

var _linhas: Array[Control] = []
var _resumo: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Storyboard #58: praça ao pôr do sol (desfocada) ao fundo e o cartão do boletim
	var praca: TextureRect = TextureRect.new()
	praca.texture = load("res://assets/cenarios/praca_por_do_sol.png") as Texture2D
	praca.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	praca.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	praca.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(praca)
	var desf: ColorRect = ColorRect.new()
	var sh: ShaderMaterial = ShaderMaterial.new()
	sh.shader = load("res://desfoque.gdshader") as Shader
	desf.material = sh
	desf.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(desf)

	var cartao: PanelContainer = PanelContainer.new()
	cartao.add_theme_stylebox_override("panel", UIStyle.box(Color("#232b44"), 10, 26))
	cartao.position = Vector2(390, 50)
	cartao.custom_minimum_size = Vector2(500, 0)
	add_child(cartao)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	cartao.add_child(v)
	var t: Label = _label("Boletim do semestre", 24, Color.WHITE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var cores: Dictionary = {"calculo": Color("#e76f51"), "logica": Color("#457b9d"), "intro": Color("#2a9d8f"), "discreta": Color("#8a7cc8")}
	var aprovadas: int = 0
	for d: String in Jogo.DISCIPLINAS:
		var nota: float = Jogo.nota(d)
		var passou: bool = nota >= NOTA_MINIMA
		if passou:
			aprovadas += 1
		var linha: PanelContainer = PanelContainer.new()
		linha.add_theme_stylebox_override("panel", UIStyle.box(Color("#2e3858"), 4, 10))
		linha.modulate.a = 0.0
		v.add_child(linha)
		_linhas.append(linha)
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		linha.add_child(h)
		var faixa: ColorRect = ColorRect.new()
		faixa.color = cores[d]
		faixa.custom_minimum_size = Vector2(4, 0)
		h.add_child(faixa)
		var n: Label = _label(Jogo.NOMES_DISCIPLINAS[d], 15, Color.WHITE)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(_label(("%.1f" % nota).replace(".", ","), 18, Color("#8bc46a") if passou else Color("#ff8a7a")))
	var saude: float = Jogo.saude_semestre()
	var ef: float = Jogo.eficiencia_media()
	_resumo = VBoxContainer.new()
	_resumo.modulate.a = 0.0
	v.add_child(_resumo)
	var g: GridContainer = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 60)
	_resumo.add_child(g)
	g.add_child(_label("Saúde média: %d" % int(round(saude)), 14, Color("#e8ecff")))
	g.add_child(_label("Noites viradas: %d" % Jogo.noites_viradas, 14, Color("#e8ecff")))
	g.add_child(_label("Eficiência média da agenda: %d%%" % int(round(ef * 100.0)), 14, Color("#e8ecff")))

	Jogo.final_id = Jogo.escolher_final(aprovadas, Jogo.DISCIPLINAS.size(), saude)
	var info: Array = Jogo.FINAIS_BOLETIM.get(Jogo.final_id, ["Final", ""])
	var ver: Button = Button.new()
	ver.text = "Final: %s\n%s" % [info[0], Jogo.texto(info[1])]
	ver.custom_minimum_size = Vector2(0, 58)
	ver.add_theme_font_size_override("font_size", 16)
	UIStyle.style_button(ver, Color("#2a9d8f"), Color("#34b8a8"))
	ver.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://final.tscn"))
	_resumo.add_child(ver)

	Som.musica("tema_principal")
	Som.parar_ambiente()
	_animar()


func _animar() -> void:
	var tw: Tween = create_tween()
	tw.tween_interval(0.5)
	for i: int in range(_linhas.size()):
		tw.tween_property(_linhas[i], "modulate:a", 1.0, 0.3)
		tw.tween_callback(func() -> void: Som.efeito("pagina_virando", -6.0))
	tw.tween_callback(func() -> void: Som.efeito("resultado_nota"))
	tw.tween_property(_resumo, "modulate:a", 1.0, 0.5)


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l
