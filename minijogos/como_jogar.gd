class_name ComoJogar
extends Minijogo
## "Como jogar": explica o jogo em 6 telas curtas.
## Aparece sozinho no começo do dia 1 e fica no menu, na tela inicial e no celular (app Ajuda).

const PAGINAS: Array = [
	["O objetivo", [
		"Você é calouro(a) de Ciência da Computação na Unifor.",
		"Passe nas 4 disciplinas (nota 7 ou mais) sem destruir a sua saúde.",
		"O semestre tem 6 semanas. A última (dias 36 a 39) é a Semana de Provas.",
		"Ninguém perde o jogo: no fim, o boletim decide qual dos 5 finais você ganha."]],
	["1. De manhã: monte o seu dia", [
		"Às 07:00 abre a agenda. As aulas já vêm marcadas (blocos azuis e laranja).",
		"Arraste as atividades para os horários livres: estudar um tópico, almoçar,",
		"passar no bebedouro, descansar, revisar, fazer tarefas...",
		"Depois clique em Começar o dia."]],
	["2. O dia passa no campus", [
		"Seu personagem anda sozinho até cada atividade, pela rota mais curta (Dijkstra).",
		"Nas aulas você aprende a matéria do dia; faltar é perder a matéria.",
		"Espaço pausa · 1, 2, 3 mudam a velocidade · Tab abre o celular · R troca a rota.",
		"Q/E giram a câmera, a roda do mouse dá zoom."]],
	["3. Tudo o que você faz tem uma escolha", [
		"Aula: o professor propõe uma atividade (anotar a explicação, perguntas ou exercício no quadro).",
		"Cantina: o que comer e com quem sentar. Estudo: como estudar. Monitoria: qual dúvida levar.",
		"Pausa, cochilo, NAMI, grupo de estudo, tarefas e bebedouro também têm escolhas.",
		"Revisar com flashcards abre o quiz dos flashcards.",
		"As escolhas mudam status, dinheiro, amizades e o quanto você aprende."]],
	["4. As escolhas mudam a história", [
		"Conversar com o Tiago, mandar o Rafa dormir, puxar papo com a Iara, ajudar a Bia...",
		"Cada escolha abre cenas diferentes mais tarde e muda o final do semestre."]],
	["5. Cuide do corpo", [
		"Os 5 anéis no topo: sono, nutrição, hidratação, energia e estresse. Ao lado, o humor.",
		"Sono, comida e água abaixo de 50 fazem o estudo render menos.",
		"Um pouco de estresse ajuda; estresse alto atrapalha (curva de Yerkes-Dodson).",
		"No celular, o app Saúde mostra quanto o seu estudo está rendendo agora."]],
	["6. À noite: o Balanço", [
		"Às 23:00 o jogo compara a sua agenda com a melhor possível (mochila).",
		"Escolha quanto dormir: 8 h, 6 h ou virar a noite.",
		"Dormindo, você esquece um pouco do que estudou (curva do esquecimento).",
		"Revisar e dormir bem fazem a matéria ficar. Bom semestre!"]],
]

var _pagina: int = 0
var _caixa: VBoxContainer


func montar() -> void:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(Color("#232b44"), 14, 30))
	p.position = Vector2(190, 110)
	p.size = Vector2(900, 500)
	add_child(p)
	_caixa = VBoxContainer.new()
	_caixa.add_theme_constant_override("separation", 14)
	p.add_child(_caixa)
	_mostrar()


func _mostrar() -> void:
	for c: Node in _caixa.get_children():
		c.queue_free()
	var pg: Array = PAGINAS[_pagina]
	_caixa.add_child(label("COMO JOGAR · %d de %d" % [_pagina + 1, PAGINAS.size()], 13, LARANJA, false))
	_caixa.add_child(label(pg[0], 30, TEXTO, false))
	for linha: String in pg[1]:
		var l: Label = label(Jogo.texto(linha), 18, Color("#cfd6ff"), false)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size = Vector2(840, 0)
		_caixa.add_child(l)
	var esp: Control = Control.new()
	esp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caixa.add_child(esp)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_END
	_caixa.add_child(h)
	if _pagina > 0:
		var ant: Button = botao("‹ Anterior", Color("#2b3450"), 160, 44)
		ant.pressed.connect(func() -> void:
			_pagina -= 1
			_mostrar())
		h.add_child(ant)
	var ultima: bool = _pagina == PAGINAS.size() - 1
	var prox: Button = botao("Entendi, vamos lá" if ultima else "Próximo ›", TEAL, 200, 44)
	prox.pressed.connect(func() -> void:
		if ultima:
			fechar({})
		else:
			_pagina += 1
			_mostrar())
	h.add_child(prox)


func _unhandled_key_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k != null and k.pressed and k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fechar({})
