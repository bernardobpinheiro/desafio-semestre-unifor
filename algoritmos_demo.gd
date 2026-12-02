extends Control
## Tela de demonstração dos algoritmos do jogo (abre pelo "Testar telas" da tela inicial).
## Cada aba mostra um algoritmo funcionando com os dados do jogo:
##   Rotas (Dijkstra + Heap) · Agenda (Mochila) · Tópicos (Ordenação topológica)
##   Humor (Cadeia de Markov) · Estudo (Esquecimento + Yerkes-Dodson)

const FUNDO: Color = Color("#141a33")
const PAINEL: Color = Color("#1f2540")
const TEXTO: Color = Color("#e8ecff")
const SUAVE: Color = Color("#aab3e0")
const TEAL: Color = Color("#2a9d8f")
const LARANJA: Color = Color("#f0a15c")
const AZUL: Color = Color("#7fb3d5")
const CORES_HUMOR: Array[Color] = [Color("#7fd6a4"), Color("#8f98c4"), Color("#f6c445"), Color("#ff8a7a"), Color("#e04f5f")]

var rotas: Rotas = Rotas.new()

# aba Rotas
var _mapa: MapaCampus
var _origem: OptionButton
var _destino: OptionButton
var _saudavel: CheckButton
var _chuva: CheckButton
var _resultado_rota: Label
# aba Agenda
var _atividades: Array = [
	{"nome": "Estudar Grafos", "blocos": 4, "valor": 30.0, "minha": true},
	{"nome": "Almoço completo", "blocos": 2, "valor": 24.0, "minha": true},
	{"nome": "Grupo de estudo", "blocos": 4, "valor": 26.0, "minha": true},
	{"nome": "Pausa na convivência", "blocos": 1, "valor": 12.0, "minha": false},
	{"nome": "Conversa com a Bia", "blocos": 2, "valor": 16.0, "minha": true},
	{"nome": "Revisar Lógica", "blocos": 3, "valor": 15.0, "minha": false},
	{"nome": "Estudar Cálculo 3 h", "blocos": 6, "valor": 22.0, "minha": false},
	{"nome": "Lanche rápido", "blocos": 1, "valor": 6.0, "minha": false},
]
var _capacidade: SpinBox
var _tabela: TabelaPD
var _resultado_agenda: Label
var _lista_agenda: VBoxContainer
# aba Tópicos
var _topicos: Dictionary = {}
var _disciplina: OptionButton
var _col_arquivo: VBoxContainer
var _col_ordem: VBoxContainer
# aba Humor
var _estresse_h: HSlider
var _energia_h: HSlider
var _grade_markov: GridContainer
var _linha_dia: HBoxContainer
var _tendencia: VBoxContainer
# aba Estudo
var _curva_esq: Curvas
var _curva_yd: Curvas
var _estresse_e: HSlider
var _dominio_e: HSlider
var _resultado_estudo: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = FUNDO
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var titulo: Label = _label("Algoritmos do jogo", 26, TEXTO)
	titulo.position = Vector2(28, 16)
	add_child(titulo)
	var sub: Label = _label("Cada aba usa os dados do jogo (data/campus.json, data/topicos.json). Mude os controles e veja o resultado.", 14, SUAVE)
	sub.position = Vector2(30, 52)
	add_child(sub)
	var voltar: Button = Button.new()
	voltar.text = "Voltar ao menu"
	UIStyle.style_button(voltar, PAINEL, Color("#34407a"))
	voltar.position = Vector2(1100, 20)
	voltar.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://tela_inicial.tscn"))
	add_child(voltar)

	var abas: TabContainer = TabContainer.new()
	abas.position = Vector2(24, 82)
	abas.size = Vector2(1232, 620)
	abas.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 12, 16))
	abas.add_theme_font_size_override("font_size", 15)
	add_child(abas)
	abas.add_child(_aba_rotas())
	abas.add_child(_aba_agenda())
	abas.add_child(_aba_topicos())
	abas.add_child(_aba_humor())
	abas.add_child(_aba_estudo())
	for i: int in range(abas.get_tab_count()):
		abas.set_tab_title(i, ["Rotas · Dijkstra + Heap", "Agenda · Mochila (PD)", "Tópicos · Ordenação topológica",
			"Humor · Cadeia de Markov", "Estudo · Esquecimento + Yerkes-Dodson"][i])

	_atualizar_rota()
	_atualizar_agenda()
	_atualizar_topicos()
	_atualizar_humor()
	_atualizar_estudo()
	Som.musica("tema_principal")


