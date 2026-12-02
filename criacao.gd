extends Control
## Criação do personagem (cena 3 do roteiro / quadro #03 do Storyboard).
## O jogador escolhe nome, tratamento (ele / ela), cabelo, tom de pele e cor da roupa.
## O boneco à direita (personagem.gd) muda na hora. As falas se adaptam ao tratamento:
## "perdido(a)" vira perdido / perdida (regra em Jogo.texto).

const TRATAMENTOS: Array[String] = ["ele", "ela"]
## Penteados de cada tratamento: [id no personagem.gd, nome na tela]
const CABELOS: Dictionary = {
	"ele": [["short", "Curto"], ["messy", "Bagunçado"], ["curly", "Cacheado"], ["afro", "Black power"], ["buzz", "Raspado"]],
	"ela": [["long", "Longo"], ["ponytail", "Rabo de cavalo"], ["bun", "Coque"], ["curly", "Cacheado"], ["afro", "Black power"]],
}
const PELES: Array[String] = ["#f1c7a1", "#e0a87c", "#c98b5e", "#a4673f", "#6f4329"]
## Cores do Storyboard: branco, verde, laranja, roxo, azul-claro e rosa
const CORES: Array[String] = ["#e8edf5", "#8bc46a", "#f2a65a", "#a58fd6", "#4fc3f7", "#f08a8a"]

const FUNDO: Color = Color("#1b2034")
const PAINEL: Color = Color("#252c48")
const CAMPO: Color = Color("#2f3756")
const TEXTO: Color = Color("#e8ecff")
const SUAVE: Color = Color("#aab3e0")
const TEAL: Color = Color("#2a9d8f")

var _nome: LineEdit
var _boneco: Personagem
var _exemplo: Label
var _linha_cabelo: HBoxContainer
var _botoes_trat: Array[Button] = []
var _botoes_pele: Array[Button] = []
var _botoes_cor: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = FUNDO
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if not CABELOS[_trat()].any(func(c: Array) -> bool: return c[0] == Jogo.variaveis.get("cabelo", "")):
		Jogo.variaveis["cabelo"] = CABELOS[_trat()][0][0]

	# ---------------------------------------------------------------- formulário (esquerda)
	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 14, 24))
	painel.position = Vector2(60, 40)
	painel.custom_minimum_size = Vector2(520, 640)
	add_child(painel)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	painel.add_child(v)
	v.add_child(_label("Quem é você?", 24, TEXTO))

	v.add_child(_label("Nome", 14, SUAVE))
	_nome = LineEdit.new()
	_nome.text = str(Jogo.variaveis.get("nome", "Alex"))
	_nome.max_length = 14
	_nome.custom_minimum_size = Vector2(0, 40)
	_nome.add_theme_font_size_override("font_size", 18)
	_nome.add_theme_stylebox_override("normal", UIStyle.box(CAMPO, 8, 10))
	_nome.add_theme_stylebox_override("focus", UIStyle.box(CAMPO, 8, 10, TEAL, 2))
	_nome.text_changed.connect(func(_t: String) -> void: _atualizar())
	v.add_child(_nome)

	v.add_child(_label("Como prefere ser chamado(a)?", 14, SUAVE))
	var linha_t: HBoxContainer = HBoxContainer.new()
	linha_t.add_theme_constant_override("separation", 8)
	v.add_child(linha_t)
	for t: String in TRATAMENTOS:
		var b: Button = Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(0, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_escolher_tratamento.bind(t))
		linha_t.add_child(b)
		_botoes_trat.append(b)

	v.add_child(_label("Cabelo", 14, SUAVE))
	_linha_cabelo = HBoxContainer.new()
	_linha_cabelo.add_theme_constant_override("separation", 6)
	v.add_child(_linha_cabelo)

	v.add_child(_label("Tom de pele", 14, SUAVE))
	_botoes_pele = _bolinhas(v, PELES, _escolher_pele)
	v.add_child(_label("Cor da roupa", 14, SUAVE))
	_botoes_cor = _bolinhas(v, CORES, _escolher_cor)

	v.add_child(_label("Curso", 14, SUAVE))
	var curso: Label = _label("Ciência da Computação · 1º semestre", 16, TEXTO)
	var caixa_curso: PanelContainer = PanelContainer.new()
	caixa_curso.add_theme_stylebox_override("panel", UIStyle.box(CAMPO, 8, 10))
	caixa_curso.add_child(curso)
	v.add_child(caixa_curso)

	_exemplo = _label("", 14, SUAVE)
	_exemplo.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_exemplo)

	var espaco: Control = Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(espaco)
	var comecar: Button = Button.new()
	comecar.text = "Começar o semestre"
	comecar.custom_minimum_size = Vector2(0, 48)
	comecar.add_theme_font_size_override("font_size", 18)
	UIStyle.style_button(comecar, TEAL, Color("#34b8a8"))
	comecar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	comecar.pressed.connect(_comecar)
	v.add_child(comecar)

	# ---------------------------------------------------------------- pré-visualização (direita)
	var titulo_prev: Label = _label("pré-visualização", 14, SUAVE)
	titulo_prev.position = Vector2(860, 40)
	titulo_prev.size = Vector2(200, 20)
	titulo_prev.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titulo_prev)
	var base: Plataforma = Plataforma.new()
	base.position = Vector2(960, 640)
	add_child(base)
	_boneco = Personagem.create("alex")
	_boneco.position = Vector2(960, 625)
	_boneco.scale = Vector2(1.65, 1.65)
	_boneco.set_expression("happy")
	_boneco.waving = true
	add_child(_boneco)

	_atualizar()
	_nome.grab_focus()
	_nome.caret_column = _nome.text.length()
	Som.musica("tema_principal")


