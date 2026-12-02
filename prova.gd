extends Control
## Prova de teste: escolhe a disciplina, responde às questões de data/provas.json
## na caixa de prova (ExamBox) e vê a nota no final.

const ARQUIVO: String = "res://data/provas.json"
const PAINEL: Color = Color(0.12, 0.145, 0.25, 0.95)
const TEXTO: Color = Color("#e8ecff")
const SUAVE: Color = Color("#aab3e0")

var dados: Dictionary = {}
var exam: ExamBox = ExamBox.new()
var _camada: CanvasLayer = CanvasLayer.new()
var _painel: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo: TextureRect = TextureRect.new()
	fundo.texture = load("res://assets/cenarios/sala_de_aula_sem_alunos.png") as Texture2D
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var escuro: ColorRect = ColorRect.new()
	escuro.color = Color(0.04, 0.05, 0.12, 0.55)
	escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(escuro)
	add_child(exam)
	_camada.layer = 16
	add_child(_camada)

	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if typeof(lido) == TYPE_DICTIONARY:
		dados = lido as Dictionary
	Som.musica("semana_de_provas")
	Som.parar_ambiente()
	_escolher_disciplina()


func _escolher_disciplina() -> void:
	var v: VBoxContainer = _abrir_painel("Qual prova?")
	v.add_child(_label("Semana de Provas · escolha a disciplina", 14, SUAVE))
	for d: Dictionary in dados.get("disciplinas", []):
		var b: Button = _botao("%s  ·  %d questões" % [d["nome"], (d["questoes"] as Array).size()])
		b.pressed.connect(_fazer_prova.bind(d))
		v.add_child(b)
	var voltar: Button = _botao("Voltar ao menu", Color("#1f2540"))
	voltar.pressed.connect(_menu)
	v.add_child(voltar)


func _fazer_prova(d: Dictionary) -> void:
	_fechar_painel()
	var questoes: Array = d["questoes"]
	var acertos: int = 0
	var segundos: int = int(dados.get("segundos_por_questao", 60))
	for i: int in range(questoes.size()):
		var q: Dictionary = questoes[i]
		exam.show_question(str(d["nome"]), i + 1, questoes.size(), str(q["pergunta"]),
			q["alternativas"], int(q["correta"]), 0.8, segundos)
		var certo: bool = await _resposta()
		if certo:
			acertos += 1
		Som.efeito("prova_acerto" if certo else "prova_erro")
		await _mostrar_correcao(q, certo)
	Jogo.notas[str(d["id"])] = snappedf(10.0 * acertos / maxf(questoes.size(), 1), 0.1)   # vai para o boletim
	_resultado(str(d["nome"]), acertos, questoes.size())


## Espera o jogador responder (ou o tempo acabar) e devolve se acertou.
func _resposta() -> bool:
	var estado: Dictionary = {"pronto": false, "certo": false}
	var ao_responder: Callable = func(_i: int, certo: bool) -> void:
		estado["pronto"] = true
		estado["certo"] = certo
	var ao_acabar: Callable = func() -> void:
		estado["pronto"] = true
	exam.answered.connect(ao_responder)
	exam.time_up.connect(ao_acabar)
	while not bool(estado["pronto"]):
		await get_tree().process_frame
	exam.answered.disconnect(ao_responder)
	exam.time_up.disconnect(ao_acabar)
	return bool(estado["certo"])


func _mostrar_correcao(q: Dictionary, certo: bool) -> void:
	var v: VBoxContainer = _abrir_painel("Certo!" if certo else "Não foi dessa vez")
	(v.get_child(0) as Label).add_theme_color_override("font_color", Color("#7fd6a4") if certo else Color("#ff8a7a"))
	var letra: String = "ABCD"[int(q["correta"])]
	v.add_child(_label("Resposta: %s) %s" % [letra, (q["alternativas"] as Array)[int(q["correta"])]], 16, TEXTO))
	var e: Label = _label(str(q["explicacao"]), 15, SUAVE)
	e.autowrap_mode = TextServer.AUTOWRAP_WORD
	e.custom_minimum_size = Vector2(440, 0)
	v.add_child(e)
	var prox: Button = _botao("Próxima")
	v.add_child(prox)
	prox.grab_focus()
	await prox.pressed
	_fechar_painel()


func _resultado(nome: String, acertos: int, total: int) -> void:
	Som.efeito("resultado_nota")
	var nota: float = 10.0 * acertos / maxf(total, 1)
	var v: VBoxContainer = _abrir_painel("Resultado · " + nome)
	var n: Label = _label(("%.1f" % nota).replace(".", ","), 56, Color("#7fd6a4") if nota >= 7.0 else Color("#f0a15c"))
	v.add_child(n)
	v.add_child(_label("Você acertou %d de %d questões." % [acertos, total], 16, TEXTO))
	v.add_child(_label("Aprovado(a) nesta prova!" if nota >= 7.0 else "Abaixo de 7: revise e tente de novo.", 15, SUAVE))
	var outra: Button = _botao("Fazer outra prova")
	outra.pressed.connect(func() -> void:
		_fechar_painel()
		_escolher_disciplina())
	v.add_child(outra)
	var menu: Button = _botao("Voltar ao menu", Color("#1f2540"))
	menu.pressed.connect(_menu)
	v.add_child(menu)


func _menu() -> void:
	get_tree().change_scene_to_file("res://tela_inicial.tscn")


# ------------------------------------------------------------------ ajudantes

func _abrir_painel(titulo: String) -> VBoxContainer:
	_fechar_painel()
	_painel = PanelContainer.new()
	_painel.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 14, 26))
	_painel.set_anchors_preset(Control.PRESET_CENTER)
	_painel.custom_minimum_size = Vector2(500, 0)
	_painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_camada.add_child(_painel)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_painel.add_child(v)
	v.add_child(_label(titulo, 24, TEXTO))
	return v


func _fechar_painel() -> void:
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
	_painel = null


func _botao(texto: String, cor: Color = Color("#2a9d8f")) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 44)
	UIStyle.style_button(b, cor, cor.lightened(0.15))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _label(t: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