# ================================================================ ROTAS

func _aba_rotas() -> Control:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	_mapa = MapaCampus.new()
	_mapa.rotas = rotas
	_mapa.custom_minimum_size = Vector2(800, 520)
	h.add_child(_mapa)

	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	h.add_child(v)
	_origem = _opcoes_locais(v, "De:", "parada")
	_destino = _opcoes_locais(v, "Para:", "bloco_aulas")
	_saudavel = CheckButton.new()
	_saudavel.text = "Rota saudável (prefere a sombra)"
	_saudavel.toggled.connect(func(_b: bool) -> void: _atualizar_rota())
	v.add_child(_saudavel)
	_chuva = CheckButton.new()
	_chuva.text = "Está chovendo (sol: +30% de tempo)"
	_chuva.toggled.connect(func(_b: bool) -> void: _atualizar_rota())
	v.add_child(_chuva)
	_resultado_rota = _label("", 15, TEXTO)
	_resultado_rota.autowrap_mode = TextServer.AUTOWRAP_WORD
	_resultado_rota.custom_minimum_size = Vector2(360, 0)
	v.add_child(_resultado_rota)

	v.add_child(HSeparator.new())
	v.add_child(_label("Heap: tarefas ordenadas pelo prazo", 15, LARANJA))
	var tarefas: Array = [
		{"nome": "Trabalho de Introdução", "prazo": 19}, {"nome": "Lista de Cálculo", "prazo": 12},
		{"nome": "Prova de Discreta", "prazo": 38}, {"nome": "Exercícios de Lógica", "prazo": 9},
		{"nome": "Seminário de Discreta", "prazo": 26},
	]
	for t: Dictionary in FilaPrioridade.ordenar_por_prazo(tarefas):
		v.add_child(_label("Dia %d  ·  %s" % [t["prazo"], t["nome"]], 14, SUAVE))
	return _aba("Rotas", h)


func _opcoes_locais(pai: Control, rotulo: String, inicial: String) -> OptionButton:
	var linha: HBoxContainer = HBoxContainer.new()
	pai.add_child(linha)
	var l: Label = _label(rotulo, 15, SUAVE)
	l.custom_minimum_size = Vector2(50, 0)
	linha.add_child(l)
	var o: OptionButton = OptionButton.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var i: int = 0
	for id: String in rotas.locais:
		if id.begins_with("passarela"):
			continue
		o.add_item(rotas.locais[id]["nome"])
		o.set_item_metadata(i, id)
		if id == inicial:
			o.select(i)
		i += 1
	o.item_selected.connect(func(_i: int) -> void: _atualizar_rota())
	linha.add_child(o)
	return o


func _atualizar_rota() -> void:
	var de: String = _origem.get_item_metadata(_origem.selected)
	var para: String = _destino.get_item_metadata(_destino.selected)
	var r: Dictionary = rotas.menor_caminho(de, para, _saudavel.button_pressed, _chuva.button_pressed)
	_mapa.mostrar(r["caminho"], _chuva.button_pressed)
	var nomes: Array[String] = []
	for id: String in r["caminho"]:
		nomes.append(rotas.locais[id]["nome"])
	_resultado_rota.text = "Tempo: %.1f min   ·   ao sol: %.1f min\nÁgua perdida: −%.1f   ·   bebedouros no caminho: %d\n\nCaminho: %s" % [
		r["minutos"], r["no_sol"], r["agua"], r["bebedouros"], "  →  ".join(nomes)]


# ================================================================ AGENDA

