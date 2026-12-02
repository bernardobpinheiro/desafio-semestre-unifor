extends Control
# Cena de demonstração: roda diálogo -> escolhas -> prova -> popup de bem-estar.

var dialogue := DialogueBox.new()
var choices := ChoiceBox.new()
var popup := WellbeingPopup.new()
var exam := ExamBox.new()

func _ready() -> void:
	# Fundo + título do cenário
	var bg := ColorRect.new()
	bg.color = Color("#cfe3df")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var title := Label.new()
	title.text = "LAB 3 · Informática"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#1c2340"))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_top = 20
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(title)

	for n in [dialogue, choices, popup, exam]:
		add_child(n)

	run_scene()

func run_scene() -> void:
	await dialogue.say("Rafa", "Tu é calouro(a), né? Sou o Rafa, monitor de Lógica. Terça e quinta, 16h, aqui no lab. Monitoria não é pra quem tá mal. É pra quem quer ir bem.")
	await dialogue.say("Alex (pensando)", "Amanhã tem Lógica às 14h. Dá pra estudar mais uma hora... ou não?",
		Color("#4a7fa8"), true)

	var i: int = await choices.ask([
		"Dormir agora (8 h) · sono 100",
		"Estudar +1h e dormir 6 h · sono 77",
		"Virar a noite · sono 41"])
	print("Escolheu: ", i)

	dialogue.close()

	# Prova
	exam.show_question("Cálculo I", 3, 8, "Qual é a derivada de f(x) = x² · sen(x) ?",
		["2x · cos(x)", "2x · sen(x) + x² · cos(x)", "x² · cos(x)", "2 · sen(x)"],
		1, 0.7, 14 * 60 + 32)
	var result: Array = await exam.answered
	print("Acertou? ", result[1])

	# Popup de bem-estar (ex.: estresse > 90)
	popup.open()
	popup.go_to_nami.connect(func(): print("Ir ao NAMI"))
	popup.breathe.connect(func(): print("Respirar agora"))
