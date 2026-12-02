class_name AppSaude
extends Minijogo
## App Saúde (quadro #16): os 5 status, o rendimento de estudo agora e o que puxa
## ele para baixo, e a curva de Yerkes-Dodson com o ponto "você".


func montar() -> void:
	var lista: VBoxContainer = celular("Saúde")
	for k: String in Jogo.STATUS_NOMES:
		var h: HBoxContainer = HBoxContainer.new()
		lista.add_child(h)
		var n: Label = label(Hud.NOMES[k], 13, TEXTO, false)
		n.custom_minimum_size = Vector2(90, 0)
		h.add_child(n)
		var b: ProgressBar = barra(float(Jogo.status[k]) / 100.0, Hud.CORES[k], 200)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		h.add_child(label("  %d" % int(Jogo.status[k]), 13, TEXTO, false))

	var r: float = Jogo.rendimento_estudo()
	var titulo: Label = label("Rendimento de estudo agora: %d%%" % int(round(r * 100)), 17, VERDE if r >= 0.8 else (LARANJA if r >= 0.6 else CORAL), false)
	lista.add_child(titulo)
	var curva: CurvaYD = CurvaYD.new()
	curva.custom_minimum_size = Vector2(360, 150)
	curva.estresse = float(Jogo.status["estresse"])
	lista.add_child(curva)
	lista.add_child(label("O que puxa para baixo:", 12, SUAVE, false))
	var algum: bool = false
	for par: Array in Jogo.fatores_rendimento():
		if float(par[1]) < 0.995:
			algum = true
			lista.add_child(label("• %s: ×%s" % [par[0], ("%.2f" % float(par[1])).replace(".", ",")], 13, LARANJA, false))
	if not algum:
		lista.add_child(label("Nada! Você está no seu melhor.", 13, VERDE, false))
	var dica: Label = label("Estresse no meio (perto de 45) rende mais. Sono, comida e água abaixo de 50 também atrapalham.", 11, SUAVE, false)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	dica.custom_minimum_size = Vector2(360, 0)
	lista.add_child(dica)


class CurvaYD extends Control:
	var estresse: float = 50.0

	func _ponto(e: float) -> Vector2:
		return Vector2(10 + e / 100.0 * (size.x - 20), 10 + (1.0 - Aprendizado.rendimento(e)) * (size.y - 30))

	func _draw() -> void:
		var f: Font = ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color("#182040"))
		var pts: PackedVector2Array = PackedVector2Array()
		for e: int in range(101):
			pts.append(_ponto(e))
		draw_polyline(pts, Color("#2a9d8f"), 3.0, true)
		var p: Vector2 = _ponto(estresse)
		draw_circle(p, 7, Color("#f0a15c"))
		draw_string(f, p + Vector2(10, -6), "você", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		draw_string(f, Vector2(10, size.y - 4), "estresse →", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#aab3e0"))
