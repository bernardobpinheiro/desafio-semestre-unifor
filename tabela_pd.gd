## Quadro #20: a tabela dp[i][c] da mochila. Cada linha é um item, cada coluna uma capacidade.
## As células com borda laranja mostram a reconstrução (os itens levados).
## Passar o mouse mostra a recorrência com os números daquela célula.
class_name TabelaPDBalanco
extends Control

var dono: Node
var dados: Dictionary = {}
var _hover: Vector2i = Vector2i(-1, -1)
var _caminho: Dictionary = {}
var _voltar: Button
const ESQ: float = 230.0
const TOPO: float = 52.0

func _ready() -> void:
	_voltar = Button.new()
	_voltar.text = "Voltar ao resumo"
	_voltar.position = Vector2(0, 0)
	_voltar.size = Vector2(size.x, 30)
	_voltar.add_theme_font_size_override("font_size", 13)
	UIStyle.style_button(_voltar, Color("#2a9d8f"), Color("#34b8a8"))
	_voltar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_voltar.pressed.connect(func() -> void: dono.voltar_ao_resumo())
	add_child(_voltar)
	# células da reconstrução
	var dp: Array = dados["tabela"]
	var n: int = dp.size() - 1
	var c: int = dp[0].size() - 1
	for i: int in range(n, 0, -1):
		_caminho[Vector2i(i, c)] = true
		if dp[i][c] != dp[i - 1][c]:
			c -= int(dados["itens"][i - 1]["blocos"])
	_caminho[Vector2i(0, c)] = true
	mouse_filter = Control.MOUSE_FILTER_STOP

func _celula() -> Vector2:
	var dp: Array = dados["tabela"]
	return Vector2((size.x - ESQ) / float(dp[0].size()), (size.y - TOPO - 50.0) / float(dp.size()))

func _gui_input(event: InputEvent) -> void:
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null:
		var t: Vector2 = _celula()
		var p: Vector2 = mm.position - Vector2(ESQ, TOPO)
		var h: Vector2i = Vector2i(int(p.y / t.y), int(p.x / t.x))
		var dp: Array = dados["tabela"]
		if p.x < 0 or p.y < 0 or h.x >= dp.size() or h.y >= dp[0].size():
			h = Vector2i(-1, -1)
		if h != _hover:
			_hover = h
			queue_redraw()
			if h.x >= 0:
				Som.efeito("ui_hover", -14.0)

func _draw() -> void:
	var f: Font = ThemeDB.fallback_font
	var dp: Array = dados["tabela"]
	var itens: Array = dados["itens"]
	var t: Vector2 = _celula()
	var maximo: float = maxf(float(dados["valor"]), 0.1)
	var levados: Array = dados["escolhidas"]
	for c: int in range(dp[0].size()):
		if c % 4 == 0:
			draw_string(f, Vector2(ESQ + c * t.x, TOPO - 6), str(c), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#aab3e0"))
	for i: int in range(dp.size()):
		var nome: String = "0 (nenhum item)" if i == 0 else "%d. %s" % [i, itens[i - 1]["nome"]]
		var cor_nome: Color = Color("#f0a15c") if i > 0 and levados.has(i - 1) else Color("#aab3e0")
		draw_string(f, Vector2(0, TOPO + i * t.y + t.y * 0.75), nome, HORIZONTAL_ALIGNMENT_LEFT, ESQ - 8, 10, cor_nome)
		for c: int in range(dp[0].size()):
			var r: Rect2 = Rect2(ESQ + c * t.x, TOPO + i * t.y, t.x - 1, t.y - 1)
			var v: float = float(dp[i][c]) / maximo
			draw_rect(r, Color("#1b2a3a").lerp(Color("#2ec4b6"), v))
			if _caminho.has(Vector2i(i, c)):
				draw_rect(r, Color("#f0a15c"), false, 2.0)
			if _hover == Vector2i(i, c):
				draw_rect(r, Color.WHITE, false, 2.0)
	var linha: String = "dp[i][c] = max( dp[i−1][c] ,  dp[i−1][c − blocos_i] + valor_i )   ·   laranja = reconstrução (itens levados)"
	if _hover.x > 0:
		var i2: int = _hover.x
		var c2: int = _hover.y
		var it: Dictionary = itens[i2 - 1]
		var sem: float = float(dp[i2 - 1][c2])
		var b: int = int(it["blocos"])
		if b <= c2:
			linha = "dp[%d][%d] = max( dp[%d][%d] = %s ,  dp[%d][%d] + %s = %s ) = %s" % [i2, c2, i2 - 1, c2, _n(sem), i2 - 1, c2 - b,
				_n(it["valor"]), _n(float(dp[i2 - 1][c2 - b]) + float(it["valor"])), _n(dp[i2][c2])]
		else:
			linha = "dp[%d][%d] = dp[%d][%d] = %s   (o item %d tem %d blocos e não cabe em %d)" % [i2, c2, i2 - 1, c2, _n(sem), i2, b, c2]
	draw_string(f, Vector2(0, size.y - 18), linha, HORIZONTAL_ALIGNMENT_LEFT, size.x, 12, Color("#e8ecff"))

func _n(x: Variant) -> String:
	return ("%.1f" % float(x)).replace(".", ",")
