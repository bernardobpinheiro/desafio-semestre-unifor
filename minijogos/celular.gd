class_name Celular
extends Minijogo
## Celular do jogo (tecla Tab, Esc fecha): tela inicial com os apps.
## Apps bloqueados mostram "Cap. N" (Tarefas e Revisão no capítulo 2, Mensagens quando
## chegar a primeira mensagem). Emite terminou({"app": id}) quando o app abre
## numa tela própria (Agenda, Mapa); os outros abrem por cima, aqui mesmo.

const APPS: Array = [
	["agenda", "Agenda", 0], ["mapa", "Mapa", 0], ["saude", "Saúde", 0], ["tarefas", "Tarefas", 2],
	["revisao", "Revisão", 2], ["mensagens", "Mensagens", 0], ["ajuda", "Como jogar", 0], ["ajustes", "Ajustes", 0],
]


func montar() -> void:
	var lista: VBoxContainer = celular("Início", 380)
	lista.add_child(label("Desafio · um semestre na Unifor", 12, SUAVE))
	var grade: GridContainer = GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 18)
	grade.add_theme_constant_override("v_separation", 18)
	lista.add_child(grade)
	for app: Array in APPS:
		var bloqueado: String = _bloqueio(app)
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		var b: Button = Button.new()
		if app[0] == "ajuda":
			b.text = "?"
			b.add_theme_font_size_override("font_size", 40)
		else:
			b.icon = load("res://assets/ui/icones/apps/%s_branco.png" % app[0]) as Texture2D
			b.expand_icon = true
		b.custom_minimum_size = Vector2(88, 88)
		b.focus_mode = Control.FOCUS_NONE
		var cor: Color = Color("#3d4a82") if bloqueado != "" else Color({"agenda": "#2a9d8f", "mapa": "#457b9d", "saude": "#e76f51",
			"tarefas": "#f4a261", "revisao": "#6d597a", "mensagens": "#90be6d", "ajuda": "#e9a23b", "ajustes": "#4a5276"}[app[0]])
		UIStyle.style_button(b, cor, cor.lightened(0.15))
		b.disabled = bloqueado != ""
		b.pressed.connect(_abrir.bind(app[0]))
		v.add_child(b)
		v.add_child(label(app[1] if bloqueado == "" else bloqueado, 12, TEXTO if bloqueado == "" else SUAVE))
		grade.add_child(v)


func _bloqueio(app: Array) -> String:
	if Jogo.capitulo_do_dia() < int(app[2]):
		return "Cap. %d" % int(app[2])
	if app[0] == "mensagens" and Jogo.mensagens.is_empty():
		return "Nenhuma"
	return ""


func _unhandled_key_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k != null and k.pressed and (k.keycode == KEY_ESCAPE or k.keycode == KEY_TAB):
		get_viewport().set_input_as_handled()
		# Esc dentro de um app volta para a tela inicial; na tela inicial, fecha o celular
		var app: Minijogo = null
		for c: Node in get_children():
			if c is Minijogo and not c.is_queued_for_deletion():
				app = c
		if app != null and k.keycode == KEY_ESCAPE:
			app.fechar({})
		else:
			fechar({})


func _abrir(id: String) -> void:
	Som.efeito("ui_clique")
	match id:
		"agenda":
			fechar({"app": id})
		"mapa":
			var mapa: AppMapa = AppMapa.new()
			add_child(mapa)
			var r: Dictionary = await mapa.terminou
			if r.has("destino"):
				fechar(r)          # a agenda mostra a rota no campus
		"ajustes":
			var a: AjustesPopup = AjustesPopup.new()
			add_child(a)
			a.abrir()
		_:
			var m: Minijogo = {"saude": AppSaude, "tarefas": AppTarefas, "revisao": AppRevisao, "mensagens": AppMensagens, "ajuda": ComoJogar}[id].new()
			add_child(m)
