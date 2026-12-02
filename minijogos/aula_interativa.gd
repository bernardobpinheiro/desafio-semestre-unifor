class_name AulaInterativa
extends Minijogo
## A aula com uma atividade para o jogador (os minijogos agora ficam dentro das aulas).
## O professor apresenta a matéria do dia no quadro e propõe uma atividade, que muda de aula
## para aula:
##   "anotar"   · Anotar a explicação: clique só nos termos da matéria que passam pelo quadro
##   "pergunta" · Pergunta do professor: 3 questões rápidas valendo participação
##   "mapa"     · Exercício no quadro: ordene os tópicos (mapa mental, ordem topológica)
## O resultado multiplica o quanto você aprende na aula (Jogo.foco_aula, de ×0,7 a ×1,3).

var disciplina: String = "calculo"
var _tipo: String = "anotar"
var _topico: String = ""
var _painel: VBoxContainer
var _q: Array = []
var _i: int = 0
var _certas: int = 0

const PROF: Dictionary = {"calculo": ["helena", "Profa. Helena"], "logica": ["professor", "Prof. Ricardo"],
	"intro": ["professor", "Prof. João"], "discreta": ["professor", "Prof. Ricardo"]}
const TIPOS: Array[String] = ["anotar", "pergunta", "mapa"]


func montar() -> void:
	var fundo: TextureRect = TextureRect.new()
	fundo.texture = load("res://assets/cenarios/sala_de_aula.png") as Texture2D
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var prof: Personagem = Personagem.create(PROF[disciplina][0])
	prof.position = Vector2(1100, 700)
	prof.scale = Vector2(1.3, 1.3)
	prof.facing = -1
	prof.set_expression("smile")
	add_child(prof)
	_topico = Jogo.topico_da_aula(disciplina)
	# a atividade muda a cada aula (gira entre os 3 tipos)
	var n: int = int(Jogo.variaveis.get("aulas_feitas", 0))
	Jogo.variaveis["aulas_feitas"] = n + 1
	_tipo = TIPOS[n % TIPOS.size()]
	# quadro com a matéria
	var q: MarginContainer = MarginContainer.new()
	q.position = Vector2(290, 105)
	q.custom_minimum_size = Vector2(700, 0)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(q)
	var qv: VBoxContainer = VBoxContainer.new()
	q.add_child(qv)
	qv.add_child(_giz("%s · aula do dia %d" % [Jogo.NOMES_DISCIPLINAS[disciplina], Jogo.dia], 16, Color("#cfe8d9")))
	qv.add_child(_giz("Hoje: " + str(Jogo.topicos[_topico]["nome"]), 30, Color.WHITE))
	var nomes: Dictionary = {"anotar": "Atividade: anotar a explicação", "pergunta": "Atividade: perguntas para a turma", "mapa": "Atividade: exercício no quadro"}
	qv.add_child(_giz(nomes[_tipo], 18, Color("#f6f1c8")))
	# caixa do professor explicando a atividade
	var caixa: PanelContainer = PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UIStyle.box(Color(0.1, 0.12, 0.22, 0.95), 10, 16))
	caixa.position = Vector2(150, 420)
	caixa.custom_minimum_size = Vector2(800, 0)
	add_child(caixa)
	_painel = VBoxContainer.new()
	_painel.add_theme_constant_override("separation", 10)
	caixa.add_child(_painel)
	_painel.add_child(label(PROF[disciplina][1], 14, LARANJA, false))
	var fala: Dictionary = {
		"anotar": "Hoje é explicação no quadro. Anotem só o que é da matéria: conversa paralela não cai na prova.",
		"pergunta": "Vou fazer umas perguntas rápidas sobre a matéria. Quem participa aprende mais. Vamos lá?",
		"mapa": "Exercício: venham ao quadro e coloquem os tópicos na ordem certa. Lembrem: não dá para pular a base.",
	}
	var l: Label = label(Jogo.texto(fala[_tipo]), 17, TEXTO, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(760, 0)
	_painel.add_child(l)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_painel.add_child(h)
	var ir: Button = botao("Participar", TEAL, 200, 44)
	ir.pressed.connect(_comecar)
	h.add_child(ir)
	var so: Button = botao("Só assistir (aprende menos)", Color("#2b3450"), 280, 44)
	so.pressed.connect(func() -> void: fechar({"foco": 0.85}))
	h.add_child(so)


func _comecar() -> void:
	match _tipo:
		"anotar":
			var a: Anotacoes = Anotacoes.new()
			a.disciplina = disciplina
			a.titulo = "Aula de %s · anotando a explicação" % Jogo.NOMES_CURTOS[disciplina]
			add_child(a)
			var r: Dictionary = await a.terminou
			fechar({"foco": float(r.get("multiplicador", 1.0))})
		"mapa":
			var m: MapaMental = MapaMental.new()
			m.disciplina = disciplina
			add_child(m)
			var r2: Dictionary = await m.terminou
			fechar({"foco": 1.3 if bool(r2.get("valido", false)) else 0.9})
		"pergunta":
			_perguntas()


# ---------------------------------------------------------------- perguntas da turma

func _perguntas() -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/provas.json"))
	for d: Dictionary in dados["disciplinas"]:
		if d["id"] == disciplina:
			var qs: Array = (d["questoes"] as Array).duplicate()
			var semente: int = Jogo.dia * 7
			for k: int in range(3):
				_q.append(qs[(semente + k * 3) % qs.size()])
	_i = 0
	_mostrar()


func _mostrar() -> void:
	for c: Node in _painel.get_children():
		c.queue_free()
	var q: Dictionary = _q[_i]
	_painel.add_child(label("Pergunta %d de 3 · acertos: %d" % [_i + 1, _certas], 13, LARANJA, false))
	var p: Label = label(str(q["pergunta"]), 18, TEXTO, false)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD
	p.custom_minimum_size = Vector2(760, 0)
	_painel.add_child(p)
	var g: GridContainer = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_painel.add_child(g)
	var letras: Array[String] = ["A", "B", "C", "D"]
	for k: int in range((q["alternativas"] as Array).size()):
		var b: Button = botao("%s) %s" % [letras[k], q["alternativas"][k]], Color("#2b3450"), 378, 44)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.pressed.connect(_responder.bind(k, g))
		g.add_child(b)


func _responder(k: int, g: GridContainer) -> void:
	var q: Dictionary = _q[_i]
	var certo: bool = k == int(q["correta"])
	if certo:
		_certas += 1
	for b: Node in g.get_children():
		(b as Button).disabled = true
		if b.get_index() == int(q["correta"]):
			UIStyle.style_button(b as Button, TEAL, TEAL)
		elif b.get_index() == k:
			UIStyle.style_button(b as Button, CORAL, CORAL)
	Som.efeito("prova_acerto" if certo else "prova_erro", -4.0)
	var ex: Label = label(("Isso! " if certo else "Quase. ") + str(q.get("explicacao", "")), 15, VERDE if certo else LARANJA, false)
	ex.autowrap_mode = TextServer.AUTOWRAP_WORD
	ex.custom_minimum_size = Vector2(760, 0)
	_painel.add_child(ex)
	var ok: Button = botao("Próxima" if _i < 2 else "Terminar a aula", TEAL, 220, 40)
	ok.pressed.connect(func() -> void:
		_i += 1
		if _i >= _q.size():
			fechar({"foco": 0.8 + 0.5 * _certas / 3.0})
		else:
			_mostrar())
	_painel.add_child(ok)


func _giz(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = label(t, tamanho, cor, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size = Vector2(690, 0)
	return l
