extends CanvasLayer
class_name AjustesPopup
## Painel de ajustes: volume (Música, Efeitos, Ambiente) e acessibilidade
## (tamanho da fonte, modo para daltonismo e efeitos de tela, GDD seção 6). Uso: add_child(AjustesPopup.new()); popup.abrir()

signal fechado

var _sliders: Dictionary = {}
var _fonte: HSlider
var _fonte_txt: Label
var _cor: OptionButton
var _efeitos: CheckButton


func _ready() -> void:
	layer = 50
	set_meta("com_escala", true)
	var fundo: ColorRect = ColorRect.new()
	fundo.color = Color(0.03, 0.04, 0.1, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.box(Color("#1f2540"), 14, 26))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(500, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var t: Label = Label.new()
	t.text = "Ajustes"
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color("#e8ecff"))
	v.add_child(t)

	v.add_child(_subtitulo("Som"))
	for bus: String in Som.BUSES:
		var linha: HBoxContainer = HBoxContainer.new()
		linha.add_theme_constant_override("separation", 12)
		v.add_child(linha)
		var nome: Label = Label.new()
		nome.text = {"Musica": "Música", "Efeitos": "Efeitos", "Ambiente": "Ambiente"}[bus]
		nome.custom_minimum_size = Vector2(140, 0)
		nome.add_theme_color_override("font_color", Color("#aab3e0"))
		linha.add_child(nome)
		var s: HSlider = HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(Som.volumes[bus])
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.value_changed.connect(_mudou.bind(bus))
		linha.add_child(s)
		_sliders[bus] = s

	v.add_child(_subtitulo("Acessibilidade"))
	var lf: HBoxContainer = _linha(v, "Tamanho do texto")
	_fonte = HSlider.new()
	_fonte.min_value = Acessibilidade.ESCALA_MIN
	_fonte.max_value = Acessibilidade.ESCALA_MAX
	_fonte.step = 0.1
	_fonte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fonte.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fonte.drag_ended.connect(func(_m: bool) -> void: Acessibilidade.definir_escala(_fonte.value))
	_fonte.value_changed.connect(func(x: float) -> void: _fonte_txt.text = "%d%%" % int(round(x * 100.0)))
	lf.add_child(_fonte)
	_fonte_txt = Label.new()
	_fonte_txt.custom_minimum_size = Vector2(52, 0)
	_fonte_txt.add_theme_color_override("font_color", Color("#e8ecff"))
	lf.add_child(_fonte_txt)

	var lc: HBoxContainer = _linha(v, "Daltonismo")
	_cor = OptionButton.new()
	for m: String in Acessibilidade.MODOS_COR:
		_cor.add_item(m)
	_cor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cor.item_selected.connect(func(i: int) -> void: Acessibilidade.definir_modo_cor(i))
	lc.add_child(_cor)

	var le: HBoxContainer = _linha(v, "Efeitos de tela")
	_efeitos = CheckButton.new()
	_efeitos.text = "vinheta da crise e chuva"
	_efeitos.add_theme_color_override("font_color", Color("#aab3e0"))
	_efeitos.toggled.connect(func(b: bool) -> void: Acessibilidade.definir_efeitos(b))
	le.add_child(_efeitos)

	var fechar: Button = Button.new()
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(0, 42)
	UIStyle.style_button(fechar, Color("#2a9d8f"), Color("#34b8a8"))
	fechar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	fechar.pressed.connect(fechar_painel)
	v.add_child(fechar)
	hide()


func abrir() -> void:
	for bus: String in _sliders.keys():
		(_sliders[bus] as HSlider).set_value_no_signal(float(Som.volumes[bus]))
	_fonte.set_value_no_signal(Acessibilidade.escala_fonte)
	_fonte_txt.text = "%d%%" % int(round(Acessibilidade.escala_fonte * 100.0))
	_cor.select(Acessibilidade.modo_cor)
	_efeitos.set_pressed_no_signal(Acessibilidade.efeitos_tela)
	show()


func fechar_painel() -> void:
	Som.salvar_ajustes()
	Acessibilidade.salvar()
	hide()
	fechado.emit()


func _mudou(valor: float, bus: String) -> void:
	Som.definir_volume(bus, valor)
	if bus == "Efeitos":
		Som.efeito("ui_clique")


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar_painel()


func _subtitulo(texto: String) -> Label:
	var l: Label = Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color("#f0a15c"))
	return l


func _linha(pai: Control, texto: String) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pai.add_child(h)
	var nome: Label = Label.new()
	nome.text = texto
	nome.custom_minimum_size = Vector2(140, 0)
	nome.add_theme_color_override("font_color", Color("#aab3e0"))
	h.add_child(nome)
	return h
