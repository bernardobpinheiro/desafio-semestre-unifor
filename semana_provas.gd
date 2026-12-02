extends Control
## Dia de prova na Semana de Provas (capítulo 4):
##   #53  Planejar o dia de prova: mochila multidimensional (tempo, energia e dinheiro)
##   #55  Prova: 8 questões, barra de foco e relógio. O personagem responde sozinho:
##        a chance de acerto vem do domínio efetivo do tópico × rendimento × foco.
##   #57  Resultado: nota, domínio efetivo médio, rendimento no dia, bônus do grupo e questões certas
## Depois: noite no quarto (#21 / #56) e o dia seguinte. Depois da última prova, o boletim (#58).

const FUNDO: Color = Color("#1b2236")
const PAINEL: Color = Color("#252e48")
const TEXTO: Color = Color("#e8ecff")
const SUAVE: Color = Color("#aab3e0")
const TEAL: Color = Color("#2a9d8f")
const VERDE: Color = Color("#7fd6a4")
const LARANJA: Color = Color("#f0a15c")
const VERMELHO: Color = Color("#ff6b6b")
const PAPEL: Color = Color("#fbf8f1")
const TINTA: Color = Color("#1c2340")

var disciplina: String = ""
var _tela: Control
var _itens: Array = []
var _marcados: Array[bool] = []
var _limites: Array = []
var _otimo: Dictionary = {}
var _barras: Array = []
var _resumo: Label
var _checks: Array[CheckBox] = []
# prova
var _questoes: Array = []
var _atual: int = 0
var _certas: int = 0
var _foco: float = 100.0
var _soma_foco: float = 0.0
var _segundos: float = 20.0 * 60.0
var _barra_foco: ProgressBar
var _relogio: Label
var _folha: PanelContainer
var _em_prova: bool = false
var _alternativas: Array[PanelContainer] = []
var _chance_txt: Label
var _espera: float = 0.0
var _alex: Personagem
var _pensa: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	disciplina = Jogo.prova_de_hoje()
	if disciplina == "":
		disciplina = "calculo"      # aberto pelo "Testar telas"
	var bg: ColorRect = ColorRect.new()
	bg.color = FUNDO
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	Som.musica("semana_de_provas")
	_planejar()


func _trocar_tela() -> Control:
	if _tela != null:
		_tela.queue_free()
	_tela = Control.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela)
	return _tela


# ================================================================ #53 planejar o dia de prova

func _proxima_disciplina() -> String:
	for d: int in Jogo.DIAS_DE_PROVA:
		if d > Jogo.dia:
			return str(Jogo.DIAS_DE_PROVA[d])
	return ""


func _mais_fraco(d: String) -> String:
	var melhor: String = ""
	var m: float = 2.0
	for t: String in Jogo.ordem_topicos.get(d, []):
		if Jogo.memoria(t) < m:
			m = Jogo.memoria(t)
			melhor = t
	return melhor


func _montar_itens() -> void:
	var nome_d: String = Jogo.NOMES_CURTOS[disciplina]
	var fraco: String = _mais_fraco(disciplina)
	var prox: String = _proxima_disciplina()
	var s: Dictionary = Jogo.status
	var falta_comer: float = 1.0 - float(s["nutricao"]) / 100.0
	# custos = [tempo em blocos de 30 min, energia, dinheiro]; energia negativa = recupera
	_itens = [
		{"nome": "Revisar %s (2 h)" % Jogo.topicos[fraco]["nome"], "custos": [4, 20, 0], "valor": snappedf(30.0 + 40.0 * (1.0 - Jogo.memoria(fraco)), 1.0), "efeito": "revisar", "d": disciplina},
		{"nome": "Monitoria de %s (1 h)" % nome_d, "custos": [2, 10, 0], "valor": 24.0, "efeito": "monitoria", "d": disciplina},
		{"nome": "Almoço completo (R$ 15)", "custos": [2, -8, 15], "valor": snappedf(12.0 + 40.0 * falta_comer, 1.0), "efeito": "almoco"},
		{"nome": "Cochilo de 20 min", "custos": [1, -12, 0], "valor": snappedf(8.0 + 20.0 * (1.0 - float(s["sono"]) / 100.0), 1.0), "efeito": "cochilo"},
	]
	if prox != "":
		_itens.append({"nome": "Revisar %s (2 h)" % Jogo.NOMES_CURTOS[prox], "custos": [4, 20, 0], "valor": 26.0, "efeito": "revisar", "d": prox})
	_itens.append({"nome": "Lanche extra (R$ 7)", "custos": [1, -3, 7], "valor": snappedf(5.0 + 15.0 * falta_comer, 1.0), "efeito": "lanche"})
	var outra: String = "discreta" if disciplina != "discreta" else "logica"
	_itens.append({"nome": "Estudar %s (3 h)" % Jogo.NOMES_CURTOS[outra], "custos": [6, 30, 0], "valor": 20.0, "efeito": "estudar", "d": outra})
	_itens.append({"nome": "Pausa na convivência", "custos": [1, -5, 0], "valor": snappedf(6.0 + 20.0 * float(s["estresse"]) / 100.0, 1.0), "efeito": "pausa"})
	_limites = [24, int(float(s["energia"])), mini(25, int(Jogo.dinheiro))]
	_otimo = Mochila.melhor_multidimensional(_itens, _limites)
	_marcados = []
	for i: int in range(_itens.size()):
		_marcados.append(false)


