extends Node3D
## Abertura do dia 1, como no Storyboard:
##   #04  ônibus chega na parada (ilustração 2D, faixas pretas de cinema) + "Fortaleza, fevereiro."
##   #05  Alex pensando na parada            (historia.tscn: chegada_pensamento)
##   #06  "Campus da Unifor": o campus 3D visto de cima, girando devagar
##   #07  Bia se apresenta                   (historia.tscn: bia_se_apresenta)
##   depois: Agenda do dia 1 (#08)
## Jogo.variaveis["abertura_parte"] diz qual parte tocar (1 = ônibus, 2 = campus). Clique pula.

var _parte: int = 1
var _fim: bool = false
var _campus: Campus3D


func _ready() -> void:
	_parte = int(Jogo.variaveis.get("abertura_parte", 1))
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)
	if _parte == 1:
		var cena: OnibusChegando = OnibusChegando.new()
		ui.add_child(cena)
		Som.ambiente("dia_passaros")
		await get_tree().create_timer(5.5).timeout
	else:
		_campus = Campus3D.new()
		add_child(_campus)
		_campus.definir_hora(4, false, true)
		_campus.camera_do_ceu()
		_campus._zoom_alvo = 62.0
		_campus._camera.position = Vector3(0, 40, 40)
		_campus.set("_aerea", false)
		var caixa: PanelContainer = PanelContainer.new()
		caixa.add_theme_stylebox_override("panel", UIStyle.box(Color(0.1, 0.35, 0.3, 0.92), 8, 12))
		caixa.position = Vector2(440, 618)
		caixa.custom_minimum_size = Vector2(400, 0)
		ui.add_child(caixa)
		var v: VBoxContainer = VBoxContainer.new()
		caixa.add_child(v)
		v.add_child(_label("Campus da Unifor", 22, Color.WHITE))
		v.add_child(_label("13 locais · ligados por caminhos ao sol e passarelas cobertas", 12, Color("#d8f3ee")))
		await get_tree().create_timer(5.0).timeout
	_seguir()


func _process(delta: float) -> void:
	if _campus != null:
		_campus.set("_giro_alvo", float(_campus.get("_giro_alvo")) + delta * 6.0)


func _unhandled_input(event: InputEvent) -> void:
	var m: InputEventMouseButton = event as InputEventMouseButton
	var k: InputEventKey = event as InputEventKey
	if (m != null and m.pressed and m.button_index == MOUSE_BUTTON_LEFT) or (k != null and k.pressed and k.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]):
		_seguir()


