extends Control
## Tela inicial: fundo do campus (muda com a hora do computador), logo e menu.

const FUNDOS: Dictionary = {
	"manha": "res://assets/ui/menu_fundo_manha.png",
	"tarde": "res://assets/ui/menu_fundo_por_do_sol.png",
	"noite": "res://assets/ui/menu_fundo_noite.png",
}

## [nome no menu, cena, final (opcional)]
const TESTES: Array = [
	["Agenda (dia de hoje)", "res://agenda.tscn"],
	["Pular para o dia 2 (capítulo 1)", "res://agenda.tscn", "", "", 2],
	["Pular para o dia 8 (capítulo 2)", "res://agenda.tscn", "", "", 8],
	["Pular para o dia 22 (capítulo 3)", "res://agenda.tscn", "", "", 22],
	["Pular para o dia 36 (capítulo 4)", "res://agenda.tscn", "", "", 36],
	["Fim do dia (exemplo)", "res://progresso_dia.tscn"],
	["Abertura (ônibus e campus)", "res://abertura.tscn"],
	["Dia de prova: planejar + prova (dia 36)", "res://agenda.tscn", "", "", 36],
	["Mapa do campus (2D antigo)", "res://mapa.tscn"],
	["Prova solta", "res://prova.tscn"],
	["Cena 48", "res://cena_48.tscn"],
	["Cenas do roteiro", "res://cenas_demo.tscn"],
	["Aviso + criação do personagem", "res://aviso.tscn"],
	["Algoritmos", "res://algoritmos_demo.tscn"],
	["Boletim", "res://boletim.tscn"],
	["Final: Equilíbrio", "res://final.tscn", "equilibrio"],
	["Final secreto: Ninguém passa sozinho", "res://final.tscn", "ninguem_passa_sozinho"],
	["Final: Nota alta, bateria baixa", "res://final.tscn", "bateria_baixa"],
	["Final: Quase lá", "res://final.tscn", "quase_la"],
	["Final: Recomeço", "res://final.tscn", "recomeco"],
	["Minijogo: Flashcards", "res://minijogos/teste.tscn", "", "flashcards"],
	["Aula: anotar a explicação", "res://minijogos/teste.tscn", "", "anotacoes"],
	["Minijogo: Mapa Mental", "res://minijogos/teste.tscn", "", "mapa_mental"],
	["Minijogo: Respiração", "res://minijogos/teste.tscn", "", "respiracao"],
	["App Tarefas (dia 9)", "res://minijogos/teste.tscn", "", "tarefas"],
	["App Revisão (dia 12)", "res://minijogos/teste.tscn", "", "revisao"],
	["Créditos", "res://creditos.tscn"],
	["Demo da UI (Marcelo)", "res://demo_ui.tscn"],
]

var _fundo: TextureRect
var _fade: ColorRect
var _ajustes: AjustesPopup
var _botoes: VBoxContainer
var _saindo: bool = false