func _planejar() -> void:
	_montar_itens()
	var t: Control = _trocar_tela()
	var titulo: Label = _label("Planejar o dia de prova", 26, TEXTO)
	titulo.position = Vector2(50, 36)
	t.add_child(titulo)
	var sub: Label = _label("Dia %d · Prova de %s às 10:00" % [Jogo.dia, Jogo.NOMES_DISCIPLINAS[disciplina]], 13, SUAVE)
	sub.position = Vector2(50, 74)
	t.add_child(sub)

	var esq: PanelContainer = _painel(Vector2(50, 110), Vector2(560, 500))
	t.add_child(esq)
	var v: VBoxContainer = esq.get_child(0)
	v.add_child(_label("Atividades possíveis", 16, TEXTO))
	_checks.clear()
	for i: int in range(_itens.size()):
		var c: CheckBox = CheckBox.new()
		c.text = _itens[i]["nome"]
		c.add_theme_font_size_override("font_size", 14)
		c.add_theme_color_override("font_color", TEXTO)
		c.toggled.connect(_marcar.bind(i))
		v.add_child(c)
		_checks.append(c)

	var dir: PanelContainer = _painel(Vector2(640, 110), Vector2(590, 300))
	t.add_child(dir)
	var v2: VBoxContainer = dir.get_child(0)
	v2.add_child(_label("Recursos usados", 16, TEXTO))
	_barras.clear()
	var nomes: Array[String] = ["Tempo", "Energia", "Dinheiro"]
	var cores: Array[Color] = [TEAL, Color("#f6c445"), Color("#8bc46a")]
	for r: int in range(3):
		var h: HBoxContainer = HBoxContainer.new()
		v2.add_child(h)
		var n: Label = _label(nomes[r], 14, TEXTO)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		var num: Label = _label("", 14, cores[r])
		h.add_child(num)
		var b: ProgressBar = ProgressBar.new()
		b.show_percentage = false
		b.custom_minimum_size = Vector2(0, 14)
		b.add_theme_stylebox_override("fill", UIStyle.box(cores[r], 6, 0))
		b.add_theme_stylebox_override("background", UIStyle.box(Color("#1b2236"), 6, 0))
		v2.add_child(b)
		_barras.append([b, num])

	var baixo: PanelContainer = _painel(Vector2(640, 430), Vector2(590, 180))
	t.add_child(baixo)
	var v3: VBoxContainer = baixo.get_child(0)
	v3.add_child(_label("Mochila multidimensional", 16, TEXTO))
	v3.add_child(_label("Ótimo encontrado: %d pontos  (testa as %d combinações)" % [int(_otimo["valor"]), 1 << _itens.size()], 13, SUAVE))
	_resumo = _label("", 14, VERDE)
	v3.add_child(_resumo)
	var ir: Button = _botao("Fazer a prova  ▶", TEAL)
	ir.custom_minimum_size = Vector2(0, 44)
	ir.pressed.connect(_aplicar_e_comecar)
	v3.add_child(ir)
	_atualizar_planejamento()


func _gasto() -> Array:
	var g: Array = [0, 0, 0]
	for i: int in range(_itens.size()):
		if _marcados[i]:
			for r: int in range(3):
				g[r] += int(_itens[i]["custos"][r])
	return g


func _marcar(ligado: bool, i: int) -> void:
	_marcados[i] = ligado
	var g: Array = _gasto()
	if ligado and (g[0] > _limites[0] or g[1] > _limites[1] or g[2] > _limites[2]):
		_marcados[i] = false
		_checks[i].set_pressed_no_signal(false)
		Som.efeito("prova_erro", -6.0)
	_atualizar_planejamento()


