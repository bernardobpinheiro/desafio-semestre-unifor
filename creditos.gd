extends Control
## Créditos (Storyboard #64): cartão fixo sobre o campus à noite desfocado.
## Clique, Esc ou o botão voltam ao menu.

var _saindo: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var campus: Campus3D = Campus3D.new()
	add_child(campus)
	campus.definir_hora(30, false, true)
	campus.set("_zoom_alvo", 48.0)
	var desf: ColorRect = ColorRect.new()
	var sh: ShaderMaterial = ShaderMaterial.new()
	sh.shader = load("res://desfoque.gdshader") as Shader
	desf.material = sh
	desf.set_anchors_preset(Control.PRESET_FULL_RECT)
	desf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(desf)
	var escuro: ColorRect = ColorRect.new()
	escuro.color = Color(0.03, 0.06, 0.08, 0.55)
	escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(escuro)

	var v: VBoxContainer = VBoxContainer.new()
	v.position = Vector2(340, 130)
	v.size = Vector2(600, 0)
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	v.add_child(_label("Desafio: um semestre na Unifor", 30, Color.WHITE, true))
	v.add_child(_label("Obrigado por jogar.", 16, Color("#e8ecff"), true))
	var esp: Control = Control.new()
	esp.custom_minimum_size = Vector2(0, 20)
	v.add_child(esp)
	var g: GridContainer = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	for par: Array in [
		["Game design e programação", "Equipe do projeto"],
		["Narrativa e roteiro", "Equipe do projeto"],
		["Arte e áudio", "Equipe do projeto"],
		["Motor", "Godot 4.7"],
		["Equipe", "Bernardo, Gustavo, Lucas e Marcelo"],
	]:
		var a: Label = _label(par[0], 14, Color("#aab3e0"), false)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		a.custom_minimum_size = Vector2(288, 0)
		g.add_child(a)
		g.add_child(_label(par[1], 14, Color.WHITE, false))
	var esp2: Control = Control.new()
	esp2.custom_minimum_size = Vector2(0, 24)
	v.add_child(esp2)
	var ajuda: PanelContainer = PanelContainer.new()
	ajuda.add_theme_stylebox_override("panel", UIStyle.box(Color("#232b55"), 8, 12))
	ajuda.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ajuda.custom_minimum_size = Vector2(420, 0)
	v.add_child(ajuda)
	var av: VBoxContainer = VBoxContainer.new()
	ajuda.add_child(av)
	av.add_child(_label("Se o semestre real estiver pesado, peça ajuda:", 13, Color.WHITE, true))
	av.add_child(_label("NAMI da sua universidade · CVV 188 (24 h, gratuito)", 13, Color("#f0a15c"), true))
	var esp3: Control = Control.new()
	esp3.custom_minimum_size = Vector2(0, 20)
	v.add_child(esp3)
	var b: Button = Button.new()
	b.text = "Voltar ao menu"
	b.custom_minimum_size = Vector2(200, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UIStyle.style_button(b, Color("#2a9d8f"), Color("#34b8a8"))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(_sair)
	v.add_child(b)
	Som.musica("tema_principal")
	Som.parar_ambiente()


func _unhandled_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k != null and k.pressed and k.keycode == KEY_ESCAPE:
		_sair()


func _sair() -> void:
	if _saindo:
		return
	_saindo = true
	get_tree().change_scene_to_file("res://tela_inicial.tscn")


func _label(t: String, tamanho: int, cor: Color, centro: bool) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
