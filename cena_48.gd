extends Node2D
# CENA 48 · EXT. · PRAÇA CENTRAL · NOITE
# Clímax: Bia vai trancar. Escolha mais importante do capítulo.
#   Opção 1: Bia vai ao NAMI e fica no curso.
#   Opção 2: Bia tranca no fim do capítulo.

signal scene_finished(bia_fica: bool)   # ligue isso ao seu estado de jogo

const COR_BIA := Color("#d9668a")
const COR_ALEX := Color("#2a9d8f")
const CHAO_Y := 560.0

var alex: Personagem
var bia: Personagem
var dialogue := DialogueBox.new()
var choices := ChoiceBox.new()
var hud := CanvasLayer.new()
var overlay := CanvasLayer.new()
var fade := ColorRect.new()

func _ready() -> void:
	Som.parar_musica()
	Som.ambiente("noite_grilos")
	add_child(PracaFundo.new())

	alex = Personagem.create("alex")
	alex.position = Vector2(470, CHAO_Y)
	alex.scale = Vector2(1.1, 1.1)
	alex.facing = 1
	alex.look = 1.0
	alex.modulate = Color("#dfe6ff")
	add_child(alex)

	bia = Personagem.create("bia")
	bia.position = Vector2(700, CHAO_Y)
	bia.scale = Vector2(1.1, 1.1)
	bia.facing = -1
	bia.look = -1.0
	bia.modulate = Color("#dfe6ff")
	add_child(bia)

	add_child(dialogue)
	add_child(choices)
	dialogue.typing_started.connect(_on_typing_started)
	dialogue.typing_ended.connect(_on_typing_ended)

	_build_hud()

	overlay.layer = 100
	add_child(overlay)
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(fade)

	_run()

# ------------------------------------------------------------------ roteiro

func _run() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 1.4)
	await tw.finished
	await get_tree().create_timer(0.4).timeout

	alex.set_expression("neutral")
	bia.set_expression("sad")
	var nome: String = str(Jogo.variaveis.get("nome", "Alex"))
	await dialogue.say("Bia", "%s... posso te contar uma coisa?" % nome, COR_BIA)
	await dialogue.say("Bia", "Acho que vou trancar o curso.", COR_BIA)
	alex.set_expression("surprised")
	await dialogue.say(nome, "Trancar? Por quê?", COR_ALEX)
	alex.set_expression("worried")
	await dialogue.say("Bia", "Saudade de casa. O dinheiro tá curto. E eu não entendo nada de Discreta.", COR_BIA)
	await dialogue.say("Bia", "Todo mundo parece que sabe o que tá fazendo. Menos eu.", COR_BIA)

	var i: int = await choices.ask([
		"Vamos no NAMI juntos?",
		"Agora não dá, tenho prova amanhã."],
		"ESCOLHA · a mais importante do capítulo  (clique ou tecle 1 / 2)")

	if i == 0:
		await _opcao_1()
	else:
		await _opcao_2()

# Opção 1 → Bia vai ao NAMI e fica no curso
func _opcao_1() -> void:
	alex.set_expression("smile")
	await dialogue.say(str(Jogo.variaveis.get("nome", "Alex")), "Bia, tu não tá sozinha. Vamos no NAMI juntos? Amanhã cedo.", COR_ALEX)

	bia.set_expression("surprised")
	dialogue.typing_ended.connect(_bia_sorri, CONNECT_ONE_SHOT)
	await dialogue.say("Bia", "...Tu vai comigo mesmo? Tá bom. Obrigada, viu?", COR_BIA)
	dialogue.close()

	# os dois saem juntos, rumo ao NAMI
	await get_tree().create_timer(0.5).timeout
	alex.look = 1.0
	bia.look = 1.0
	bia.facing = 1
	var t1 := alex.walk_to(1380, 3.2)
	bia.walk_to(1470, 3.2)
	await t1.finished
	await _finish(true)