func _aba_agenda() -> Control:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	var esq: VBoxContainer = VBoxContainer.new()
	esq.custom_minimum_size = Vector2(420, 0)
	esq.add_theme_constant_override("separation", 6)
	h.add_child(esq)
	esq.add_child(_label("Marque a SUA agenda (cada bloco = 30 min):", 15, SUAVE))
	for a: Dictionary in _atividades:
		var c: CheckBox = CheckBox.new()
		c.text = "%s  ·  %d bloco(s)  ·  %d pts" % [a["nome"], a["blocos"], int(a["valor"])]
		c.button_pressed = a["minha"]
		c.toggled.connect(func(b: bool) -> void:
			a["minha"] = b
			_atualizar_agenda())
		esq.add_child(c)
	var cap: HBoxContainer = HBoxContainer.new()
	esq.add_child(cap)
	cap.add_child(_label("Blocos livres no dia: ", 15, SUAVE))
	_capacidade = SpinBox.new()
	_capacidade.min_value = 1
	_capacidade.max_value = 20
	_capacidade.value = 14
	_capacidade.value_changed.connect(func(_v: float) -> void: _atualizar_agenda())
	cap.add_child(_capacidade)
	_resultado_agenda = _label("", 16, TEXTO)
	_resultado_agenda.autowrap_mode = TextServer.AUTOWRAP_WORD
	_resultado_agenda.custom_minimum_size = Vector2(400, 0)
	esq.add_child(_resultado_agenda)

	var dir: VBoxContainer = VBoxContainer.new()
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dir)
	dir.add_child(_label("Melhor agenda (calculada pela mochila):", 15, LARANJA))
	_lista_agenda = VBoxContainer.new()
	dir.add_child(_lista_agenda)
	dir.add_child(_label("Tabela da programação dinâmica · dp[i][c] = max(dp[i−1][c], dp[i−1][c − blocos] + valor)", 13, SUAVE))
	_tabela = TabelaPD.new()
	_tabela.custom_minimum_size = Vector2(760, 300)
	dir.add_child(_tabela)
	return _aba("Agenda", h)


func _atualizar_agenda() -> void:
	var cap: int = int(_capacidade.value)
	var r: Dictionary = Mochila.melhor_agenda(_atividades, cap)
	var minhas: Array = []
	var blocos: int = 0
	for i: int in range(_atividades.size()):
		if _atividades[i]["minha"]:
			minhas.append(i)
			blocos += int(_atividades[i]["blocos"])
	var meu: float = Mochila.valor_de(_atividades, minhas)
	var txt: String = "Sua agenda: %d pts em %d blocos\nMelhor possível: %d pts em %d blocos\n" % [int(meu), blocos, int(r["valor"]), r["usados"]]
	if blocos > cap:
		txt += "Sua agenda não cabe no dia (%d de %d blocos)!" % [blocos, cap]
	else:
		txt += "Eficiência: %d%%" % int(round(100.0 * meu / maxf(r["valor"], 1.0)))
	_resultado_agenda.text = txt
	for c: Node in _lista_agenda.get_children():
		c.queue_free()
	for i: int in r["escolhidas"]:
		var a: Dictionary = _atividades[i]
		_lista_agenda.add_child(_label("✓ %s  (%d bloco(s), %d pts)" % [a["nome"], a["blocos"], int(a["valor"])], 14, TEXTO if a["minha"] else LARANJA))
	_tabela.mostrar(_atividades, r, cap)


# ================================================================ TÓPICOS

func _aba_topicos() -> Control:
	_topicos = OrdemTopologica.carregar()
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_disciplina = OptionButton.new()
	for d: Dictionary in _topicos.get("disciplinas", []):
		_disciplina.add_item(d["nome"])
	_disciplina.item_selected.connect(func(_i: int) -> void: _atualizar_topicos())
	_disciplina.custom_minimum_size = Vector2(320, 0)
	var topo: HBoxContainer = HBoxContainer.new()
	topo.add_child(_label("Disciplina: ", 15, SUAVE))
	topo.add_child(_disciplina)
	v.add_child(topo)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 60)
	v.add_child(h)
	_col_arquivo = VBoxContainer.new()
	_col_arquivo.custom_minimum_size = Vector2(440, 0)
	h.add_child(_col_arquivo)
	_col_ordem = VBoxContainer.new()
	h.add_child(_col_ordem)
	return _aba("Tópicos", v)


