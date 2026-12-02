class_name AppMapa
extends Minijogo
## App Mapa (quadro #26): destinos com tempo e água perdida, calculados pelo Dijkstra.
## "Mais rápida" (λ = 0) e "Mais saudável" (λ = 3) trocam a função de custo:
##     custo = tempo + λ · minutos no sol
## Tocar num destino mostra a rota no campus (setas laranja no chão).

var _lista: VBoxContainer


func montar() -> void:
	_lista = celular("Mapa", 380)
	_preencher()


func _preencher() -> void:
	for c: Node in _lista.get_children():
		c.queue_free()
	var abas: HBoxContainer = HBoxContainer.new()
	abas.add_theme_constant_override("separation", 6)
	_lista.add_child(abas)
	for par: Array in [["Mais rápida", false], ["Mais saudável", true]]:
		var b: Button = botao(par[0], TEAL if Jogo.rota_saudavel == par[1] else Color("#2b3450"), 170, 34)
		b.pressed.connect(func() -> void:
			Jogo.rota_saudavel = par[1]
			_preencher())
		abas.add_child(b)
	_lista.add_child(label("Dijkstra com custo = tempo + λ · sol", 12, SUAVE, false))
	_lista.add_child(label("λ = 0 (rápida) ou λ = 3 (saudável)", 12, SUAVE, false))
	var b0: int = Jogo.bloco_atual
	if Jogo.sol_forte(b0):
		_lista.add_child(label("Sol forte: a rota saudável poupa hidratação", 12, LARANJA, false))
	var rotas: Rotas = Rotas.new()
	var aqui: String = Jogo.local_atual
	var destinos: Array = []
	for id: String in rotas.locais:
		if id.begins_with("passarela") or id == aqui:
			continue
		var r: Dictionary = rotas.menor_caminho(aqui, id, Jogo.rota_saudavel, Jogo.chovendo(b0))
		destinos.append([id, r])
	destinos.sort_custom(func(x: Array, y: Array) -> bool: return str(rotas.locais[x[0]]["nome"]) < str(rotas.locais[y[0]]["nome"]))
	for d: Array in destinos:
		var r2: Dictionary = d[1]
		var b2: Button = Button.new()
		b2.text = "%s  ·  %d min  ·  −%s água" % [rotas.locais[d[0]]["nome"], int(round(r2["minutos"])), ("%.1f" % float(r2["agua"])).replace(".", ",")]
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.add_theme_font_size_override("font_size", 12)
		b2.custom_minimum_size = Vector2(0, 30)
		UIStyle.style_button(b2, Color("#262e48"), Color("#34407a"))
		b2.pressed.connect(func() -> void: fechar({"app": "rota", "destino": d[0]}))
		_lista.add_child(b2)
	var l: Label = label("%s (você está aqui)" % rotas.locais[aqui]["nome"], 12, SUAVE, false) if rotas.locais.has(aqui) else null
	if l != null:
		_lista.add_child(l)
