extends Control
## Cartela de abertura de capítulo (quadros 22, 30, 42 e 52 do Storyboard).
## Mostra "Capítulo N · nome · dias" e o que foi desbloqueado.
## Fica 4 segundos ou até o clique e depois volta para a agenda.
## O fundo é o campus 3D desfocado. Antes do capítulo 2 vem o "gancho" (#29): a primeira tarefa chegou.

var _saindo: bool = false
var _pode_sair: bool = false
var _pulou_gancho: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var cap: int = Jogo.cartela_de_hoje()
	if cap < 0:
		cap = maxi(Jogo.capitulo_do_dia(), 1)
	Jogo.capitulos_vistos.append(cap)
	var info: Dictionary = Jogo.CAPITULOS[cap]

	var campus: Campus3D = Campus3D.new()
	add_child(campus)
	campus.definir_hora(30 if cap == 4 else 4, false, true)
	campus.set("_zoom_alvo", 48.0)
	var desf: ColorRect = ColorRect.new()
	var sh: ShaderMaterial = ShaderMaterial.new()
	sh.shader = load("res://desfoque.gdshader") as Shader
	desf.material = sh
	desf.set_anchors_preset(Control.PRESET_FULL_RECT)
	desf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(desf)
	var escuro: ColorRect = ColorRect.new()
	escuro.color = Color(0.06, 0.08, 0.17, 0.35)
	escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(escuro)

	if cap == 2:
		await _gancho(escuro)
	var v: VBoxContainer = VBoxContainer.new()
	v.position = Vector2(0, 190)
	v.size = Vector2(1280, 400)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	v.add_child(_label("CAPÍTULO %d" % cap, 20, Color("#f0a15c")))
	v.add_child(_label(info["nome"], 54, Color("#f6f4ee")))
	v.add_child(_label(info["dias"], 20, Color("#cfd6ff")))
	v.add_child(_label(Jogo.texto(str(info.get("meta", ""))), 18, Color("#f6c445")))
	var esp: Control = Control.new()
	esp.custom_minimum_size = Vector2(0, 26)
	v.add_child(esp)
	v.add_child(_label("DESBLOQUEADO NESTE CAPÍTULO", 12, Color("#aab3e0")))
	var chips: HBoxContainer = HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 10)
	v.add_child(chips)
	for item: String in info["libera"]:
		var chip: PanelContainer = PanelContainer.new()
		chip.add_theme_stylebox_override("panel", UIStyle.box(Color(0.16, 0.2, 0.36, 0.9), 16, 10, Color("#4a5690"), 1))
		chip.add_child(_label(item, 15, Color("#e8ecff")))
		chips.add_child(chip)
	v.add_child(_label("clique para continuar", 12, Color(1, 1, 1, 0.45)))

	if cap != 2:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.6)
	Som.efeito("pagina_virando")
	Som.musica("tema_principal")
	_pode_sair = true
	get_tree().create_timer(4.0).timeout.connect(_sair)


## Quadro #29: campus à noite, notificação da primeira tarefa e o "gancho do capítulo".
func _gancho(escuro: ColorRect) -> void:
	escuro.color = Color(0.02, 0.04, 0.1, 0.6)
	var g: Control = Control.new()
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(g)
	var n: PanelContainer = PanelContainer.new()
	n.add_theme_stylebox_override("panel", UIStyle.box(Color("#f4f2ee"), 10, 10))
	n.position = Vector2(460, 70)
	n.custom_minimum_size = Vector2(360, 0)
	g.add_child(n)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	n.add_child(h)
	var icone: PanelContainer = PanelContainer.new()
	icone.add_theme_stylebox_override("panel", UIStyle.box(Color("#f4a261"), 6, 6))
	var tl: Label = _label("T", 16, Color.WHITE)
	icone.add_child(tl)
	h.add_child(icone)
	var tx: VBoxContainer = VBoxContainer.new()
	tx.add_theme_constant_override("separation", 0)
	h.add_child(tx)
	for par: Array in [["Tarefas · agora", 10, Color("#6b7396")], ["Lista 1 de Cálculo I", 14, Color("#1c2340")], ["Prazo: Dia 10 · vale 10% da nota", 11, Color("#4a5276")]]:
		var l: Label = _label(par[0], par[1], par[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tx.add_child(l)
	var caixa: PanelContainer = PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UIStyle.box(Color(0.05, 0.07, 0.14, 0.92), 8, 12))
	caixa.position = Vector2(500, 560)
	caixa.custom_minimum_size = Vector2(280, 0)
	g.add_child(caixa)
	var cv: VBoxContainer = VBoxContainer.new()
	caixa.add_child(cv)
	cv.add_child(_label("Gancho do capítulo", 18, Color.WHITE))
	cv.add_child(_label("A primeira tarefa com prazo chegou.", 12, Color("#cfd6ff")))
	Som.efeito("notificacao")
	var t: float = 0.0
	while t < 3.5 and not _pulou_gancho:
		await get_tree().process_frame
		t += get_process_delta_time()
	g.queue_free()
	escuro.color = Color(0.06, 0.08, 0.17, 0.35)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if not _pode_sair:
			_pulou_gancho = true
		else:
			_sair()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		if not _pode_sair:
			_pulou_gancho = true
		else:
			_sair()


func _sair() -> void:
	if _saindo or not _pode_sair:
		return
	_saindo = true
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file("res://agenda.tscn"))


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
