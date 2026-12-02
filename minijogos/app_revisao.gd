class_name AppRevisao
extends Minijogo
## App Revisão (cena 34): quanto de cada tópico ainda está na memória e quando revisar.
## Memória estimada = e^(−t/S) (curva do esquecimento). Coral = perto de esquecer.


func montar() -> void:
	var lista: VBoxContainer = celular("Revisão")
	lista.add_child(label("Memória estimada hoje: R = e^(−t/S)", 12, SUAVE, false))
	var estudados: Array = Jogo.topicos.keys().filter(func(t: String) -> bool: return float(Jogo.pico_topico[t]) > 0.0)
	estudados.sort_custom(func(a: String, b: String) -> bool: return Jogo.memoria(a) < Jogo.memoria(b))
	if estudados.is_empty():
		lista.add_child(label("Você ainda não estudou nenhum tópico.", 15, SUAVE))
	for t: String in estudados:
		var m: float = Jogo.memoria(t)
		var cor: Color = CORAL if m < 0.6 else (LARANJA if m < 0.8 else VERDE)
		var v: VBoxContainer = cartao(cor)
		lista.add_child(v.get_parent())
		var h: HBoxContainer = HBoxContainer.new()
		v.add_child(h)
		var n: Label = label("%s · %s" % [Jogo.topicos[t]["nome"], Jogo.NOMES_CURTOS[Jogo.topicos[t]["disciplina"]]], 14, TEXTO, false)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(label("%d%%" % int(round(m * 100)), 15, cor, false))
		v.add_child(barra(m, cor, 330))
		# dias até a memória cair para 60%: e^(−d/S) = 0,6 / m
		var dias: int = 0 if m <= 0.6 else int(floor(float(Jogo.estabilidade[t]) * log(m / 0.6)))
		v.add_child(label("revisar hoje" if dias <= 0 else "em %d dia(s)" % dias, 12, CORAL if dias <= 0 else SUAVE, false))