func _trat() -> String:
	return "ela" if str(Jogo.variaveis.get("tratamento", "ele")) == "ela" else "ele"


func _escolher_tratamento(t: String) -> void:
	if t == _trat():
		return
	Jogo.variaveis["tratamento"] = t
	# troca para o penteado padrão do tratamento se o atual não existir nele
	if not CABELOS[t].any(func(c: Array) -> bool: return c[0] == Jogo.variaveis["cabelo"]):
		Jogo.variaveis["cabelo"] = CABELOS[t][0][0]
	Som.efeito("ui_clique")
	_atualizar()


func _escolher_cabelo(c: String) -> void:
	Jogo.variaveis["cabelo"] = c
	_atualizar()


func _escolher_pele(c: String) -> void:
	Jogo.variaveis["pele"] = c
	_atualizar()


func _escolher_cor(c: String) -> void:
	Jogo.variaveis["cor_roupa"] = c
	_atualizar()


func _atualizar() -> void:
	var nome: String = _nome.text.strip_edges()
	Jogo.variaveis["nome"] = nome if nome != "" else "Alex"
	var t: String = _trat()
	for i: int in range(TRATAMENTOS.size()):
		_marcar(_botoes_trat[i], TRATAMENTOS[i] == t)

	# botões de cabelo do tratamento atual
	for c: Node in _linha_cabelo.get_children():
		c.queue_free()
	for par: Array in CABELOS[t]:
		var b: Button = Button.new()
		b.text = par[1]
		b.custom_minimum_size = Vector2(0, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(_escolher_cabelo.bind(par[0]))
		_marcar(b, par[0] == Jogo.variaveis["cabelo"])
		_linha_cabelo.add_child(b)

	_pintar_bolinhas(_botoes_pele, PELES, str(Jogo.variaveis.get("pele", "")))
	_pintar_bolinhas(_botoes_cor, CORES, str(Jogo.variaveis.get("cor_roupa", "")))

	_boneco.apply_preset("alex")
	_exemplo.text = "Bia vai te dizer: \"%s\"" % Jogo.texto("Oi! Tu também tá perdido(a)?")


func _comecar() -> void:
	Som.efeito("pagina_virando")
	# prólogo: as duas primeiras cenas do roteiro, depois a agenda do dia 1
	Jogo.variaveis["abertura_parte"] = 1     # ônibus (#04) -> Alex (#05) -> campus (#06) -> Bia (#07)
	get_tree().change_scene_to_file("res://abertura.tscn")


# ------------------------------------------------------------------ ajudantes

func _marcar(b: Button, marcado: bool) -> void:
	UIStyle.style_button(b, TEAL if marcado else CAMPO, Color("#34b8a8") if marcado else Color("#3d4a82"))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER


func _bolinhas(pai: Control, cores: Array[String], ao_clicar: Callable) -> Array[Button]:
	var linha: HBoxContainer = HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	pai.add_child(linha)
	var lista: Array[Button] = []
	for c: String in cores:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(38, 38)
		b.pressed.connect(ao_clicar.bind(c))
		linha.add_child(b)
		lista.append(b)
	return lista


func _pintar_bolinhas(botoes: Array[Button], cores: Array[String], atual: String) -> void:
	for i: int in range(cores.size()):
		var marcado: bool = cores[i] == atual
		for estado: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			botoes[i].add_theme_stylebox_override(estado, UIStyle.box(Color(cores[i]), 19, 0,
				Color.WHITE if marcado else Color(0, 0, 0, 0.0), 3 if marcado else 0))


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


## Base redonda embaixo do boneco (como no Storyboard).
class Plataforma extends Node2D:
	func _draw() -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(40):
			var a: float = TAU * i / 40.0
			pts.append(Vector2(cos(a) * 170.0, sin(a) * 32.0))
		draw_colored_polygon(pts, Color("#2a3150"))
		var borda: PackedVector2Array = pts.duplicate()
		borda.append(pts[0])
		draw_polyline(borda, Color("#3a4370"), 3.0, true)
