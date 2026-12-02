class_name Seletor
extends Minijogo
## Lista que abre ao soltar "Estudar um tópico", "Monitoria" ou "Fazer uma tarefa" na agenda.
## tipo = "topico": tópicos das disciplinas liberadas, na ordem topológica, com domínio,
##        memória e aviso de pré-requisito fraco; botão para o minijogo Mapa Mental (+15%).
## tipo = "tarefa": tarefas abertas na ordem do heap.
## Devolve {"topico": id} / {"tarefa": id}, ou {} se cancelar.

var tipo: String = "topico"
var titulo: String = "Estudar um tópico"
var _lista: VBoxContainer
var _disc: String = ""
var _abas: HBoxContainer


func montar() -> void:
	_lista = celular(titulo, 460)
	if tipo == "tarefa":
		_tarefas()
		return
	_abas = HBoxContainer.new()
	_abas.add_theme_constant_override("separation", 4)
	_lista.add_child(_abas)
	_disc = Jogo.disciplinas_liberadas()[0]
	_topicos()


func _tarefas() -> void:
	var abertas: Array = Jogo.tarefas_abertas()
	if abertas.is_empty():
		_lista.add_child(label("Nenhuma tarefa aberta agora.", 15, SUAVE))
	for t: Dictionary in abertas:
		var e: Dictionary = Jogo.tarefas[t["id"]]
		var b: Button = _linha("%s\nprazo: dia %d · %d%% feita · %s" % [t["nome"], t["prazo"], int(float(e["progresso"]) * 100),
			"%d%% da nota" % int(round(float(t["peso"]) * 100)) if float(t["peso"]) > 0 else "sem nota"], AppTarefas.CORES_DISC.get(t["disciplina"], TEAL))
		b.pressed.connect(func() -> void: fechar({"tarefa": t["id"]}))


func _topicos() -> void:
	for c: Node in _lista.get_children():
		if c != _abas:
			c.queue_free()
	for c: Node in _abas.get_children():
		c.queue_free()
	for d: String in Jogo.disciplinas_liberadas():
		var a: Button = Button.new()
		a.text = Jogo.NOMES_CURTOS[d]
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.add_theme_font_size_override("font_size", 13)
		UIStyle.style_button(a, TEAL if d == _disc else Color("#2b3358"), Color("#34b8a8") if d == _disc else Color("#3d4a82"))
		a.alignment = HORIZONTAL_ALIGNMENT_CENTER
		a.pressed.connect(func() -> void:
			_disc = d
			_topicos())
		_abas.add_child(a)
	var mapa: Button = botao("Mapa mental de %s (+15%%)" % Jogo.NOMES_CURTOS[_disc], Color("#3d4a82"), 420, 34)
	if int(Jogo.bonus_mapa.get(_disc, -1)) == Jogo.dia:
		mapa.text = "Mapa mental feito hoje: +15% ✓"
		mapa.disabled = true
	mapa.pressed.connect(_mapa_mental)
	_lista.add_child(mapa)
	_lista.add_child(label("Ordem de estudo (ordenação topológica)", 12, SUAVE, false))
	var aula: String = Jogo.topico_da_aula(_disc)
	for t: String in Jogo.ordem_topicos[_disc]:
		var dom: float = float(Jogo.dominio_topico[t])
		var fator: float = Jogo.fator_prerequisito(t)
		var info: String = "domínio %d%%" % int(round(dom * 100))
		if float(Jogo.pico_topico[t]) > 0:
			info += " · memória %d%%" % int(round(Jogo.memoria(t) * 100))
		if t == aula:
			info += " · matéria da aula"
		if fator < 0.95:
			info += "\n⚠ pré-requisito fraco: rende %d%%" % int(round(fator * 100))
		var cor: Color = CORAL if fator < 0.95 else (VERDE if dom >= 0.7 else TEAL)
		var b: Button = _linha("%s\n%s" % [Jogo.topicos[t]["nome"], info], cor)
		b.pressed.connect(func() -> void: fechar({"topico": t}))


func _linha(texto: String, cor: Color) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(420, 0)
	b.add_theme_font_size_override("font_size", 13)
	var sb: StyleBoxFlat = UIStyle.box(Color("#1f2540"), 8, 10)
	sb.border_width_left = 4
	sb.border_color = cor
	var sh: StyleBoxFlat = sb.duplicate()
	sh.bg_color = Color("#2b3358")
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sh)
	b.add_theme_stylebox_override("pressed", sh)
	b.add_theme_stylebox_override("focus", sb)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	_lista.add_child(b)
	return b


func _mapa_mental() -> void:
	var m: MapaMental = MapaMental.new()
	m.disciplina = _disc
	add_child(m)
	await m.terminou
	_topicos()
