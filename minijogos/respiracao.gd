class_name Respiracao
extends Minijogo
## Minijogo Respiração 4-4-6 (cena 51): inspire 4 s, segure 4 s, expire 6 s.
## Clique quando o círculo parar de crescer (fim do "inspire").
## Cada ciclo baixa o estresse; clicar no ritmo certo baixa mais.

const INSPIRA: float = 4.0
const SEGURA: float = 4.0
const EXPIRA: float = 6.0
const CICLOS: int = 4
const JANELA: float = 0.8        # tolerância do clique (segundos)

var estresse_inicial: float = 0.0
var _estresse: float = 0.0
var _t: float = 0.0
var _ciclo: int = 0
var _clicou: bool = false
var _circulo: Circulo
var _fase: Label
var _pontos: HBoxContainer
var _barra: ProgressBar
var _barra_txt: Label
var _dica: Label
var _acabou: bool = false


func montar() -> void:
	estresse_inicial = float(Jogo.status.get("estresse", 80.0))
	_estresse = estresse_inicial
	no_centro(label("Respiração 4-4-6", 26), 40, 600)
	_dica = label("Clique quando o círculo parar de crescer", 16, SUAVE)
	no_centro(_dica, 80, 700)
	_circulo = Circulo.new()
	_circulo.position = Vector2(640, 320)
	add_child(_circulo)
	_fase = label("inspire...", 30, Color("#1c3a4a"))
	no_centro(_fase, 300, 400)
	_pontos = HBoxContainer.new()
	_pontos.alignment = BoxContainer.ALIGNMENT_CENTER
	_pontos.add_theme_constant_override("separation", 12)
	no_centro(_pontos, 520, 300)
	for i: int in range(CICLOS):
		var p: Panel = Panel.new()
		p.custom_minimum_size = Vector2(16, 16)
		_pontos.add_child(p)
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.max_value = 100
	_barra.custom_minimum_size = Vector2(320, 10)
	_barra.add_theme_stylebox_override("fill", UIStyle.box(CORAL, 5, 0))
	_barra.add_theme_stylebox_override("background", UIStyle.box(Color("#2f3756"), 5, 0))
	no_centro(_barra, 570, 320)
	_barra_txt = label("", 15, TEXTO)
	no_centro(_barra_txt, 590, 400)
	var parar: Button = botao("Parar", Color("#2b3358"), 120, 36)
	parar.position = Vector2(1130, 650)
	add_child(parar)
	parar.pressed.connect(_fim)
	_atualizar()


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_clique()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and (event as InputEventKey).keycode == KEY_SPACE:
		_clique()


func _clique() -> void:
	if _acabou or _clicou:
		return
	var tc: float = fmod(_t, INSPIRA + SEGURA + EXPIRA)
	if absf(tc - INSPIRA) <= JANELA:
		_clicou = true
		_dica.text = "No ritmo!"
		_dica.add_theme_color_override("font_color", VERDE)
		Som.efeito("prova_acerto", -10.0)


func _process(delta: float) -> void:
	if _acabou:
		return
	_t += delta
	var dur: float = INSPIRA + SEGURA + EXPIRA
	var ciclo: int = int(_t / dur)
	if ciclo != _ciclo:
		_fechar_ciclo()
		_ciclo = ciclo
		if _ciclo >= CICLOS:
			_fim()
			return
	var tc: float = fmod(_t, dur)
	var r: float
	if tc < INSPIRA:
		r = lerpf(80.0, 170.0, ease(tc / INSPIRA, -2.0))
		_fase.text = "inspire...\n%d s" % ceili(INSPIRA - tc)
	elif tc < INSPIRA + SEGURA:
		r = 170.0
		_fase.text = "segure...\n%d s" % ceili(INSPIRA + SEGURA - tc)
	else:
		r = lerpf(170.0, 80.0, ease((tc - INSPIRA - SEGURA) / EXPIRA, -2.0))
		_fase.text = "expire...\n%d s" % ceili(dur - tc)
	_circulo.raio = r
	_circulo.queue_redraw()


func _fechar_ciclo() -> void:
	_estresse = maxf(_estresse - (9.0 if _clicou else 4.0), 0.0)
	_clicou = false
	_dica.text = "Clique quando o círculo parar de crescer"
	_dica.add_theme_color_override("font_color", SUAVE)
	_atualizar()


func _atualizar() -> void:
	for i: int in range(CICLOS):
		var p: Panel = _pontos.get_child(i)
		p.add_theme_stylebox_override("panel", UIStyle.box(Color("#9fe0d4") if i < _ciclo else Color(0, 0, 0, 0), 8, 0, Color("#9fe0d4"), 2))
	_barra.value = _estresse
	_barra_txt.text = "ciclo %d de %d  ·  Estresse %d → %d" % [mini(_ciclo + 1, CICLOS), CICLOS, int(estresse_inicial), int(_estresse)]


func _fim() -> void:
	if _acabou:
		return
	_acabou = true
	Jogo.status["estresse"] = _estresse
	var ok: Button = botao("Continuar", TEAL, 200, 46)
	no_centro(ok, 640, 200)
	ok.pressed.connect(func() -> void: fechar({"estresse_antes": estresse_inicial, "estresse_depois": _estresse}))
	ok.grab_focus()


class Circulo extends Node2D:
	var raio: float = 80.0

	func _draw() -> void:
		for k: int in range(3):
			draw_circle(Vector2.ZERO, raio + 40.0 - k * 14.0, Color(0.62, 0.88, 0.83, 0.08 + k * 0.05))
		draw_circle(Vector2.ZERO, raio, Color("#9fe0d4"))