# Opção 2 → Bia tranca no fim do capítulo
func _opcao_2() -> void:
	alex.set_expression("worried")
	await dialogue.say(str(Jogo.variaveis.get("nome", "Alex")), "Bia... agora não dá, tenho prova amanhã.", COR_ALEX)

	bia.set_expression("sad")
	await dialogue.say("Bia", "Ah. Tá. Boa prova.", COR_BIA)
	dialogue.close()

	# Bia vai embora sozinha
	await get_tree().create_timer(0.6).timeout
	bia.look = 1.0
	bia.facing = 1
	var t := bia.walk_to(1500, 4.5)
	await get_tree().create_timer(1.4).timeout
	alex.set_expression("sad")
	await t.finished
	await get_tree().create_timer(1.0).timeout
	await _finish(false)

func _bia_sorri() -> void:
	bia.set_expression("happy")

# ------------------------------------------------------------------ boca / fala

func _on_typing_started(speaker: String) -> void:
	alex.talking = speaker.begins_with("Alex")
	bia.talking = speaker == "Bia"

func _on_typing_ended() -> void:
	alex.talking = false
	bia.talking = false

# ------------------------------------------------------------------ HUD e final

func _build_hud() -> void:
	hud.layer = 5
	add_child(hud)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(Color(0.08, 0.10, 0.20, 0.88), 12, 14))
	p.position = Vector2(24, 20)
	hud.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	v.add_child(_label("CENA 48", 12, Color("#2a9d8f")))
	v.add_child(_label("EXT. · PRAÇA CENTRAL · NOITE", 18, Color("#e8ecff")))
	v.add_child(_label("Clímax: Bia vai trancar", 13, Color("#f0a15c")))

func _label(t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _finish(bia_fica: bool) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.88, 1.0)
	await tw.finished
	Jogo.registrar_cena_48(bia_fica)
	_show_result(bia_fica)
	scene_finished.emit(bia_fica)
	print("Cena 48 → Bia ", "fica no curso" if bia_fica else "tranca")

func _show_result(bia_fica: bool) -> void:
	var ui := CanvasLayer.new()
	ui.layer = 110
	add_child(ui)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.box(Color("#f6f4ee"), 14, 26))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(560, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	ui.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var t := Label.new()
	t.text = "Bia fica no curso" if bia_fica else "Bia tranca o curso"
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", Color("#2a9d8f") if bia_fica else Color("#e07a3f"))
	v.add_child(t)

	var s := Label.new()
	s.text = "Opção 1 · \"Vamos no NAMI juntos?\"" if bia_fica else "Opção 2 · \"Agora não dá, tenho prova amanhã.\""
	s.autowrap_mode = TextServer.AUTOWRAP_WORD
	s.add_theme_color_override("font_color", Color("#444a66"))
	v.add_child(s)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)

	# aberta pelo jogo (dia 32): só um botão, que segue para o Balanço
	if Jogo.cena48_na_historia:
		Jogo.cena48_na_historia = false
		var seguir := Button.new()
		seguir.text = "Continuar"
		seguir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIStyle.style_button(seguir, Color("#2a9d8f"), Color("#34b8a8"))
		seguir.alignment = HORIZONTAL_ALIGNMENT_CENTER
		seguir.pressed.connect(func(): get_tree().change_scene_to_file("res://progresso_dia.tscn"))
		row.add_child(seguir)
		return

	var b1 := Button.new()
	b1.text = "Jogar de novo"
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.style_button(b1, Color("#2a9d8f"), Color("#34b8a8"))
	b1.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b1.pressed.connect(func(): get_tree().reload_current_scene())
	row.add_child(b1)

	var b2 := Button.new()
	b2.text = "Terminar o dia"
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.style_button(b2, Color("#f0a15c"), Color("#f5b77e"), Color("#1c2340"))
	b2.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b2.pressed.connect(func(): get_tree().change_scene_to_file("res://progresso_dia.tscn"))
	row.add_child(b2)

	var b3 := Button.new()
	b3.text = "Menu"
	b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyle.style_button(b3, Color("#1f2540"), Color("#34407a"))
	b3.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b3.pressed.connect(func(): get_tree().change_scene_to_file("res://tela_inicial.tscn"))
	row.add_child(b3)
