extends Control
## Mapa do campus (app Mapa do celular).
## Mostra os prédios, as passarelas cobertas e os caminhos no sol.
## Escolha um destino (na lista ou clicando no mapa): a rota é calculada pelo Dijkstra
## (algoritmos/rotas.gd) e aparece com setas laranja. "Ir para cá" faz o personagem andar.
## Tecla R troca entre rota rápida e saudável.

const COR_PREDIO: Dictionary = {
	"bloco_aulas": Color("#3f6fb5"), "laboratorio": Color("#2a9d8f"), "biblioteca": Color("#7a5fb0"),
	"cantina": Color("#e76f51"), "convivencia": Color("#c9a227"), "nami": Color("#d9668f"),
	"praca": Color("#6aa84f"), "parada": Color("#8a94b8"), "entrada": Color("#8a94b8"),
}

var rotas: Rotas = Rotas.new()
var destino: String = "bloco_aulas"
var _desenho: DesenhoMapa
var _saudavel: CheckButton
var _chuva: CheckButton
var _info: Label
var _onde: Label
var _ir: Button
var _botoes: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#141a33")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_desenho = DesenhoMapa.new()
	_desenho.rotas = rotas
	_desenho.position = Vector2(16, 16)
	_desenho.size = Vector2(880, 688)
	_desenho.clicou.connect(_escolher)
	add_child(_desenho)

	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(Color("#1f2540"), 12, 16))
	p.position = Vector2(912, 16)
	p.size = Vector2(352, 688)
	add_child(p)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(_label("Mapa do campus", 24, Color("#e8ecff")))
	_onde = _label("", 15, Color("#f0a15c"))
	v.add_child(_onde)
	v.add_child(_label("Para onde?", 14, Color("#aab3e0")))
	var grade: GridContainer = GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 6)
	grade.add_theme_constant_override("v_separation", 6)
	v.add_child(grade)
	for id: String in rotas.locais:
		if id.begins_with("passarela") or rotas.locais[id]["bebedouro"]:
			continue
		var b: Button = Button.new()
		b.text = rotas.locais[id]["nome"]
		b.custom_minimum_size = Vector2(156, 30)
		b.clip_text = true
		b.pressed.connect(_escolher.bind(id))
		grade.add_child(b)
		_botoes[id] = b
	_saudavel = CheckButton.new()
	_saudavel.text = "Rota saudável (sombra)  · R"
	_saudavel.button_pressed = Jogo.rota_saudavel
	_saudavel.toggled.connect(func(b: bool) -> void:
		Jogo.rota_saudavel = b          # vale também para o deslocamento durante o dia
		_atualizar())
	v.add_child(_saudavel)
	_chuva = CheckButton.new()
	_chuva.text = "Está chovendo"
	_chuva.toggled.connect(func(_b: bool) -> void: _atualizar())
	v.add_child(_chuva)
	_info = _label("", 15, Color("#e8ecff"))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_info.custom_minimum_size = Vector2(320, 0)
	v.add_child(_info)
	var espaco: Control = Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(espaco)
	_ir = Button.new()
	_ir.text = "Ir para cá  ▶"
	_ir.custom_minimum_size = Vector2(0, 42)
	UIStyle.style_button(_ir, Color("#2a9d8f"), Color("#34b8a8"))
	_ir.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ir.pressed.connect(_andar)
	v.add_child(_ir)
	var voltar: Button = Button.new()
	voltar.text = "Voltar"
	voltar.custom_minimum_size = Vector2(0, 36)
	UIStyle.style_button(voltar, Color("#2b3358"), Color("#3d4a82"))
	voltar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	voltar.pressed.connect(func() -> void: get_tree().change_scene_to_file(Jogo.voltar_do_mapa))
	v.add_child(voltar)

	_desenho.alex = Jogo.local_atual
	_atualizar()
	Som.ambiente("dia_passaros")


func _unhandled_key_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k != null and k.pressed and k.keycode == KEY_R:
		_saudavel.button_pressed = not _saudavel.button_pressed


func _escolher(id: String) -> void:
	if _desenho.andando or id.begins_with("passarela") or rotas.locais[id]["bebedouro"]:
		return
	destino = id
	Som.efeito("ui_clique")
	_atualizar()