func _atualizar_planejamento() -> void:
	var g: Array = _gasto()
	for r: int in range(3):
		var b: ProgressBar = _barras[r][0]
		b.max_value = maxf(float(_limites[r]), 1.0)
		b.value = maxf(float(g[r]), 0.0)
		(_barras[r][1] as Label).text = ("R$ %d / %d" if r == 2 else "%d / %d") % [g[r], _limites[r]]
	var valor: float = 0.0
	for i: int in range(_itens.size()):
		if _marcados[i]:
			valor += float(_itens[i]["valor"])
	var ef: float = valor / maxf(float(_otimo["valor"]), 1.0)
	_resumo.text = "Sua escolha: %d pontos · eficiência %d%%" % [int(valor), int(round(ef * 100.0))]
	_resumo.add_theme_color_override("font_color", VERDE if ef >= 0.8 else (LARANJA if ef >= 0.5 else VERMELHO))


func _aplicar_e_comecar() -> void:
	var s: Dictionary = Jogo.status
	for i: int in range(_itens.size()):
		if not _marcados[i]:
			continue
		var it: Dictionary = _itens[i]
		s["energia"] = clampf(float(s["energia"]) - float(it["custos"][1]), 0.0, 100.0)
		Jogo.dinheiro -= float(it["custos"][2])
		match str(it["efeito"]):
			"revisar":
				for t: String in Jogo.ordem_topicos.get(it["d"], []):
					Jogo.revisar_topico(t, 0.8)
				s["estresse"] = float(s["estresse"]) + 3.0
			"monitoria":
				Jogo.estudar_topico(_mais_fraco(it["d"]), 0.12)
			"estudar":
				for k: int in range(2):
					Jogo.estudar_topico(_mais_fraco(it["d"]), 0.1)
				s["estresse"] = float(s["estresse"]) + 4.0
			"almoco":
				s["nutricao"] = minf(float(s["nutricao"]) + 45.0, 100.0)
			"lanche":
				s["nutricao"] = minf(float(s["nutricao"]) + 18.0, 100.0)
			"cochilo":
				s["sono"] = minf(float(s["sono"]) + 12.0, 100.0)
			"pausa":
				s["estresse"] = float(s["estresse"]) - 10.0
	s["estresse"] = clampf(float(s["estresse"]) + 6.0, 0.0, 100.0)   # dia de prova
	Som.efeito("pagina_virando")
	_prova()


# ================================================================ #55 prova

func _prova() -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/provas.json"))
	for d: Dictionary in dados["disciplinas"]:
		if d["id"] == disciplina:
			_questoes = d["questoes"].slice(0, 8)
	_atual = 0
	_certas = 0
	_soma_foco = 0.0
	var e: float = float(Jogo.status["estresse"])
	_foco = clampf(100.0 - maxf(e - 45.0, 0.0) * 1.2, 30.0, 100.0)
	_segundos = 20.0 * 60.0
	var t: Control = _trocar_tela()
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#ebe5d6")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.add_child(bg)
	_folha = PanelContainer.new()
	_folha.add_theme_stylebox_override("panel", UIStyle.box(PAPEL, 6, 28))
	_folha.position = Vector2(330, 20)
	_folha.size = Vector2(620, 680)
	t.add_child(_folha)
	# Alex fazendo a prova, com o que está pensando
	_alex = Personagem.create("alex")
	_alex.position = Vector2(170, 700)
	_alex.scale = Vector2(1.25, 1.25)
	_alex.set_expression("neutral")
	t.add_child(_alex)
	var bal: PanelContainer = PanelContainer.new()
	bal.add_theme_stylebox_override("panel", UIStyle.box(Color.WHITE, 14, 12))
	bal.position = Vector2(40, 200)
	bal.custom_minimum_size = Vector2(250, 0)
	t.add_child(bal)
	_pensa = _label("Respira. Uma de cada vez.", 15, TINTA)
	_pensa.autowrap_mode = TextServer.AUTOWRAP_WORD
	_pensa.custom_minimum_size = Vector2(226, 0)
	bal.add_child(_pensa)
	_em_prova = true
	Som.ambiente("quarto_noite_relogio")
	_mostrar_questao()
	_espera = 1.6