func _atualizar_topicos() -> void:
	for c: Node in _col_arquivo.get_children() + _col_ordem.get_children():
		c.queue_free()
	var d: Dictionary = _topicos["disciplinas"][_disciplina.selected]
	var nomes: Dictionary = {}
	for t: Dictionary in d["topicos"]:
		nomes[t["id"]] = t["nome"]
	_col_arquivo.add_child(_label("Como está no arquivo (misturado)", 16, SUAVE))
	for t: Dictionary in d["topicos"]:
		var req: Array[String] = []
		for r: String in t["requer"]:
			req.append(nomes[r])
		_col_arquivo.add_child(_label("• %s%s" % [t["nome"], ("   (precisa de: %s)" % ", ".join(req)) if not req.is_empty() else ""], 14, SUAVE))
	_col_ordem.add_child(_label("Ordem de estudo (ordenação topológica)", 16, LARANJA))
	var i: int = 1
	for id: String in OrdemTopologica.ordenar(d["topicos"]):
		_col_ordem.add_child(_label("%d.  %s" % [i, nomes[id]], 17, TEXTO))
		i += 1
	var liberados: Array[String] = OrdemTopologica.liberados(d["topicos"], [])
	var lib: Array[String] = []
	for id: String in liberados:
		lib.append(nomes[id])
	_col_ordem.add_child(_label("\nLiberados no começo do semestre: " + ", ".join(lib), 14, TEAL))


# ================================================================ HUMOR

func _aba_humor() -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var controles: HBoxContainer = HBoxContainer.new()
	controles.add_theme_constant_override("separation", 30)
	v.add_child(controles)
	_estresse_h = _slider(controles, "Estresse", 78.0, _atualizar_humor)
	_energia_h = _slider(controles, "Energia", 36.0, _atualizar_humor)
	var sim: Button = Button.new()
	sim.text = "Simular outro dia"
	UIStyle.style_button(sim, TEAL, TEAL.lightened(0.15))
	sim.pressed.connect(_simular)
	controles.add_child(sim)

	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 50)
	v.add_child(h)
	var col1: VBoxContainer = VBoxContainer.new()
	h.add_child(col1)
	col1.add_child(_label("Matriz de transição (linha = humor agora, coluna = próxima hora)", 14, SUAVE))
	_grade_markov = GridContainer.new()
	_grade_markov.columns = 5
	_grade_markov.add_theme_constant_override("h_separation", 6)
	_grade_markov.add_theme_constant_override("v_separation", 6)
	col1.add_child(_grade_markov)
	var col2: VBoxContainer = VBoxContainer.new()
	h.add_child(col2)
	col2.add_child(_label("Tendência no longo prazo", 14, SUAVE))
	_tendencia = VBoxContainer.new()
	col2.add_child(_tendencia)

	v.add_child(_label("Um dia simulado (uma mudança por hora, das 07:00 às 22:00):", 14, SUAVE))
	_linha_dia = HBoxContainer.new()
	_linha_dia.add_theme_constant_override("separation", 4)
	v.add_child(_linha_dia)
	return _aba("Humor", v)


