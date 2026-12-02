class_name GrafoOverlay
extends Minijogo
## Overlays do grafo social:
##   modo "grupo"   (#45): "Grupo de estudo" — quem está ligado a você por amizades >= 0,5 (BFS)
##   modo "estresse"(#47): "O estresse se espalha" — difusão do estresse no grafo
## Clique para continuar.

var modo: String = "grupo"
const POS: Dictionary = {"voce": Vector2(640, 350), "bia": Vector2(470, 250), "rafa": Vector2(820, 245),
	"tiago": Vector2(560, 500), "iara": Vector2(780, 500)}
const NOMES: Dictionary = {"voce": "Você", "bia": "Bia", "rafa": "Rafa", "tiago": "Tiago", "iara": "Iara"}
const CORES: Dictionary = {"voce": Color("#457b9d"), "bia": Color("#e9a23b"), "rafa": Color("#2a9d8f"),
	"tiago": Color("#8a8f9c"), "iara": Color("#9a8bd8")}


func montar() -> void:
	var t: Label = label("Grupo de estudo" if modo == "grupo" else "O estresse se espalha", 26, TEXTO)
	no_centro(t, 70, 900)
	var s: Label = label("O grupo é quem está ligado a você por amizades ≥ 0,5 (busca em largura)" if modo == "grupo"
		else "A cada hora, cada pessoa se aproxima do estresse dos amigos (difusão no grafo)", 14, SUAVE)
	no_centro(s, 110, 900)
	var d: Desenho = Desenho.new()
	d.modo = modo
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(d)
	if modo == "estresse":
		var f: Label = label("estresse_i ← estresse_i + α · Σ peso_ij · (estresse_j − estresse_i)", 14, TEXTO)
		no_centro(f, 620, 900)
	var c: Label = label("clique para continuar", 12, SUAVE)
	no_centro(c, 670, 900)


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed:
		fechar({})


class Desenho extends Control:
	var modo: String = "grupo"

	func _draw() -> void:
		var f: Font = ThemeDB.fallback_font
		var arestas: Dictionary = Jogo.arestas_sociais()
		var grupo: Array[String] = Jogo.grupo_de_estudo()
		var est: Dictionary = Jogo.estresse_npc.duplicate()
		est["voce"] = float(Jogo.status["estresse"])
		if modo == "grupo":
			# área do grupo (componente conexa acima do limiar)
			for m: String in grupo:
				draw_circle(GrafoOverlay.POS[m], 70, Color(0.16, 0.6, 0.56, 0.12))
		for k: String in arestas:
			var p: PackedStringArray = k.split("|")
			var a: Vector2 = GrafoOverlay.POS[p[0]]
			var b: Vector2 = GrafoOverlay.POS[p[1]]
			var w: float = float(arestas[k])
			var forte: bool = w >= GrafoSocial.LIMIAR
			if forte:
				draw_line(a, b, Color(1, 1, 1, 0.75), 3.0, true)
			else:
				_tracejada(a, b)
			if modo == "estresse" and absf(float(est[p[0]]) - float(est[p[1]])) > 8.0:
				# seta do mais estressado para o menos
				var de: Vector2 = a if float(est[p[0]]) > float(est[p[1]]) else b
				var para: Vector2 = b if de == a else a
				var meio: Vector2 = de.lerp(para, 0.55)
				var dir: Vector2 = (para - de).normalized()
				draw_colored_polygon(PackedVector2Array([meio + dir * 10, meio - dir * 6 + dir.orthogonal() * 7, meio - dir * 6 - dir.orthogonal() * 7]), Color("#ff8a5c"))
			if modo == "grupo":
				var m2: Vector2 = (a + b) / 2.0
				draw_rect(Rect2(m2 - Vector2(18, 10), Vector2(36, 20)), Color("#1c2340"))
				draw_string(f, m2 + Vector2(-18, 5), ("%.1f" % w).replace(".", ","), HORIZONTAL_ALIGNMENT_CENTER, 36, 12, Color.WHITE)
		for id: String in GrafoOverlay.POS:
			var p2: Vector2 = GrafoOverlay.POS[id]
			var cor: Color = GrafoOverlay.CORES[id]
			var texto: String = GrafoOverlay.NOMES[id]
			if modo == "estresse":
				var e: float = float(est[id])
				cor = Color("#f4a261").lerp(Color("#c0392b"), clampf((e - 30.0) / 60.0, 0.0, 1.0))
				texto = "%s %d" % [GrafoOverlay.NOMES[id], int(e)]
				draw_circle(p2, 44, Color(cor, 0.25))
			elif not grupo.has(id):
				cor = cor.darkened(0.5)
			draw_circle(p2, 34, cor)
			draw_arc(p2, 34, 0, TAU, 32, Color.WHITE, 2.0, true)
			draw_string(f, p2 + Vector2(-34, 5), texto, HORIZONTAL_ALIGNMENT_CENTER, 68, 13, Color.WHITE)
		if modo == "grupo":
			draw_string(f, Vector2(340, 600), "aresta tracejada = amizade abaixo do limiar (fora do grupo)", HORIZONTAL_ALIGNMENT_CENTER, 600, 12, Color("#aab3e0"))

	func _tracejada(a: Vector2, b: Vector2) -> void:
		var n: int = int(a.distance_to(b) / 12.0)
		for i: int in range(0, n, 2):
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), Color(1, 1, 1, 0.35), 2.0)
