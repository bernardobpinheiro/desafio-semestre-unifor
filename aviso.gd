extends Control
## Aviso de conteúdo (cena 2 do roteiro): aparece no começo de um jogo novo.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#1b2236")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", UIStyle.box(Color("#252e48"), 12, 36))
	painel.custom_minimum_size = Vector2(500, 0)
	painel.position = Vector2(390, 120)
	add_child(painel)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	painel.add_child(v)

	var icone: TextureRect = TextureRect.new()
	icone.texture = _coracao()
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(56, 56)
	v.add_child(icone)
	v.add_child(_label("Antes de começar", 22, Color("#e8ecff"), true))
	var t: Label = _label("Este jogo fala de estudo, estresse e saúde mental. Nenhuma escolha leva a game over.", 16, Color("#cfd6ff"), true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(t)

	var cvv: PanelContainer = PanelContainer.new()
	cvv.add_theme_stylebox_override("panel", UIStyle.box(Color("#2b3358"), 10, 14))
	v.add_child(cvv)
	var cv: VBoxContainer = VBoxContainer.new()
	cvv.add_child(cv)
	cv.add_child(_label("Precisa conversar com alguém agora?", 14, Color("#f0a15c"), true))
	cv.add_child(_label("CVV · ligue 188 (gratuito, 24 horas) · cvv.org.br", 14, Color("#e8ecff"), true))

	var ok: Button = Button.new()
	ok.text = "Entendi, vamos lá"
	ok.custom_minimum_size = Vector2(240, 44)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.add_theme_font_size_override("font_size", 16)
	UIStyle.style_button(ok, Color("#2a9d8f"), Color("#34b8a8"))
	ok.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ok.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://criacao.tscn"))
	v.add_child(ok)
	ok.grab_focus()

	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)
	Som.musica("tema_principal")


func _label(t: String, tamanho: int, cor: Color, centro: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Coração branco num círculo coral (quadro #02 do Storyboard), desenhado por código.
func _coracao() -> Texture2D:
	var img: Image = Image.create(112, 112, false, Image.FORMAT_RGBA8)
	var c: Vector2 = Vector2(56, 56)
	for y: int in range(112):
		for x: int in range(112):
			var p: Vector2 = Vector2(x, y)
			if p.distance_to(c) <= 55.0:
				img.set_pixel(x, y, Color("#ef7f7f"))
			# coração: duas bolinhas e um triângulo
			var hx: float = (x - 56.0) / 24.0
			var hy: float = -(y - 60.0) / 24.0
			var f: float = pow(hx * hx + hy * hy - 1.0, 3.0) - hx * hx * hy * hy * hy
			if f <= 0.0:
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)