func _mostrar_questao() -> void:
	for c: Node in _folha.get_children():
		c.queue_free()
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_folha.add_child(v)
	var topo: HBoxContainer = HBoxContainer.new()
	v.add_child(topo)
	var t: Label = _label("Prova · %s" % Jogo.NOMES_DISCIPLINAS[disciplina], 20, TINTA)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	topo.add_child(_label("Questão %d/8" % (_atual + 1), 13, Color("#4a5276")))
	v.add_child(HSeparator.new())
	var q: Dictionary = _questoes[_atual]
	var p: Label = _label(q["pergunta"], 17, TINTA)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD
	p.custom_minimum_size = Vector2(560, 0)
	v.add_child(p)
	var letras: Array[String] = ["A", "B", "C", "D"]
	_alternativas.clear()
	for i: int in range((q["alternativas"] as Array).size()):
		var p2: PanelContainer = PanelContainer.new()
		p2.add_theme_stylebox_override("panel", UIStyle.box(Color("#eef0f3"), 6, 12))
		p2.custom_minimum_size = Vector2(0, 44)
		p2.add_child(_label("%s) %s" % [letras[i], q["alternativas"][i]], 15, TINTA))
		v.add_child(p2)
		_alternativas.append(p2)
	_chance_txt = _label("", 12, Color("#4a5276"))
	v.add_child(_chance_txt)
	var esp: Control = Control.new()
	esp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(esp)
	var linha: HBoxContainer = HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	v.add_child(linha)
	linha.add_child(_label("Foco", 13, TINTA))
	_barra_foco = ProgressBar.new()
	_barra_foco.show_percentage = false
	_barra_foco.custom_minimum_size = Vector2(240, 12)
	_barra_foco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_barra_foco.add_theme_stylebox_override("fill", UIStyle.box(LARANJA, 6, 0))
	_barra_foco.add_theme_stylebox_override("background", UIStyle.box(Color("#e2e4ea"), 6, 0))
	_barra_foco.value = _foco
	linha.add_child(_barra_foco)
	var esp2: Control = Control.new()
	esp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(esp2)
	_relogio = _label("", 18, Color("#e76f51"))
	linha.add_child(_relogio)
	var nota: Label = _label("Chance de acerto = domínio efetivo (com esquecimento) × rendimento (Yerkes-Dodson). O foco cai se o estresse sobe.", 11, Color("#6b7396"))
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD
	nota.custom_minimum_size = Vector2(560, 0)
	v.add_child(nota)


func _process(delta: float) -> void:
	if not _em_prova:
		return
	_segundos -= delta * 40.0            # cada questão leva uns 2 min de prova
	# o personagem pensa um pouco e responde sozinho
	_espera -= delta
	if _espera <= 0.0 and _atual < _questoes.size():
		_responder_sozinho()
	var e: float = float(Jogo.status["estresse"])
	_foco = clampf(_foco - delta * (0.6 + maxf(e - 50.0, 0.0) * 0.05), 0.0, 100.0)
	if _barra_foco != null and is_instance_valid(_barra_foco):
		_barra_foco.value = _foco
	if _relogio != null and is_instance_valid(_relogio):
		_relogio.text = "%02d:%02d" % [int(_segundos) / 60, int(_segundos) % 60]
	# a borda da folha treme quando o foco está baixo
	if _folha != null:
		_folha.position = Vector2(330, 20) + (Vector2(randf_range(-2, 2), randf_range(-2, 2)) if _foco < 35.0 else Vector2.ZERO)
	if _segundos <= 0.0:
		_em_prova = false
		_resultado()


func _responder_sozinho() -> void:
	var q: Dictionary = _questoes[_atual]
	var chance: float = Jogo.chance_de_acerto(disciplina, str(q.get("topico", "")), _foco / 100.0)
	var certo: bool = randf() < chance
	var certa: int = int(q["correta"])
	var marcada: int = certa
	if not certo:
		var erradas: Array = range((q["alternativas"] as Array).size()).filter(func(k: int) -> bool: return k != certa)
		marcada = erradas[randi() % erradas.size()]
	_alternativas[marcada].add_theme_stylebox_override("panel", UIStyle.box(Color("#d6ece8") if certo else Color("#f6d5d0"), 6, 12, TEAL if certo else Color("#e76f51"), 2))
	if not certo:
		_alternativas[certa].add_theme_stylebox_override("panel", UIStyle.box(Color("#eef0f3"), 6, 12, TEAL, 2))
	_chance_txt.text = "Chance de acerto nesta questão: %d%%  ·  %s" % [int(round(chance * 100.0)), "acertou" if certo else "errou"]
	if certo:
		_certas += 1
		_alex.set_expression("happy")
		_pensa.text = ["Essa eu sei!", "Revisei isso ontem!", "Isso! Lembrei.", "Tranquilo."][randi() % 4]
	else:
		_foco = maxf(_foco - 6.0, 0.0)
		_alex.set_expression("worried")
		_pensa.text = ["Deu branco...", "Eu estudei isso... acho.", "Hm, não tenho certeza.", "Calma, próxima."][randi() % 4]
		if chance < 0.4:
			_pensa.text += " (domínio baixo: %d%%)" % int(round(chance * 100.0))
	Som.efeito("prova_acerto" if certo else "prova_erro", -4.0)
	_soma_foco += _foco
	_atual += 1
	_espera = 99.0
	await get_tree().create_timer(1.2).timeout
	if _atual >= _questoes.size():
		_em_prova = false
		_resultado()
	else:
		_mostrar_questao()
		_espera = 1.6