func _atualizar_humor() -> void:
	var m: Array = Humor.matriz(_estresse_h.value, _energia_h.value)
	for c: Node in _grade_markov.get_children():
		c.queue_free()
	_grade_markov.add_child(_label("", 14, SUAVE))
	for e: String in Humor.ESTADOS:
		var l: Label = _label(e, 14, SUAVE)
		l.custom_minimum_size = Vector2(96, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_grade_markov.add_child(l)
	for i: int in range(Humor.ESTADOS.size()):
		var nome: Label = _label(Humor.ESTADOS[i], 14, CORES_HUMOR[i])
		nome.custom_minimum_size = Vector2(90, 34)
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_grade_markov.add_child(nome)
		for j: int in range(Humor.ESTADOS.size()):
			var p: float = m[i][j]
			var cel: PanelContainer = PanelContainer.new()
			cel.add_theme_stylebox_override("panel", UIStyle.box(CORES_HUMOR[j].darkened(0.75 - 0.6 * p), 6, 6))
			var t: Label = _label("%d%%" % int(round(p * 100)), 15, TEXTO)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cel.add_child(t)
			_grade_markov.add_child(cel)
	for c: Node in _tendencia.get_children():
		c.queue_free()
	var tend: Array = Humor.tendencia(m)
	for i: int in range(Humor.ESTADOS.size()):
		var linha: HBoxContainer = HBoxContainer.new()
		var n: Label = _label(Humor.ESTADOS[i], 14, CORES_HUMOR[i])
		n.custom_minimum_size = Vector2(90, 0)
		linha.add_child(n)
		var b: ProgressBar = ProgressBar.new()
		b.custom_minimum_size = Vector2(220, 16)
		b.show_percentage = false
		b.value = tend[i] * 100.0
		b.add_theme_stylebox_override("fill", UIStyle.box(CORES_HUMOR[i], 4, 0))
		b.add_theme_stylebox_override("background", UIStyle.box(Color("#2b3358"), 4, 0))
		linha.add_child(b)
		linha.add_child(_label("  %d%%" % int(round(tend[i] * 100)), 14, TEXTO))
		_tendencia.add_child(linha)
	_simular(7)


func _simular(semente: int = 0) -> void:
	var m: Array = Humor.matriz(_estresse_h.value, _energia_h.value)
	for c: Node in _linha_dia.get_children():
		c.queue_free()
	var dia: Array[int] = Humor.simular_dia(0, 32, m, semente)
	for h: int in range(dia.size()):
		var cel: PanelContainer = PanelContainer.new()
		cel.add_theme_stylebox_override("panel", UIStyle.box(CORES_HUMOR[dia[h]], 6, 6))
		var v: VBoxContainer = VBoxContainer.new()
		cel.add_child(v)
		v.add_child(_label("%02d h" % (7 + h), 12, FUNDO))
		v.add_child(_label(Humor.ESTADOS[dia[h]], 11, FUNDO))
		cel.custom_minimum_size = Vector2(68, 0)
		_linha_dia.add_child(cel)


# ================================================================ ESTUDO

func _aba_estudo() -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	v.add_child(h)

	var c1: VBoxContainer = VBoxContainer.new()
	h.add_child(c1)
	c1.add_child(_label("Curva do esquecimento: quanto você lembra (14 dias)", 15, TEXTO))
	_curva_esq = Curvas.new()
	_curva_esq.custom_minimum_size = Vector2(580, 340)
	_curva_esq.rotulo_x = "dias"
	_curva_esq.rotulo_y = "lembrança"
	_curva_esq.max_x = 14.0
	c1.add_child(_curva_esq)
	c1.add_child(_label("Laranja: estudou no dia 0 e nunca revisou.\nVerde: revisou nos dias 2 e 6 dormindo 8 h.  Lilás: revisou nos mesmos dias virando a noite.", 13, SUAVE))

	var c2: VBoxContainer = VBoxContainer.new()
	h.add_child(c2)
	c2.add_child(_label("Yerkes-Dodson: rendimento × estresse", 15, TEXTO))
	_curva_yd = Curvas.new()
	_curva_yd.custom_minimum_size = Vector2(580, 340)
	_curva_yd.rotulo_x = "estresse"
	_curva_yd.rotulo_y = "rendimento"
	_curva_yd.max_x = 100.0
	c2.add_child(_curva_yd)
	var controles: HBoxContainer = HBoxContainer.new()
	controles.add_theme_constant_override("separation", 20)
	c2.add_child(controles)
	_estresse_e = _slider(controles, "Estresse", 78.0, _atualizar_estudo)
	_dominio_e = _slider(controles, "Domínio", 70.0, _atualizar_estudo)
	_resultado_estudo = _label("", 15, TEXTO)
	c2.add_child(_resultado_estudo)

	# curvas do esquecimento (fixas)
	var sem: PackedVector2Array = PackedVector2Array()
	var bom: PackedVector2Array = PackedVector2Array()
	var ruim: PackedVector2Array = PackedVector2Array()
	for k: int in range(141):
		var d: float = k / 10.0
		sem.append(Vector2(d, Aprendizado.lembranca(d, 2.0)))
		bom.append(Vector2(d, _com_revisoes(d, 8)))
		ruim.append(Vector2(d, _com_revisoes(d, 0)))
	_curva_esq.series = [[LARANJA, sem], [Color("#7fd6a4"), bom], [Color("#b8a1ff"), ruim]]
	return _aba("Estudo", v)


## Lembrança com revisões nos dias 2 e 6 (cada revisão volta para 100% e aumenta a estabilidade).
func _com_revisoes(dia: float, sono: int) -> float:
	var estab: float = 2.0
	var ultima: float = 0.0
	for r: float in [2.0, 6.0]:
		if dia >= r:
			estab = Aprendizado.revisar(estab, sono)
			ultima = r
	return Aprendizado.lembranca(dia - ultima, estab)


func _atualizar_estudo() -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for e: int in range(101):
		pts.append(Vector2(e, Aprendizado.rendimento(e)))
	_curva_yd.series = [[TEAL, pts]]
	var est: float = _estresse_e.value
	_curva_yd.marcador = Vector2(est, Aprendizado.rendimento(est))
	_curva_yd.queue_redraw()
	var chance: float = Aprendizado.chance_acerto(_dominio_e.value / 100.0, est)
	_resultado_estudo.text = "Rendimento agora: %d%%   ·   chance de acertar uma questão: %d%%" % [
		int(round(Aprendizado.rendimento(est) * 100)), int(round(chance * 100))]


# ================================================================ ajudantes

func _aba(nome: String, conteudo: Control) -> Control:
	var m: MarginContainer = MarginContainer.new()
	m.name = nome
	for lado: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, 12)
	m.add_child(conteudo)
	return m


