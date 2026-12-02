extends Control
## Cena do final (um dos 5 finais do roteiro). O final vem de Jogo.final_id (escolhido no boletim).
## Toca a cena do final com o leitor de cenas e mostra o nome do final.
## O final secreto "Ninguém passa sozinho" é uma foto do grupo sob a Árvore da Praça.

const FINAIS: Dictionary = {
	"ninguem_passa_sozinho": {"titulo": "Ninguém passa sozinho", "sub": "Final secreto", "cena": "", "fundo": "praca_por_do_sol"},
	"equilibrio": {"titulo": "Equilíbrio", "sub": "Aprovado(a) em todas, sem destruir a saúde", "cena": "final_equilibrio", "fundo": "praca_por_do_sol"},
	"bateria_baixa": {"titulo": "Nota alta, bateria baixa", "sub": "Aprovado(a) em tudo, com saúde média abaixo de 40", "cena": "final_bateria_baixa", "fundo": "onibus_interior"},
	"quase_la": {"titulo": "Quase lá", "sub": "Uma disciplina ficou para o próximo semestre", "cena": "final_quase_la", "fundo": "praca_tarde"},
	"recomeco": {"titulo": "Recomeço", "sub": "Reprovar não é o fim", "cena": "final_recomeco", "fundo": "nami"},
}

var leitor: LeitorCenas = LeitorCenas.new()
var _fundo: TextureRect
var _cortina: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # deixa o clique chegar na caixa de diálogo
	var f: Dictionary = FINAIS.get(Jogo.final_id, FINAIS["equilibrio"])
	_fundo = TextureRect.new()
	_fundo.texture = load("res://assets/cenarios/%s.png" % f["fundo"]) as Texture2D
	_fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fundo)
	leitor.fundo = _fundo
	add_child(leitor)
	_cortina = ColorRect.new()
	_cortina.color = Color.BLACK
	_cortina.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cortina)
	Som.musica("tema_principal")
	_rodar(f)


func _rodar(f: Dictionary) -> void:
	await create_tween().tween_property(_cortina, "color:a", 0.0, 1.0).finished
	if f["cena"] == "":
		await _foto_do_grupo()
	else:
		await get_tree().create_timer(0.6).timeout
		await leitor.tocar(f["cena"])
	await _cartela(f)


## Final secreto: foto do grupo (Alex, Bia, Tiago e Rafa) sob a árvore.
func _foto_do_grupo() -> void:
	var foto: Control = Control.new()
	foto.position = Vector2(340, 60)
	foto.pivot_offset = Vector2(300, 260)
	foto.rotation_degrees = -3.0
	add_child(foto)
	var moldura: ColorRect = ColorRect.new()
	moldura.color = Color("#fdfbf5")
	moldura.size = Vector2(600, 560)
	foto.add_child(moldura)
	var imagem: TextureRect = TextureRect.new()
	imagem.texture = _fundo.texture
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	imagem.position = Vector2(24, 24)
	imagem.size = Vector2(552, 440)
	imagem.clip_contents = true
	foto.add_child(imagem)
	var x: float = 110.0
	for id: String in ["tiago", "bia", "alex", "rafa"]:
		var p: Personagem = Personagem.create(id)
		p.position = Vector2(x, 450)
		p.scale = Vector2(0.75, 0.75)
		p.set_expression("happy")
		foto.add_child(p)
		x += 125.0
	var legenda: Label = Label.new()
	legenda.text = "Ninguém passa sozinho · 2026.1"
	legenda.add_theme_font_size_override("font_size", 24)
	legenda.add_theme_color_override("font_color", Color("#1c2340"))
	legenda.position = Vector2(24, 488)
	legenda.size = Vector2(552, 40)
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foto.add_child(legenda)
	var secreto: Label = Label.new()
	secreto.text = "FINAL SECRETO"
	secreto.add_theme_font_size_override("font_size", 14)
	secreto.add_theme_color_override("font_color", Color("#f0a15c"))
	secreto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	secreto.position = Vector2(0, 690)
	secreto.size = Vector2(1280, 20)
	add_child(secreto)
	foto.modulate.a = 0.0
	foto.scale = Vector2(1.15, 1.15)
	Som.efeito("notificacao")
	var tw: Tween = create_tween().set_parallel()
	tw.tween_property(foto, "modulate:a", 1.0, 0.8)
	tw.tween_property(foto, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(4.0).timeout


func _cartela(f: Dictionary) -> void:
	var painel: ColorRect = ColorRect.new()
	painel.color = Color(0.05, 0.06, 0.14, 0.0)
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(painel)
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	v.modulate.a = 0.0
	painel.add_child(v)
	for item: Array in [["FINAL", 18, Color("#f0a15c")], [f["titulo"], 48, Color("#e8ecff")], [f["sub"], 20, Color("#aab3e0")]]:
		var l: Label = Label.new()
		l.text = item[0]
		l.add_theme_font_size_override("font_size", item[1])
		l.add_theme_color_override("font_color", item[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var b: Button = Button.new()
	b.text = "Créditos  ▶"
	b.custom_minimum_size = Vector2(240, 48)
	UIStyle.style_button(b, Color("#2a9d8f"), Color("#34b8a8"))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://creditos.tscn"))
	v.add_child(b)
	Som.efeito("resultado_nota")
	var tw: Tween = create_tween()
	tw.tween_property(painel, "color:a", 0.82, 0.8)
	tw.tween_property(v, "modulate:a", 1.0, 0.6)
