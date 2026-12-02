class_name Flashcards
extends Minijogo
## Minijogo Flashcards (cena 35): revisão rápida com repetição espaçada, em forma de quiz.
## A carta mostra a pergunta e 3 respostas; o relógio corre. Quanto mais rápido acertar,
## mais tempo a carta demora para voltar (repetição espaçada):
##   errou ou deixou o tempo acabar -> "errei"  (volta amanhã)
##   acertou devagar                -> "difícil" (volta um pouco depois)
##   acertou rápido                 -> "fácil"   (volta bem mais tarde)
## Acertos seguidos fazem combo. Revisar devolve a memória do tópico.

const TEMPO_CARTA: float = 7.0
const RAPIDO: float = 3.5

var lista: Array = []
var _todas: Array = []
var _i: int = 0
var _combo: int = 0
var _melhor_combo: int = 0
var _acertos: int = 0
var _t: float = 0.0
var _respondendo: bool = false
var _titulo: Label
var _sub: Label
var _carta: PanelContainer
var _pergunta: Label
var _opcoes: VBoxContainer
var _relogio: ProgressBar
var _combo_txt: Label
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func montar() -> void:
	if lista.is_empty():
		lista = Jogo.cartas_de_hoje(6)
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/flashcards.json"))
	_todas = (dados as Dictionary)["cartas"] if typeof(dados) == TYPE_DICTIONARY else []
	_titulo = label("Flashcards · Revisão", 26)
	no_centro(_titulo, 40, 800)
	_sub = label("", 15, SUAVE)
	no_centro(_sub, 80, 800)
	_combo_txt = label("", 22, LARANJA)
	no_centro(_combo_txt, 112, 400)

	_carta = PanelContainer.new()
	_carta.add_theme_stylebox_override("panel", UIStyle.box(Color("#f4f2ee"), 16, 24))
	_carta.position = Vector2(390, 150)
	_carta.custom_minimum_size = Vector2(500, 150)
	_carta.pivot_offset = Vector2(250, 75)
	add_child(_carta)
	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_carta.add_child(v)
	_pergunta = label("", 26, Color("#1c2340"))
	_pergunta.autowrap_mode = TextServer.AUTOWRAP_WORD
	_pergunta.custom_minimum_size = Vector2(450, 0)
	v.add_child(_pergunta)

	_relogio = ProgressBar.new()
	_relogio.show_percentage = false
	_relogio.max_value = TEMPO_CARTA
	_relogio.add_theme_stylebox_override("fill", UIStyle.box(LARANJA, 6, 0))
	_relogio.add_theme_stylebox_override("background", UIStyle.box(Color("#2f3756"), 6, 0))
	_relogio.custom_minimum_size = Vector2(500, 10)
	no_centro(_relogio, 318, 500)

	_opcoes = VBoxContainer.new()
	_opcoes.add_theme_constant_override("separation", 10)
	no_centro(_opcoes, 350, 500)
	no_centro(label("Rápido = a carta demora mais a voltar. Errou = ela volta amanhã.", 13, SUAVE), 560, 800)

	if lista.is_empty():
		_titulo.text = "Nada para revisar hoje"
		_sub.text = "Todas as cartas estão em dia. Volte amanhã!"
		_carta.visible = false
		_relogio.visible = false
		var ok: Button = botao("Continuar", TEAL, 200, 46)
		no_centro(ok, 300, 200)
		ok.pressed.connect(func() -> void: fechar({"acertos": 0, "total": 0}))
		return
	_mostrar_carta()


func _mostrar_carta() -> void:
	var c: Dictionary = lista[_i]
	_titulo.text = "Flashcards · %s" % Jogo.NOMES_DISCIPLINAS[c["disciplina"]]
	_sub.text = "Carta %d de %d · %s" % [_i + 1, lista.size(), Jogo.topicos[c["topico"]]["nome"]]
	_combo_txt.text = ("Combo ×%d" % _combo) if _combo >= 2 else ""
	_pergunta.text = c["frente"]
	for b: Node in _opcoes.get_children():
		b.queue_free()
	# 3 respostas: a certa e duas de outras cartas
	var outras: Array = _todas.filter(func(x: Dictionary) -> bool: return x["id"] != c["id"] and x["verso"] != c["verso"])
	outras.shuffle()
	var respostas: Array = [c["verso"]]
	for x: Dictionary in outras:
		if respostas.size() >= 3:
			break
		if x["disciplina"] == c["disciplina"] or outras.size() < 6:
			respostas.append(x["verso"])
	while respostas.size() < 3 and not outras.is_empty():
		respostas.append(outras.pop_back()["verso"])
	respostas.shuffle()
	for r: String in respostas:
		var b: Button = botao(r, Color("#2b3450"), 500, 50)
		b.pressed.connect(_responder.bind(b, r == c["verso"]))
		_opcoes.add_child(b)
	_t = 0.0
	_respondendo = true
	_carta.scale = Vector2(0.9, 0.9)
	create_tween().tween_property(_carta, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.efeito("pagina_virando", -6.0)


func _process(delta: float) -> void:
	if not _respondendo:
		return
	_t += delta
	_relogio.value = TEMPO_CARTA - _t
	if _t >= TEMPO_CARTA:
		_responder(null, false)


func _responder(b: Button, certo: bool) -> void:
	if not _respondendo:
		return
	_respondendo = false
	var resposta: String = "errei"
	if certo:
		resposta = "facil" if _t <= RAPIDO else "dificil"
		_acertos += 1
		_combo += 1
		_melhor_combo = maxi(_melhor_combo, _combo)
		Som.efeito("prova_acerto", -4.0)
	else:
		_combo = 0
		Som.efeito("prova_erro", -4.0)
	Jogo.responder_carta(lista[_i], resposta)
	# mostra a certa em verde e a escolhida errada em vermelho
	for o: Node in _opcoes.get_children():
		var ob: Button = o as Button
		ob.disabled = true
		if ob.text == str(lista[_i]["verso"]):
			UIStyle.style_button(ob, TEAL, TEAL)
		elif ob == b:
			UIStyle.style_button(ob, CORAL, CORAL)
	_combo_txt.text = {"facil": "Rápido! Volta bem depois", "dificil": "Certo! Volta em alguns dias", "errei": "Volta amanhã"}[resposta]
	await get_tree().create_timer(0.9).timeout
	_i += 1
	if _i >= lista.size():
		_resumo()
	else:
		_mostrar_carta()


func _resumo() -> void:
	_carta.visible = false
	_relogio.visible = false
	for b: Node in _opcoes.get_children():
		b.queue_free()
	_titulo.text = "Revisão concluída!"
	_sub.text = "%d de %d certas · maior combo: %d. A memória desses tópicos voltou a subir." % [_acertos, lista.size(), _melhor_combo]
	_combo_txt.text = ""
	var ok: Button = botao("Continuar", TEAL, 200, 46)
	no_centro(ok, 300, 200)
	ok.pressed.connect(func() -> void: fechar({"acertos": _acertos, "total": lista.size()}))
	ok.grab_focus()