func _atualizar() -> void:
	var onde: String = Jogo.local_atual
	_onde.text = "Você está em: " + str(rotas.locais[onde]["nome"])
	for id: String in _botoes:
		var marcado: bool = id == destino
		UIStyle.style_button(_botoes[id], Color("#2a9d8f") if marcado else Color("#2b3358"), Color("#34b8a8") if marcado else Color("#3d4a82"))
		(_botoes[id] as Button).disabled = id == onde
	if destino == onde:
		_desenho.mostrar([], _chuva.button_pressed)
		_info.text = "Escolha um destino."
		_ir.disabled = true
		return
	var r: Dictionary = rotas.menor_caminho(onde, destino, _saudavel.button_pressed, _chuva.button_pressed)
	_desenho.mostrar(r["caminho"], _chuva.button_pressed)
	var nomes: Array[String] = []
	for id: String in r["caminho"]:
		if not id.begins_with("passarela"):
			nomes.append(rotas.locais[id]["nome"])
	_info.text = "%s\nTempo: %d min  ·  ao sol: %d min\nÁgua perdida: −%.1f  ·  bebedouros: %d\nCaminho: %s" % [
		"Rota saudável (passarelas cobertas)" if _saudavel.button_pressed else "Rota rápida",
		int(round(r["minutos"])), int(round(r["no_sol"])), r["agua"], r["bebedouros"], " → ".join(nomes)]
	_ir.disabled = false


func _andar() -> void:
	if _desenho.andando or _desenho.caminho.is_empty():
		return
	_ir.disabled = true
	await _desenho.andar()
	Jogo.local_atual = destino
	_desenho.alex = destino
	Som.efeito("notificacao", -6.0)
	_atualizar()


func _label(t: String, tamanho: int, cor: Color) -> Label:
	var l: Label = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


# ================================================================ desenho do mapa

