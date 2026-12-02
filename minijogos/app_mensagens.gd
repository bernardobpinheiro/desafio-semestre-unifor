class_name AppMensagens
extends Minijogo
## App Mensagens (quadros #38 e #44): as conversas que já chegaram no celular,
## em balões, separadas por dia.


func montar() -> void:
	var lista: VBoxContainer = celular("Mensagens")
	if Jogo.mensagens.is_empty():
		lista.add_child(label("Nenhuma mensagem ainda.", 15, SUAVE))
		return
	var dia_atual: int = -1
	for m: Dictionary in Jogo.mensagens:
		if int(m.get("dia", 0)) != dia_atual:
			dia_atual = int(m.get("dia", 0))
			lista.add_child(label("Dia %d" % dia_atual, 11, SUAVE))
		var minha: bool = bool(m.get("minha", false))
		var linha: HBoxContainer = HBoxContainer.new()
		linha.alignment = BoxContainer.ALIGNMENT_END if minha else BoxContainer.ALIGNMENT_BEGIN
		lista.add_child(linha)
		var bolha: PanelContainer = PanelContainer.new()
		bolha.add_theme_stylebox_override("panel", UIStyle.box(TEAL if minha else Color("#2b3358"), 12, 10))
		var v: VBoxContainer = VBoxContainer.new()
		bolha.add_child(v)
		if not minha:
			v.add_child(label(str(m["de"]), 11, LARANJA, false))
		var t: Label = label(str(m["texto"]), 14, TEXTO, false)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD
		t.custom_minimum_size = Vector2(240, 0)
		v.add_child(t)
		linha.add_child(bolha)
