class_name Minijogo
extends Control
## Base dos 4 minijogos (Flashcards, Pomodoro, Mapa Mental e Respiração).
## Cada minijogo é uma tela que cobre o jogo e, no fim, emite "terminou" com o resultado.
##
## Uso dentro de outra tela:
##     var m := Flashcards.new()
##     add_child(m)
##     var resultado: Dictionary = await m.terminou

signal terminou(resultado: Dictionary)

const FUNDO: Color = Color("#1b2034")
const PAINEL: Color = Color("#252c48")
const TEXTO: Color = Color("#e8ecff")
const SUAVE: Color = Color("#aab3e0")
const TEAL: Color = Color("#2a9d8f")
const CORAL: Color = Color("#e76f51")
const LARANJA: Color = Color("#f0a15c")
const VERDE: Color = Color("#8bc46a")

var _camada: CanvasLayer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(FUNDO, 0.97)
	# celular e apps: o campus fica desfocado atrás (#32, #34) ou à mostra durante o dia (#16, #26)
	var caminho: String = (get_script() as Script).resource_path
	if caminho.contains("/app_") or caminho.ends_with("celular.gd"):
		if Jogo.dia_rodando:
			bg.color = Color(0.03, 0.04, 0.1, 0.3)
		else:
			var sh: ShaderMaterial = ShaderMaterial.new()
			sh.shader = load("res://desfoque.gdshader") as Shader
			bg.material = sh
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_PASS   # deixa o clique chegar no minijogo
	add_child(bg)
	montar()


## Cada minijogo monta a própria tela aqui.
func montar() -> void:
	pass


func fechar(resultado: Dictionary) -> void:
	terminou.emit(resultado)
	queue_free()


func label(t: String, tamanho: int, cor: Color = TEXTO, centro: bool = true) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func botao(t: String, cor: Color, largura: float = 160.0, altura: float = 42.0) -> Button:
	var b: Button = Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(largura, altura)
	b.add_theme_font_size_override("font_size", 16)
	UIStyle.style_button(b, cor, cor.lightened(0.15))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


## Coloca um Control centralizado horizontalmente na posição y.
func no_centro(c: Control, y: float, largura: float) -> void:
	c.position = Vector2((1280.0 - largura) / 2.0, y)
	c.size.x = largura
	add_child(c)


## Moldura de celular no centro da tela (apps do celular). Devolve a lista onde
## o app coloca o conteúdo. O botão "Fechar" emite terminou({}).
func celular(titulo: String, largura: float = 400.0) -> VBoxContainer:
	var tel: PanelContainer = PanelContainer.new()
	tel.add_theme_stylebox_override("panel", UIStyle.box(Color("#0f1324"), 34, 16, Color("#3a4370"), 4))
	# durante o dia o celular fica à direita e o campus aparece à esquerda (#16, #26)
	tel.position = Vector2(1280.0 - largura - 70.0 if Jogo.dia_rodando else (1280.0 - largura) / 2.0, 30)
	tel.custom_minimum_size = Vector2(largura, 660)
	tel.size = Vector2(largura, 660)
	add_child(tel)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	tel.add_child(v)
	var topo: HBoxContainer = HBoxContainer.new()
	v.add_child(topo)
	topo.add_child(label(Jogo.hora_de(Jogo.bloco_atual), 12, SUAVE, false))
	var meio: Label = label("Dia %d · %s" % [Jogo.dia, Jogo.DIAS_DA_SEMANA[Jogo.dia_da_semana()]], 12, SUAVE)
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(meio)
	topo.add_child(label("R$ %d" % int(Jogo.dinheiro), 12, SUAVE, false))
	var cab: HBoxContainer = HBoxContainer.new()
	v.add_child(cab)
	var voltar: Button = Button.new()
	voltar.text = "< Fechar"
	voltar.flat = true
	voltar.add_theme_color_override("font_color", TEAL)
	voltar.pressed.connect(func() -> void: fechar({}))
	cab.add_child(voltar)
	var t: Label = label(titulo, 20, TEXTO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(t)
	var esp: Control = Control.new()
	esp.custom_minimum_size = Vector2(70, 0)
	cab.add_child(esp)
	var rolagem: ScrollContainer = ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 8)
	rolagem.add_child(lista)
	return lista


## Barra fina colorida (0 a 1).
func barra(valor: float, cor: Color, largura: float = 300.0) -> ProgressBar:
	var b: ProgressBar = ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.value = valor
	b.custom_minimum_size = Vector2(largura, 8)
	b.add_theme_stylebox_override("fill", UIStyle.box(cor, 4, 0))
	b.add_theme_stylebox_override("background", UIStyle.box(Color("#2b3358"), 4, 0))
	return b


## Cartão de linha com faixa colorida à esquerda (usado nas listas dos apps).
func cartao(cor: Color) -> VBoxContainer:
	var p: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = UIStyle.box(Color("#1f2540"), 8, 10)
	sb.border_width_left = 4
	sb.border_color = cor
	p.add_theme_stylebox_override("panel", sb)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	p.set_meta("conteudo", v)
	return v
