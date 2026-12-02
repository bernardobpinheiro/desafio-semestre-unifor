class_name MapaMental
extends Minijogo
## Minijogo Mapa Mental (cena 40): o jogador coloca os tópicos de uma disciplina na
## ordem de estudo, clicando neles. As setas são os pré-requisitos.
## A resposta é conferida como na ordenação topológica: cada tópico precisa vir
## depois de todos os seus pré-requisitos. Ordem válida = +15% de estudo hoje nessa disciplina.

var disciplina: String = "calculo"
var _ids: Array = []
var _pos: Dictionary = {}
var _ordem: Array = []
var _nos: Dictionary = {}
var _chips: HBoxContainer
var _msg: Label
var _setas: Setas
var _concluido: bool = false   # evita fechar duas vezes (clique duplo em Conferir/Fechar)


func montar() -> void:
	no_centro(label("Mapa Mental · %s" % Jogo.NOMES_DISCIPLINAS[disciplina], 26), 30, 900)
	no_centro(label("Clique nos tópicos na ordem em que precisam ser estudados. As setas mostram os pré-requisitos.", 15, SUAVE), 70, 1000)
	_ids = Jogo.ordem_topicos[disciplina].duplicate()
	_calcular_posicoes()
	_setas = Setas.new()
	_setas.dono = self
	add_child(_setas)
	var embaralhados: Array = _ids.duplicate()
	for id: String in embaralhados:
		var b: Button = Button.new()
		b.text = Jogo.topicos[id]["nome"]
		b.custom_minimum_size = Vector2(150, 40)
		b.size = Vector2(150, 40)
		b.position = _pos[id] - Vector2(75, 20)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_clicar.bind(id))
		add_child(b)
		_nos[id] = b
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 6)
	_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	no_centro(_chips, 520, 1200)
	_msg = label("", 17, SUAVE)
	no_centro(_msg, 575, 1000)
	var botoes: HBoxContainer = HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 12)
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	no_centro(botoes, 620, 700)
	var desfazer: Button = botao("Desfazer", Color("#2b3358"), 140)
	desfazer.pressed.connect(_desfazer)
	botoes.add_child(desfazer)
	var conferir: Button = botao("Conferir", TEAL, 160)
	conferir.pressed.connect(_conferir)
	botoes.add_child(conferir)
	var sair: Button = botao("Fechar", Color("#2b3358"), 140)
	sair.pressed.connect(func() -> void:
		if not _concluido:
			_concluido = true
			fechar({"valido": false}))
	botoes.add_child(sair)
	_atualizar()


## Posições: cada tópico numa coluna pelo "nível" (o maior caminho de pré-requisitos até ele).
func _calcular_posicoes() -> void:
	var nivel: Dictionary = {}
	for id: String in _ids:   # já está em ordem topológica: os pré-requisitos vêm antes
		var n: int = 0
		for r: String in Jogo.topicos[id]["requer"]:
			n = maxi(n, int(nivel[r]) + 1)
		nivel[id] = n
	var colunas: Dictionary = {}
	for id: String in _ids:
		if not colunas.has(nivel[id]):
			colunas[nivel[id]] = []
		colunas[nivel[id]].append(id)
	var total: int = colunas.size()
	for n: int in colunas:
		var lista: Array = colunas[n]
		for k: int in range(lista.size()):
			var x: float = 140.0 + n * (1000.0 / maxf(total - 1, 1))
			var y: float = 300.0 + (k - (lista.size() - 1) / 2.0) * 95.0
			_pos[lista[k]] = Vector2(x, y)


func _clicar(id: String) -> void:
	if _concluido or _ordem.has(id):
		return
	_ordem.append(id)
	Som.efeito("ui_clique")
	_atualizar()


func _desfazer() -> void:
	if not _ordem.is_empty():
		_ordem.pop_back()
	_atualizar()


func _atualizar() -> void:
	for c: Node in _chips.get_children():
		c.queue_free()
	for i: int in range(_ordem.size()):
		var chip: PanelContainer = PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UIStyle.box(Color("#2b3358"), 6, 6, Color("#4a5690"), 1))
		chip.add_child(label("%d. %s" % [i + 1, Jogo.topicos[_ordem[i]]["nome"]], 12, TEXTO))
		_chips.add_child(chip)
	for id: String in _nos:
		var feito: bool = _ordem.has(id)
		UIStyle.style_button(_nos[id], TEAL if feito else Color("#4a5690"), (TEAL if feito else Color("#4a5690")).lightened(0.15))
		_nos[id].alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.text = "%d de %d tópicos" % [_ordem.size(), _ids.size()]
	_msg.add_theme_color_override("font_color", SUAVE)
	_setas.queue_redraw()


## Confere a ordem: todo pré-requisito precisa aparecer antes.
func _conferir() -> void:
	if _concluido:
		return
	if _ordem.size() < _ids.size():
		_msg.text = "Coloque todos os tópicos antes de conferir."
		return
	for i: int in range(_ordem.size()):
		for r: String in Jogo.topicos[_ordem[i]]["requer"]:
			if _ordem.find(r) > i:
				_msg.text = "%s precisa vir antes de %s. Tente de novo!" % [Jogo.topicos[r]["nome"], Jogo.topicos[_ordem[i]]["nome"]]
				_msg.add_theme_color_override("font_color", CORAL)
				Som.efeito("prova_erro", -6.0)
				return
	_concluido = true
	Jogo.bonus_mapa[disciplina] = Jogo.dia
	Som.efeito("prova_acerto")
	_msg.text = "Ordem válida! Bônus de estudo +15%% hoje em %s" % Jogo.NOMES_DISCIPLINAS[disciplina]
	_msg.add_theme_color_override("font_color", VERDE)
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree():
		fechar({"valido": true})


class Setas extends Node2D:
	var dono: MapaMental

	func _draw() -> void:
		for id: String in dono._ids:
			for r: String in Jogo.topicos[id]["requer"]:
				var a: Vector2 = dono._pos[r] + Vector2(75, 0)
				var b: Vector2 = dono._pos[id] - Vector2(75, 0)
				var cor: Color = Color("#7f8ac0")
				draw_line(a, b, cor, 2.0, true)
				var d: Vector2 = (b - a).normalized()
				var n: Vector2 = Vector2(-d.y, d.x)
				draw_colored_polygon(PackedVector2Array([b, b - d * 12 + n * 6, b - d * 12 - n * 6]), cor)