class DesenhoMapa extends Control:
	signal clicou(id: String)
	signal chegou

	var rotas: Rotas
	var caminho: Array = []
	var chovendo: bool = false
	var alex: String = "parada"
	var andando: bool = false
	var _t: float = 0.0
	var _pos_alex: Vector2 = Vector2.ZERO
	var _arvores: PackedVector2Array = PackedVector2Array()
	var _retrato: Texture2D = load("res://assets/personagens/retratos/alex_neutro.png") as Texture2D
	var _gotas: PackedVector2Array = PackedVector2Array()

	func _ready() -> void:
		clip_contents = true
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 2026
		while _arvores.size() < 70:
			var p: Vector2 = Vector2(rng.randf_range(10, size.x - 10), rng.randf_range(10, size.y - 10))
			var longe: bool = true
			for id: String in rotas.locais:
				if p.distance_to(ponto(id)) < 85:
					longe = false
			for a: Dictionary in rotas.arestas:
				if Geometry2D.get_closest_point_to_segment(p, ponto(a["de"]), ponto(a["para"])).distance_to(p) < 22:
					longe = false
			if longe:
				_arvores.append(p)
		for i: int in range(120):
			_gotas.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))

	## Posição do local na tela (os dados estão num mapa 800 x 460).
	func ponto(id: String) -> Vector2:
		var p: Vector2 = rotas.locais[id]["pos"]
		return Vector2(40 + p.x * 1.0, 80 + p.y * 1.3)

	func mostrar(c: Array, chuva: bool) -> void:
		caminho = c
		chovendo = chuva

	func andar() -> void:
		andando = true
		var tw: Tween = create_tween()
		_pos_alex = ponto(caminho[0])
		for i: int in range(1, caminho.size()):
			var dur: float = ponto(caminho[i - 1]).distance_to(ponto(caminho[i])) / 220.0
			tw.tween_property(self, "_pos_alex", ponto(caminho[i]), dur)
		await tw.finished
		andando = false

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var melhor: String = ""
			var dist: float = 60.0
			for id: String in rotas.locais:
				var d: float = mb.position.distance_to(ponto(id) - Vector2(0, 30))
				if d < dist:
					dist = d
					melhor = id
			if melhor != "":
				clicou.emit(melhor)

	func _draw() -> void:
		var f: Font = ThemeDB.fallback_font
		var grama: Color = Color("#4f8a4a") if not chovendo else Color("#3d6a48")
		draw_rect(Rect2(Vector2.ZERO, size), grama)
		for a: Vector2 in _arvores:
			draw_circle(a + Vector2(3, 4), 15, Color(0, 0, 0, 0.18))
			draw_circle(a, 15, Color("#3e7a3a"))
			draw_circle(a + Vector2(-4, -4), 9, Color("#5b9a4f"))
		# caminhos: passarelas cobertas (largas, com telhado azul) e caminhos no sol (areia)
		for a: Dictionary in rotas.arestas:
			var p1: Vector2 = ponto(a["de"])
			var p2: Vector2 = ponto(a["para"])
			if a["coberto"]:
				draw_line(p1, p2, Color("#2f4f7a"), 18.0, true)
				draw_line(p1, p2, Color("#9cc3e6"), 12.0, true)
			else:
				draw_line(p1, p2, Color("#c9b48a"), 11.0, true)
				draw_line(p1, p2, Color("#e3d1a6"), 7.0, true)
		# rota escolhida: setas laranja andando
		if caminho.size() >= 2:
			for i: int in range(caminho.size() - 1):
				var p1: Vector2 = ponto(caminho[i])
				var p2: Vector2 = ponto(caminho[i + 1])
				var dir: Vector2 = (p2 - p1).normalized()
				var comp: float = p1.distance_to(p2)
				var d: float = fmod(_t * 60.0, 28.0)
				while d < comp:
					var c: Vector2 = p1 + dir * d
					var n: Vector2 = Vector2(-dir.y, dir.x)
					draw_colored_polygon(PackedVector2Array([c + dir * 8, c - dir * 5 + n * 6, c - dir * 5 - n * 6]), Color("#ff9a3c"))
					d += 28.0
		# prédios
		for id: String in rotas.locais:
			var l: Dictionary = rotas.locais[id]
			var p: Vector2 = ponto(id)
			if id.begins_with("passarela"):
				continue
			if l["bebedouro"]:
				draw_circle(p, 11, Color("#0d3b66"))
				draw_circle(p, 8, Color("#4fc3f7"))
				draw_string(f, p + Vector2(-40, 26), "bebedouro", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color("#e8f6ff"))
				continue
			var cor: Color = COR_PREDIO.get(id, Color("#8a94b8"))
			if id == "praca":
				draw_circle(p + Vector2(0, -28), 40, Color("#d9cfb4"))
				draw_circle(p + Vector2(0, -28), 16, Color("#4fc3f7"))
				draw_circle(p + Vector2(0, -28), 6, Color("#e8f6ff"))
			elif id in ["parada", "entrada"]:
				draw_rect(Rect2(p + Vector2(-28, -30), Vector2(56, 20)), cor.darkened(0.2))
				draw_rect(Rect2(p + Vector2(-32, -36), Vector2(64, 8)), cor.lightened(0.2))
			else:
				var r: Rect2 = Rect2(p + Vector2(-58, -70), Vector2(116, 62))
				draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.25))
				draw_rect(r, cor.darkened(0.15))
				draw_rect(Rect2(r.position, Vector2(r.size.x, 14)), cor.lightened(0.15))
				for jx: int in range(4):   # janelas
					draw_rect(Rect2(r.position + Vector2(12 + jx * 25, 26), Vector2(14, 10)), Color(1, 1, 1, 0.55))
			var largura: float = f.get_string_size(l["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14
			var etiqueta: Rect2 = Rect2(p + Vector2(-largura / 2, 6), Vector2(largura, 20))
			draw_rect(etiqueta, Color(0.08, 0.1, 0.2, 0.85))
			draw_string(f, etiqueta.position + Vector2(7, 15), l["nome"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		# destino
		if caminho.size() >= 2:
			var fim: Vector2 = ponto(caminho[-1]) + Vector2(0, -80 + sin(_t * 4) * 4)
			draw_colored_polygon(PackedVector2Array([fim, fim + Vector2(-10, -16), fim + Vector2(10, -16)]), Color("#ff9a3c"))
		# personagem
		var pa: Vector2 = _pos_alex if andando else ponto(alex)
		draw_circle(pa + Vector2(0, -2), 24, Color.WHITE)
		draw_texture_rect(_retrato, Rect2(pa + Vector2(-22, -26), Vector2(44, 44)), false)
		# chuva
		if chovendo:
			for g: Vector2 in _gotas:
				var y: float = fmod(g.y + _t * 400.0, size.y)
				draw_line(Vector2(g.x, y), Vector2(g.x - 4, y + 12), Color(0.8, 0.9, 1, 0.5), 1.5)
		# legenda
		draw_rect(Rect2(10, size.y - 34, 520, 26), Color(0.08, 0.1, 0.2, 0.8))
		draw_line(Vector2(20, size.y - 21), Vector2(44, size.y - 21), Color("#9cc3e6"), 8)
		draw_string(f, Vector2(50, size.y - 16), "passarela coberta", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		draw_line(Vector2(170, size.y - 21), Vector2(194, size.y - 21), Color("#e3d1a6"), 6)
		draw_string(f, Vector2(200, size.y - 16), "caminho no sol", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		draw_circle(Vector2(312, size.y - 21), 6, Color("#4fc3f7"))
		draw_string(f, Vector2(324, size.y - 16), "bebedouro  ·  clique num prédio", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