# ================================================================ #57 resultado

func _resultado() -> void:
	var foco_medio: float = _soma_foco / maxf(float(_atual), 1.0) / 100.0
	var r: Dictionary = Jogo.calcular_nota_prova(disciplina, _certas, foco_medio)
	var t: Control = _trocar_tela()
	Som.efeito("resultado_nota")
	var titulo: Label = _label("Resultado · %s" % Jogo.NOMES_DISCIPLINAS[disciplina], 22, TEXTO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(0, 50)
	titulo.size = Vector2(1280, 30)
	t.add_child(titulo)
	var anel: AnelNota = AnelNota.new()
	anel.nota = float(r["nota"])
	anel.position = Vector2(540, 100)
	anel.size = Vector2(200, 200)
	t.add_child(anel)
	var v: VBoxContainer = VBoxContainer.new()
	v.position = Vector2(440, 340)
	v.size = Vector2(400, 200)
	v.add_theme_constant_override("separation", 6)
	t.add_child(v)
	var sono: String = {8: "dormiu 8 h", 6: "dormiu 6 h", 0: "virou a noite"}.get(int(r["horas_sono"]), "")
	var linhas: Array = [
		["Domínio efetivo médio", "%d%%" % int(round(float(r["dominio"]) * 100.0))],
		["Rendimento no dia (%s)" % sono, "×%s" % ("%.2f" % float(r["rendimento"])).replace(".", ",")],
		["Bônus do grupo de estudo", "+%s" % ("%.1f" % float(r["bonus"])).replace(".", ",")],
		["Questões certas", "%d de 8" % int(r["certas"])],
	]
	for l: Array in linhas:
		var p: PanelContainer = PanelContainer.new()
		p.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 4, 8))
		v.add_child(p)
		var h: HBoxContainer = HBoxContainer.new()
		p.add_child(h)
		var a: Label = _label(l[0], 13, TEXTO)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(_label(l[1], 13, VERDE))
	var ok: Button = _botao("Continuar", TEAL)
	ok.position = Vector2(540, 560)
	ok.size = Vector2(200, 44)
	ok.pressed.connect(_noite)
	t.add_child(ok)


## Depois da prova: a noite no quarto (#21), ou a véspera da última prova (#56).
## Depois da última prova, o boletim (#58).
func _noite() -> void:
	Som.parar_ambiente()
	if Jogo.semestre_acabou():
		Jogo.dormir(8)
		get_tree().change_scene_to_file("res://boletim.tscn")
		return
	var fila: Array = Jogo.cenas_da_noite()
	if not fila.has("ultima_noite"):
		fila.append("noite_de_prova")
	Jogo.fila_cenas = fila
	Jogo.legenda_cenas = ""
	Jogo.depois_das_cenas = "res://dormir.tscn"
	get_tree().change_scene_to_file("res://historia.tscn")


# ================================================================ ajudantes

func _painel(pos: Vector2, tam: Vector2) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 8, 16))
	p.position = pos
	p.size = tam
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	return p


func _botao(t: String, cor: Color) -> Button:
	var b: Button = Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", 16)
	UIStyle.style_button(b, cor, cor.lightened(0.15))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


class AnelNota extends Control:
	var nota: float = 0.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t = minf(_t + delta * 0.8, 1.0)
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var r: float = minf(size.x, size.y) / 2.0 - 10.0
		draw_arc(c, r, 0, TAU, 64, Color("#2b3450"), 14.0, true)
		var cor: Color = Color("#8bc46a") if nota >= 7.0 else (Color("#f0a15c") if nota >= 5.0 else Color("#ff6b6b"))
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * nota / 10.0 * _t, 64, cor, 14.0, true)
		var f: Font = ThemeDB.fallback_font
		draw_string(f, Vector2(0, c.y + 20), ("%.1f" % (nota * _t)).replace(".", ","), HORIZONTAL_ALIGNMENT_CENTER, size.x, 56, Color.WHITE)