func _ready() -> void:
	Som.humor(0)          # o menu sempre toca a música normal
	set_meta("sem_escala", true)   # o menu já tem letras grandes
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var periodo: String = _periodo_do_dia()

	# fundo com movimento lento
	_fundo = TextureRect.new()
	_fundo.texture = load(FUNDOS[periodo]) as Texture2D
	_fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.pivot_offset = Vector2(640, 360)
	add_child(_fundo)
	var zoom: Tween = create_tween().set_loops()
	zoom.tween_property(_fundo, "scale", Vector2(1.07, 1.07), 18.0).set_trans(Tween.TRANS_SINE)
	zoom.tween_property(_fundo, "scale", Vector2(1.0, 1.0), 18.0).set_trans(Tween.TRANS_SINE)

	# escurece o lado esquerdo para o texto aparecer
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.07, 0.09, 0.19, 0.93))
	grad.set_color(1, Color(0.07, 0.09, 0.19, 0.0))
	grad.add_point(0.42, Color(0.07, 0.09, 0.19, 0.78))
	var gt: GradientTexture2D = GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var sombra: TextureRect = TextureRect.new()
	sombra.texture = gt
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sombra.stretch_mode = TextureRect.STRETCH_SCALE
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sombra)

	# logo e frase
	var logo: TextureRect = TextureRect.new()
	logo.texture = load("res://assets/ui/logo_claro.png") as Texture2D
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.position = Vector2(80, 70)
	logo.size = Vector2(400, 101)
	add_child(logo)

	var frase: Label = _label("Passe no semestre sem destruir a saúde.", 19, Color("#f0a15c"))
	frase.position = Vector2(80, 192)
	add_child(frase)

	# menu
	_botoes = VBoxContainer.new()
	_botoes.position = Vector2(80, 262)
	_botoes.custom_minimum_size = Vector2(330, 0)
	_botoes.add_theme_constant_override("separation", 10)
	add_child(_botoes)

	var novo: Button = _botao("Novo jogo", true)
	novo.pressed.connect(_novo_jogo)
	var continuar: Button = _botao("Continuar")
	if Jogo.tem_save() and Jogo.carregar():
		continuar.text = "Continuar  ·  Dia %d" % Jogo.dia
		Jogo.novo_jogo()   # o save só é aplicado ao clicar em Continuar
		continuar.pressed.connect(_continuar)
	else:
		continuar.disabled = true
		continuar.tooltip_text = "Nenhum jogo salvo ainda"
		continuar.add_theme_color_override("font_disabled_color", Color("#6b7396"))
		continuar.add_theme_stylebox_override("disabled", UIStyle.box(Color(0.12, 0.15, 0.27, 0.7), 8, 12))
	_botao("Como jogar").pressed.connect(func() -> void: add_child(ComoJogar.new()))
	_botao("Ver elenco").pressed.connect(_ir.bind("res://elenco.tscn"))
	_botao("Ajustes").pressed.connect(_abrir_ajustes)
	_botao("Sair").pressed.connect(func() -> void: get_tree().quit())

	# atalhos para testar as telas (menu que abre para cima)
	var testes: MenuButton = MenuButton.new()
	testes.text = "Testar telas  ▴"
	testes.position = Vector2(430, 572)
	testes.add_theme_font_size_override("font_size", 14)
	testes.add_theme_color_override("font_color", Color("#cfd6ff"))
	testes.add_theme_stylebox_override("normal", UIStyle.box(Color(0.12, 0.15, 0.27, 0.85), 8, 10))
	testes.add_theme_stylebox_override("hover", UIStyle.box(Color("#34407a"), 8, 10))
	add_child(testes)
	var menu: PopupMenu = testes.get_popup()
	for i: int in range(TESTES.size()):
		menu.add_item(TESTES[i][0], i)
	menu.id_pressed.connect(func(id: int) -> void:
		Jogo.voltar_do_mapa = "res://tela_inicial.tscn"
		if TESTES[id].size() > 2 and TESTES[id][2] != "":
			Jogo.final_id = TESTES[id][2]
		if TESTES[id].size() > 3 and TESTES[id][3] != "":
			Jogo.variaveis["teste_minijogo"] = TESTES[id][3]
		if TESTES[id].size() > 4:   # começa um jogo novo já num dia adiantado
			Jogo.novo_jogo()
			Jogo.dia = int(TESTES[id][4])
			Jogo.capitulo = Jogo.capitulo_do_dia()
			for c: int in range(1, Jogo.capitulo):
				Jogo.capitulos_vistos.append(c)
			Jogo.cenas_vistas.append("rafa_monitoria")
		_ir(TESTES[id][1]))

	# rodapé
	var cvv: Label = _label("Precisa conversar com alguém? CVV · ligue 188 (24 h, gratuito)", 13, Color("#aab3e0"))
	cvv.position = Vector2(80, 652)
	add_child(cvv)
	var equipe: Label = _label("v0.2 · Bernardo, Gustavo, Lucas e Marcelo", 12, Color("#7f88b3"))
	equipe.position = Vector2(80, 676)
	add_child(equipe)

	_ajustes = AjustesPopup.new()
	add_child(_ajustes)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.9)

	# entrada dos botões
	var i: int = 0
	for b: Control in _botoes.get_children():
		b.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_interval(0.35 + i * 0.08)
		tw.tween_property(b, "modulate:a", 1.0, 0.35)
		i += 1
	novo.grab_focus()

	Som.musica("tema_principal")
	Som.ambiente("noite_grilos" if periodo == "noite" else "dia_passaros")


func _periodo_do_dia() -> String:
	var h: int = int(Time.get_datetime_dict_from_system()["hour"])
	if h >= 5 and h < 16:
		return "manha"
	if h >= 16 and h < 18:
		return "tarde"
	return "noite"


func _novo_jogo() -> void:
	Jogo.novo_jogo()
	_ir("res://aviso.tscn")   # aviso de conteúdo -> criação do personagem -> prólogo -> agenda


func _continuar() -> void:
	Jogo.carregar()
	_ir("res://agenda.tscn")


func _abrir_ajustes() -> void:
	_ajustes.abrir()


func _ir(cena: String) -> void:
	if _saindo:
		return
	_saindo = true
	var tw: Tween = create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.6)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(cena))


func _botao(texto: String, principal: bool = false) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(330, 50)
	b.add_theme_font_size_override("font_size", 19)
	if principal:
		UIStyle.style_button(b, Color("#2a9d8f"), Color("#34b8a8"))
	else:
		UIStyle.style_button(b, Color(0.12, 0.15, 0.27, 0.9), Color("#34407a"))
	var foco: StyleBoxFlat = UIStyle.box(Color(0, 0, 0, 0), 8, 12, Color("#f0a15c"), 2)
	b.add_theme_stylebox_override("focus", foco)
	_botoes.add_child(b)
	return b


func _label(t: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
