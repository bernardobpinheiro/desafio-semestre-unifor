extends Control
## Tela de teste do leitor de cenas: lista todas as cenas do roteiro (data/dialogos.json)
## por capítulo. Clique numa cena para tocá-la. À direita aparecem as variáveis
## do Jogo, que mudam conforme as escolhas.

const CAPITULOS: Array[String] = ["Prólogo", "Cap. 1 · Primeira semana", "Cap. 2 · O ritmo aperta",
	"Cap. 3 · Ninguém passa sozinho", "Cap. 4 · Semana de Provas", "Finais"]
const PAINEL: Color = Color(0.12, 0.145, 0.25, 0.94)

var leitor: LeitorCenas = LeitorCenas.new()
var _fundo: TextureRect
var _lista: PanelContainer
var _vars: Label
var _tocando: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # deixa o clique chegar na caixa de diálogo
	_fundo = TextureRect.new()
	_fundo.texture = load("res://assets/cenarios/praca_manha.png") as Texture2D
	_fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fundo)
	leitor.fundo = _fundo
	add_child(leitor)

	# lista de cenas
	_lista = PanelContainer.new()
	_lista.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 12, 14))
	_lista.position = Vector2(20, 20)
	_lista.size = Vector2(400, 680)
	add_child(_lista)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lista.add_child(scroll)
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	scroll.add_child(v)
	v.add_child(_label("Cenas do roteiro", 22, Color("#e8ecff")))
	var voltar: Button = _botao("← Voltar ao menu", Color("#1f2540"))
	voltar.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://tela_inicial.tscn"))
	v.add_child(voltar)
	for cap: int in range(CAPITULOS.size()):
		v.add_child(_label(CAPITULOS[cap], 15, Color("#f0a15c")))
		for c: Dictionary in leitor.cenas_do_capitulo(cap):
			var marca: String = "  ◆" if c.has("escolha") else ""
			var tipo: String = "  (celular)" if c["tipo"] == "celular" else ""
			var b: Button = _botao("%s%s%s" % [c["id"], tipo, marca], Color("#2b3358"))
			b.pressed.connect(_tocar.bind(c["id"]))
			v.add_child(b)
	v.add_child(_label("◆ = cena com escolha", 13, Color("#aab3e0")))

	# variáveis
	var painel_vars: PanelContainer = PanelContainer.new()
	painel_vars.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 12, 14))
	painel_vars.position = Vector2(960, 20)
	painel_vars.custom_minimum_size = Vector2(300, 0)
	add_child(painel_vars)
	var pv: VBoxContainer = VBoxContainer.new()
	painel_vars.add_child(pv)
	pv.add_child(_label("Variáveis do jogo", 16, Color("#f0a15c")))
	var trat: OptionButton = OptionButton.new()
	for t: String in ["ele", "ela"]:
		trat.add_item("Tratamento: " + t)
	trat.item_selected.connect(func(i: int) -> void:
		Jogo.variaveis["tratamento"] = ["ele", "ela"][i]
		_atualizar_vars())
	pv.add_child(trat)
	_vars = _label("", 14, Color("#e8ecff"))
	pv.add_child(_vars)
	_atualizar_vars()
	leitor.cena_terminada.connect(func(_id: String, _e: int) -> void: _atualizar_vars())
	Som.musica("tema_principal")


func _tocar(id: String) -> void:
	if _tocando:
		return
	_tocando = true
	_lista.visible = false
	await leitor.tocar(id)
	_lista.visible = true
	_tocando = false


func _atualizar_vars() -> void:
	var linhas: Array[String] = []
	for k: String in ["nome", "tratamento", "amizade_bia", "grupo_de_estudo", "bia_ficou", "tiago_ajudado", "horas_sono"]:
		var v: Variant = Jogo.variaveis.get(k, "-")
		linhas.append("%s = %s" % [k, ("%.1f" % v) if typeof(v) == TYPE_FLOAT else str(v)])
	var final_id: String = Jogo.escolher_final(4, 4, 70.0)
	linhas.append("\nSe passasse em todas com saúde 70:\nfinal = " + final_id)
	_vars.text = "\n".join(linhas)


func _botao(texto: String, cor: Color) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 14)
	UIStyle.style_button(b, cor, cor.lightened(0.15))
	return b


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l