func _slider(pai: Control, nome: String, inicial: float, ao_mudar: Callable) -> HSlider:
	var v: VBoxContainer = VBoxContainer.new()
	pai.add_child(v)
	var l: Label = _label("%s: %d" % [nome, int(inicial)], 14, SUAVE)
	v.add_child(l)
	var s: HSlider = HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.value = inicial
	s.custom_minimum_size = Vector2(200, 20)
	s.value_changed.connect(func(x: float) -> void:
		l.text = "%s: %d" % [nome, int(x)]
		ao_mudar.call())
	v.add_child(s)
	return s


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


# ================================================================ desenhos

## Mapa do campus: caminhos cobertos em azul, caminhos no sol em laranja,
## rota escolhida em branco com uma bolinha andando por ela.
class MapaCampus extends Control:
	var rotas: Rotas
	var caminho: Array = []
	var chovendo: bool = false
	var _t: float = 0.0

	func mostrar(c: Array, chuva: bool) -> void:
		caminho = c
		chovendo = chuva
		_t = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _p(id: String) -> Vector2:
		return rotas.locais[id]["pos"] + Vector2(0, 30)

	func _draw() -> void:
		var f: Font = ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color("#24453a") if not chovendo else Color("#203540"))
		for a: Dictionary in rotas.arestas:
			var cor: Color = Color("#7fb3d5") if a["coberto"] else Color("#f0a15c")
			draw_line(_p(a["de"]), _p(a["para"]), cor.darkened(0.25), 8.0 if a["coberto"] else 4.0, true)
			var meio: Vector2 = (_p(a["de"]) + _p(a["para"])) / 2.0
			draw_string(f, meio + Vector2(-8, -6), "%d" % a["minutos"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.55))
		for i: int in range(caminho.size() - 1):
			draw_line(_p(caminho[i]), _p(caminho[i + 1]), Color.WHITE, 6.0, true)
		for id: String in rotas.locais:
			var l: Dictionary = rotas.locais[id]
			var p: Vector2 = _p(id)
			if id.begins_with("passarela"):
				draw_circle(p, 5, Color("#7fb3d5"))
				continue
			var cor: Color = Color("#4fc3f7") if l["bebedouro"] else Color("#e8ecff")
			draw_circle(p, 11 if not l["bebedouro"] else 8, Color("#141a33"))
			draw_circle(p, 8 if not l["bebedouro"] else 6, cor)
			if not l["bebedouro"]:
				draw_string(f, p + Vector2(-60, -16), l["nome"], HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color.WHITE)
		# bolinha percorrendo a rota
		if caminho.size() >= 2:
			var trechos: int = caminho.size() - 1
			var u: float = fmod(_t * 0.6, float(trechos) + 1.0)
			if u < trechos:
				var k: int = int(u)
				var pos: Vector2 = _p(caminho[k]).lerp(_p(caminho[k + 1]), u - k)
				draw_circle(pos, 10, Color("#2a9d8f"))
				draw_circle(pos, 5, Color.WHITE)
		# legenda
		draw_string(f, Vector2(14, size.y - 34), "— passarela coberta (sombra)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#7fb3d5"))
		draw_string(f, Vector2(14, size.y - 14), "— caminho no sol   ·   números = minutos   ·   azul claro = bebedouro", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f0a15c"))


## Tabela dp[i][c] da mochila. As células da reconstrução ficam destacadas.
class TabelaPD extends Control:
	var atividades: Array = []
	var res: Dictionary = {}
	var cap: int = 0

	func mostrar(a: Array, r: Dictionary, c: int) -> void:
		atividades = a
		res = r
		cap = c
		queue_redraw()

	func _draw() -> void:
		if res.is_empty():
			return
		var f: Font = ThemeDB.fallback_font
		var dp: Array = res["tabela"]
		var n: int = atividades.size()
		var col0: float = 150.0
		var cw: float = minf(34.0, (size.x - col0) / (cap + 1))
		var ch: float = minf(28.0, size.y / (n + 2))
		# caminho da reconstrução
		var marcadas: Dictionary = {}
		var c: int = cap
		for i: int in range(n, 0, -1):
			marcadas[Vector2i(i, c)] = true
			if dp[i][c] != dp[i - 1][c]:
				c -= int(atividades[i - 1]["blocos"])
		marcadas[Vector2i(0, c)] = true
		var maximo: float = maxf(res["valor"], 1.0)
		for col: int in range(cap + 1):
			draw_string(f, Vector2(col0 + col * cw, ch * 0.7), str(col), HORIZONTAL_ALIGNMENT_CENTER, cw, 11, Color("#aab3e0"))
		for i: int in range(n + 1):
			var y: float = ch * (i + 1)
			var nome: String = "(nenhuma)" if i == 0 else str(atividades[i - 1]["nome"])
			draw_string(f, Vector2(0, y + ch * 0.7), nome, HORIZONTAL_ALIGNMENT_LEFT, col0 - 6, 12, Color("#e8ecff"))
			for col: int in range(cap + 1):
				var v: float = dp[i][col]
				var r: Rect2 = Rect2(col0 + col * cw, y, cw - 2, ch - 2)
				var base: Color = Color("#2a9d8f").darkened(0.85 - 0.55 * v / maximo)
				if marcadas.has(Vector2i(i, col)):
					base = Color("#f0a15c")
				draw_rect(r, base)
				draw_string(f, r.position + Vector2(0, ch * 0.68), str(int(v)), HORIZONTAL_ALIGNMENT_CENTER, cw - 2, 11,
					Color("#141a33") if marcadas.has(Vector2i(i, col)) else Color("#e8ecff"))


## Gráfico de linhas simples (eixo y de 0 a 1).
class Curvas extends Control:
	var series: Array = []          # [[cor, PackedVector2Array], ...]
	var max_x: float = 1.0
	var rotulo_x: String = ""
	var rotulo_y: String = ""
	var marcador: Variant = null    # Vector2 ou null

	func _xy(p: Vector2) -> Vector2:
		var area: Rect2 = Rect2(50, 10, size.x - 60, size.y - 50)
		return Vector2(area.position.x + p.x / max_x * area.size.x, area.position.y + (1.0 - p.y) * area.size.y)

	func _draw() -> void:
		var f: Font = ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color("#182040"))
		for k: int in range(5):
			var y: float = k / 4.0
			draw_line(_xy(Vector2(0, y)), _xy(Vector2(max_x, y)), Color(1, 1, 1, 0.08), 1.0)
			draw_string(f, _xy(Vector2(0, y)) + Vector2(-44, 4), "%d%%" % int(y * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#aab3e0"))
		draw_string(f, Vector2(size.x / 2 - 30, size.y - 10), rotulo_x, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#aab3e0"))
		for k: int in range(0, 5):
			var x: float = max_x * k / 4.0
			draw_string(f, _xy(Vector2(x, 0)) + Vector2(-10, 18), "%.0f" % x, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#aab3e0"))
		for s: Array in series:
			var pts: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in s[1]:
				pts.append(_xy(p))
			draw_polyline(pts, s[0], 3.0, true)
		if marcador != null:
			var m: Vector2 = _xy(marcador)
			draw_line(Vector2(m.x, _xy(Vector2(0, 0)).y), m, Color(1, 1, 1, 0.3), 1.0)
			draw_circle(m, 9, Color("#f0a15c"))
			draw_string(f, m + Vector2(12, -8), "você", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
