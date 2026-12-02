class_name AppTarefas
extends Minijogo
## App Tarefas (cena 32): tarefas com prazo ordenadas pelo heap
## (prazo mais perto e maior peso primeiro). A barra mostra a pressão do prazo.

const CORES_DISC: Dictionary = {"calculo": Color("#e76f51"), "logica": Color("#2a9d8f"), "intro": Color("#4fa3d9"), "discreta": Color("#a58fd6")}


func montar() -> void:
	var lista: VBoxContainer = celular("Tarefas")
	lista.add_child(label("Ordenadas por prioridade (heap)", 12, SUAVE, false))
	var abertas: Array = Jogo.tarefas_abertas()
	if abertas.is_empty():
		lista.add_child(label("Nenhuma tarefa com prazo agora.", 15, SUAVE))
	var p: int = 1
	for t: Dictionary in abertas:
		var e: Dictionary = Jogo.tarefas[t["id"]]
		var v: VBoxContainer = cartao(CORES_DISC.get(t["disciplina"], TEAL))
		lista.add_child(v.get_parent())
		var h: HBoxContainer = HBoxContainer.new()
		v.add_child(h)
		var n: Label = label(t["nome"], 15, TEXTO, false)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(label("P%d" % p, 13, LARANJA, false))
		var dias: int = int(t["prazo"]) - Jogo.dia
		var quando: String = "prazo hoje" if dias == 0 else ("prazo amanhã" if dias == 1 else "prazo em %d dias" % dias)
		var peso: String = "%d%%" % int(round(float(t["peso"]) * 100)) if float(t["peso"]) > 0 else "sem nota"
		v.add_child(label("%s · %s · %d%% feita" % [quando, peso, int(float(e["progresso"]) * 100)], 12, SUAVE, false))
		var pr: float = Jogo.pressao(t)
		v.add_child(barra(pr, CORAL.lerp(Color("#f6c445"), 1.0 - pr), 330))
		p += 1
	var entregues: Array = Jogo.tarefas_info.filter(func(t: Dictionary) -> bool: return Jogo.tarefas[t["id"]]["entregue"])
	if not entregues.is_empty():
		lista.add_child(label("Entregues", 13, SUAVE, false))
		for t: Dictionary in entregues:
			var nota: float = float(Jogo.tarefas[t["id"]]["nota"])
			lista.add_child(label("✓ %s · nota %s" % [t["nome"], ("%.1f" % nota).replace(".", ",")], 13, VERDE if nota > 0 else CORAL, false))
	lista.add_child(label("Tarefas com prazo mais perto ficam no topo. Prazo perto aumenta o estresse.", 12, SUAVE, false))
	(lista.get_child(lista.get_child_count() - 1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD
