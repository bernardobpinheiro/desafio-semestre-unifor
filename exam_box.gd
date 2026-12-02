extends CanvasLayer
class_name ExamBox

signal answered(option_index: int, correct: bool)
signal time_up

var title_label: Label
var counter_label: Label
var question_label: Label
var option_buttons: Array[Button] = []
var focus_bar: ProgressBar
var timer_label: Label
var hint_label: Label
var timer: Timer
var correct_index := 0
var selected := -1
var seconds_left := 0

func _ready() -> void:
	layer = 15

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.box(Color("#fdfbf6"), 8, 24))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(540, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	# Cabeçalho
	var head := HBoxContainer.new()
	v.add_child(head)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.add_theme_color_override("font_color", Color("#1c2340"))
	head.add_child(title_label)
	counter_label = Label.new()
	counter_label.add_theme_color_override("font_color", Color("#777777"))
	head.add_child(counter_label)
	v.add_child(HSeparator.new())

	# Pergunta
	question_label = Label.new()
	question_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	question_label.add_theme_font_size_override("font_size", 18)
	question_label.add_theme_color_override("font_color", Color("#1c2340"))
	v.add_child(question_label)

	# Alternativas A–D
	for i in 4:
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 38)
		UIStyle.style_button(b, Color("#f0f1f4"), Color("#dfeee9"), Color("#1c2340"))
		var sel := UIStyle.box(Color("#e0f5f1"), 8, 12, Color("#2a9d8f"), 2)
		b.add_theme_stylebox_override("pressed", sel)
		b.add_theme_stylebox_override("hover_pressed", sel)
		b.pressed.connect(_on_option.bind(i))
		v.add_child(b)
		option_buttons.append(b)

	# Foco + timer
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	var foco := Label.new()
	foco.text = "Foco"
	foco.add_theme_color_override("font_color", Color("#1c2340"))
	foot.add_child(foco)
	focus_bar = ProgressBar.new()
	focus_bar.show_percentage = false
	focus_bar.custom_minimum_size = Vector2(0, 12)
	focus_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_bar.add_theme_stylebox_override("fill", UIStyle.box(Color("#f0a15c"), 6, 0))
	focus_bar.add_theme_stylebox_override("background", UIStyle.box(Color("#dcdcdc"), 6, 0))
	foot.add_child(focus_bar)
	timer_label = Label.new()
	timer_label.add_theme_font_size_override("font_size", 20)
	timer_label.add_theme_color_override("font_color", Color("#e07a3f"))
	foot.add_child(timer_label)

	hint_label = Label.new()
	hint_label.text = "Chance de acerto = domínio efetivo (com esquecimento) × rendimento (Yerkes-Dodson). O foco cai se o estresse sobe."
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	hint_label.add_theme_font_size_override("font_size", 10)
	hint_label.add_theme_color_override("font_color", Color("#777777"))
	v.add_child(hint_label)

	timer = Timer.new()
	timer.one_shot = false
	timer.wait_time = 1.0
	timer.timeout.connect(_tick)
	add_child(timer)
	hide()

func show_question(subject: String, n: int, total: int, question: String,
		options: Array, correct: int, focus: float, seconds: int) -> void:
	title_label.text = "Prova · " + subject
	counter_label.text = "Questão %d/%d" % [n, total]
	question_label.text = question
	correct_index = correct
	selected = -1
	for i in 4:
		option_buttons[i].text = "%s) %s" % ["ABCD"[i], options[i]]
		option_buttons[i].button_pressed = false
	focus_bar.value = focus * 100.0     # focus entre 0.0 e 1.0
	seconds_left = seconds
	_update_timer_label()
	timer.start()
	show()

func _on_option(i: int) -> void:
	for j in 4:
		option_buttons[j].button_pressed = (j == i)
	selected = i
	timer.stop()
	hide()
	answered.emit(i, i == correct_index)

func _tick() -> void:
	seconds_left -= 1
	_update_timer_label()
	if seconds_left <= 0:
		timer.stop()
		hide()
		time_up.emit()

func _update_timer_label() -> void:
	timer_label.text = "%02d:%02d" % [floori(seconds_left / 60.0), seconds_left % 60]