func _seguir() -> void:
	if _fim:
		return
	_fim = true
	Jogo.legenda_cenas = ""
	if _parte == 1:
		Jogo.variaveis["abertura_parte"] = 2
		Jogo.fila_cenas = ["chegada_pensamento"]
		Jogo.depois_das_cenas = "res://abertura.tscn"
	else:
		Jogo.variaveis.erase("abertura_parte")
		Jogo.fila_cenas = ["bia_se_apresenta"]
		Jogo.depois_das_cenas = "res://agenda.tscn"
	get_tree().change_scene_to_file("res://historia.tscn")


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Quadro #04: ilustração lateral do ônibus chegando na parada da Unifor.
class OnibusChegando extends Control:
	var _x_onibus: float = -520.0
	var _t: float = 0.0

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw: Tween = create_tween()
		tw.tween_property(self, "_x_onibus", 640.0, 3.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var caixa: PanelContainer = PanelContainer.new()
		caixa.add_theme_stylebox_override("panel", UIStyle.box(Color(0.2, 0.25, 0.35, 0.75), 6, 10))
		caixa.position = Vector2(500, 70)
		caixa.custom_minimum_size = Vector2(280, 0)
		caixa.modulate.a = 0.0
		add_child(caixa)
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		caixa.add_child(v)
		for par: Array in [["Fortaleza, fevereiro.", 20], ["Primeiro dia do primeiro semestre.", 12]]:
			var l: Label = Label.new()
			l.text = par[0]
			l.add_theme_font_size_override("font_size", par[1])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		var tw2: Tween = create_tween()
		tw2.tween_interval(1.0)
		tw2.tween_property(caixa, "modulate:a", 1.0, 0.8)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# céu, nuvens e cidade
		draw_rect(Rect2(0, 0, 1280, 720), Color("#8fd0f2"))
		for n: Array in [[180, 160, 1.0], [520, 120, 0.8], [1100, 170, 1.1], [900, 90, 0.7]]:
			var x: float = fmod(float(n[0]) + _t * 6.0, 1400.0) - 60.0
			_nuvem(Vector2(x, n[1]), n[2])
		var predios: Array = [[60, 80], [170, 130], [260, 70], [360, 150], [470, 100], [570, 170], [690, 120], [790, 90], [900, 160], [1010, 110], [1120, 140], [1210, 90]]
		for p: Array in predios:
			draw_rect(Rect2(p[0], 470 - p[1] * 1.3, 80, p[1] * 1.3), Color("#b9c8da"))
			for j: int in range(3):
				draw_rect(Rect2(p[0] + 10, 470 - p[1] * 1.3 + 16 + j * 34, 60, 10), Color("#d6e1ec"))
		# árvores
		for i: int in range(14):
			var x2: float = 20.0 + i * 96.0
			draw_rect(Rect2(x2 - 4, 470, 8, 40), Color("#7a5232"))
			draw_circle(Vector2(x2, 465), 34, Color("#62b05a"))
		# calçada e rua
		draw_rect(Rect2(0, 505, 1280, 28), Color("#c8ccd3"))
		draw_rect(Rect2(0, 533, 1280, 140), Color("#5b6070"))
		for i: int in range(0, 1300, 90):
			draw_rect(Rect2(i, 600, 46, 6), Color("#f4f4f4"))
		draw_rect(Rect2(0, 668, 1280, 30), Color("#c8ccd3"))
		# placa da parada
		draw_rect(Rect2(1116, 400, 6, 260), Color("#6b7280"))
		draw_rect(Rect2(1072, 390, 96, 32), Color("#2a9d8f"))
		draw_string(ThemeDB.fallback_font, Vector2(1072, 413), "UNIFOR", HORIZONTAL_ALIGNMENT_CENTER, 96, 16, Color.WHITE)
		# ônibus (verde-água, como no quadro)
		var x0: float = _x_onibus - 230.0
		var balanco: float = 0.0 if _x_onibus >= 639.0 else sin(_t * 18.0) * 1.5
		var y0: float = 515.0 + balanco
		draw_rect(Rect2(x0, y0, 470, 120), Color("#2a9d8f"))
		draw_rect(Rect2(x0, y0 + 98, 470, 22), Color("#23867a"))
		for j: int in range(5):
			draw_rect(Rect2(x0 + 18 + j * 78, y0 + 22, 62, 40), Color("#d8f3ee"))
		draw_rect(Rect2(x0 + 412, y0 + 22, 48, 92), Color("#15324a"))
		draw_rect(Rect2(x0 + 360, y0 + 4, 100, 16), Color("#15324a"))
		draw_string(ThemeDB.fallback_font, Vector2(x0 + 360, y0 + 17), "UNIFOR", HORIZONTAL_ALIGNMENT_CENTER, 100, 12, Color("#f6c445"))
		for wx: float in [x0 + 80, x0 + 380]:
			draw_circle(Vector2(wx, y0 + 122), 26, Color("#1f2433"))
			draw_circle(Vector2(wx, y0 + 122), 10, Color("#9ca3af"))
		# faixas de cinema
		draw_rect(Rect2(0, 0, 1280, 40), Color.BLACK)
		draw_rect(Rect2(0, 680, 1280, 40), Color.BLACK)

	func _nuvem(c: Vector2, e: float) -> void:
		for o: Array in [[-40, 6, 26], [0, -6, 34], [42, 4, 28], [80, 8, 20]]:
			draw_circle(c + Vector2(o[0], o[1]) * e, float(o[2]) * e, Color.WHITE)
