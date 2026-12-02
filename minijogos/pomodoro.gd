class_name Pomodoro
extends Minijogo
## Minijogo Pomodoro (cena 36): 25 minutos de foco (passam em ~18 s).
## Notificações pipocam pela tela (meme do Tiago, grupo da turma, rede social...).
## Clique no X para fechar antes que ela "abra sozinha": fechar = +foco, deixar abrir = −foco.
## De vez em quando sobe uma ideia (lâmpada): pegar a ideia dá +foco.
## No fim, o foco vira um multiplicador do estudo (de ×0,8 a ×1,3).

const DURACAO_REAL: float = 18.0          # segundos de verdade para 25 min de jogo
const VIDA_NOTIFICACAO: float = 2.6       # segundos até a notificação "abrir sozinha"
const DISTRACOES: Array = [
	["Tiago", "kkkkk olha esse meme"], ["Grupo da turma", "alguém tem o resumo de ontem??"],
	["Rede social", "Veja o que seus amigos postaram"], ["Bia", "tu viu o vídeo que eu mandei?"],
	["Mãe", "tá comendo direitinho?"], ["Jogo no celular", "Sua energia está cheia! Volte a jogar"],
	["Grupo da família", "Bom dia! (foto de flor)"], ["Loja", "Promoção relâmpago só hoje"],
]

var materia: String = "Estudar"
var titulo: String = "Pomodoro · 25 min de foco"
var instrucao: String = "Feche as distrações no X antes que elas abram sozinhas. Pegue as ideias!"
var _t: float = 0.0
var _foco: float = 70.0
var _anel: AnelTempo
var _tempo: Label
var _barra: ProgressBar
var _barra_txt: Label
var _avisos: Array = []          # [PanelContainer, idade]
var _proxima: float = 1.0
var _proxima_ideia: float = 4.0
var _ideias: Array = []          # [Button, velocidade]
var _acabou: bool = false
var _fechadas: int = 0
var _abertas: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func montar() -> void:
	no_centro(label(titulo, 24), 30, 700)
	no_centro(label(instrucao, 14, SUAVE), 66, 900)
	_anel = AnelTempo.new()
	_anel.position = Vector2(640, 330)
	add_child(_anel)
	_tempo = label("25:00", 60)
	no_centro(_tempo, 280, 400)
	no_centro(label(materia, 16, SUAVE), 360, 600)

	var caixa: PanelContainer = PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UIStyle.box(PAINEL, 10, 14))
	caixa.position = Vector2(450, 560)
	caixa.custom_minimum_size = Vector2(380, 0)
	add_child(caixa)
	var v: VBoxContainer = VBoxContainer.new()
	caixa.add_child(v)
	var h: HBoxContainer = HBoxContainer.new()
	v.add_child(h)
	var lf: Label = label("Foco", 15, TEXTO, false)
	lf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lf)
	_barra_txt = label("", 15, VERDE, false)
	h.add_child(_barra_txt)
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(350, 14)
	_barra.add_theme_stylebox_override("fill", UIStyle.box(TEAL, 6, 0))
	_barra.add_theme_stylebox_override("background", UIStyle.box(Color("#3a4370"), 6, 0))
	v.add_child(_barra)
	_atualizar_barra()


func _process(delta: float) -> void:
	if _acabou:
		return
	_t += delta
	var resta: float = maxf(25.0 * 60.0 * (1.0 - _t / DURACAO_REAL), 0.0)
	_tempo.text = "%02d:%02d" % [int(resta) / 60, int(resta) % 60]
	_anel.progresso = clampf(_t / DURACAO_REAL, 0.0, 1.0)
	_anel.queue_redraw()
	# notificações cada vez mais frequentes
	_proxima -= delta
	if _proxima <= 0.0 and _t < DURACAO_REAL - 1.5:
		_nova_distracao()
		_proxima = _rng.randf_range(0.9, 1.8) * (1.0 - 0.4 * _t / DURACAO_REAL)
	for a: Array in _avisos.duplicate():
		a[1] = float(a[1]) + delta
		var p: PanelContainer = a[0]
		if is_instance_valid(p):
			p.modulate = Color(1, 1, 1).lerp(Color(1, 0.75, 0.75), float(a[1]) / VIDA_NOTIFICACAO)
		if float(a[1]) >= VIDA_NOTIFICACAO:
			_abriu(a)
	# ideias que sobem
	_proxima_ideia -= delta
	if _proxima_ideia <= 0.0 and _t < DURACAO_REAL - 1.0:
		_nova_ideia()
		_proxima_ideia = _rng.randf_range(3.0, 4.5)
	for i: Array in _ideias.duplicate():
		var b: Button = i[0]
		if not is_instance_valid(b):
			_ideias.erase(i)
			continue
		b.position.y -= float(i[1]) * delta
		if b.position.y < 90.0:
			b.queue_free()
			_ideias.erase(i)
	if _t >= DURACAO_REAL:
		_fim()


func _nova_distracao() -> void:
	var d: Array = DISTRACOES[_rng.randi() % DISTRACOES.size()]
	Som.efeito("notificacao", -8.0)
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(Color("#f4f2ee"), 10, 10))
	p.custom_minimum_size = Vector2(250, 0)
	# em qualquer canto, menos em cima do relógio
	var lado: bool = _rng.randf() < 0.5
	p.position = Vector2(_rng.randf_range(30, 340) if lado else _rng.randf_range(880, 1000), _rng.randf_range(110, 470))
	add_child(p)
	var h: HBoxContainer = HBoxContainer.new()
	p.add_child(h)
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(label(d[0], 14, Color("#1c2340"), false))
	v.add_child(label(d[1], 12, Color("#444a66"), false))
	var x: Button = botao("X", CORAL, 40, 40)
	h.add_child(x)
	var entrada: Array = [p, 0.0]
	_avisos.append(entrada)
	x.pressed.connect(func() -> void: _fechou(entrada))
	p.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.15)


func _fechou(a: Array) -> void:
	if not _avisos.has(a):
		return
	_avisos.erase(a)
	(a[0] as Node).queue_free()
	_foco = clampf(_foco + 6.0, 0.0, 100.0)
	_fechadas += 1
	Som.efeito("ui_clique", -6.0)
	_atualizar_barra()


func _abriu(a: Array) -> void:
	_avisos.erase(a)
	(a[0] as Node).queue_free()
	_foco = clampf(_foco - 12.0, 0.0, 100.0)
	_abertas += 1
	Som.efeito("prova_erro", -8.0)
	_atualizar_barra()


func _nova_ideia() -> void:
	var b: Button = botao("ideia!", Color("#f6c445"), 110, 40)
	b.add_theme_color_override("font_color", Color("#1c2340"))
	b.position = Vector2(_rng.randf_range(520, 680), 640)
	add_child(b)
	var entrada: Array = [b, _rng.randf_range(90.0, 130.0)]
	_ideias.append(entrada)
	b.pressed.connect(func() -> void:
		_foco = clampf(_foco + 8.0, 0.0, 100.0)
		Som.efeito("dominio_subiu_plim", -8.0)
		_atualizar_barra()
		_ideias.erase(entrada)
		b.queue_free())


func _multiplicador() -> float:
	return 0.8 + 0.5 * _foco / 100.0


func _atualizar_barra() -> void:
	_barra.value = _foco
	_barra_txt.text = "%d%%  ·  rendimento ×%s" % [int(_foco), ("%.2f" % _multiplicador()).replace(".", ",")]


func _fim() -> void:
	_acabou = true
	for a: Array in _avisos:
		(a[0] as Node).queue_free()
	_avisos.clear()
	for i: Array in _ideias:
		if is_instance_valid(i[0]):
			(i[0] as Node).queue_free()
	_ideias.clear()
	Som.efeito("dominio_subiu_plim")
	_tempo.text = "00:00"
	no_centro(label("Distrações fechadas: %d · abertas: %d" % [_fechadas, _abertas], 16, TEXTO), 440, 600)
	var ok: Button = botao("Continuar  ·  rendimento ×%s" % ("%.2f" % _multiplicador()).replace(".", ","), TEAL, 320, 46)
	no_centro(ok, 480, 320)
	ok.pressed.connect(func() -> void: fechar({"foco": _foco, "multiplicador": _multiplicador()}))
	ok.grab_focus()


class AnelTempo extends Node2D:
	var progresso: float = 0.0

	func _draw() -> void:
		draw_arc(Vector2.ZERO, 130.0, 0.0, TAU, 96, Color("#2f3756"), 16.0, true)
		draw_arc(Vector2.ZERO, 130.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - progresso), 96, Color("#e76f51"), 16.0, true)
