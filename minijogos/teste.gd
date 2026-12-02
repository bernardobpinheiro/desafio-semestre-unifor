extends Control
## Abre um minijogo ou app sozinho (menu "Testar telas" da tela inicial).
## Para os apps, simula um semestre já andando (dia 9 ou 12) com alguns tópicos estudados.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var qual: String = str(Jogo.variaveis.get("teste_minijogo", "flashcards"))
	if qual in ["tarefas", "revisao", "flashcards"]:
		_semestre_de_exemplo(9 if qual == "tarefas" else 12)
	var m: Minijogo
	match qual:
		"flashcards": m = Flashcards.new()
		"pomodoro":
			m = Pomodoro.new()
			(m as Pomodoro).materia = "Estudar: Funções"
		"anotacoes": m = Anotacoes.new()
		"mapa_mental": m = MapaMental.new()
		"respiracao":
			Jogo.status["estresse"] = 94.0
			m = Respiracao.new()
		"tarefas": m = AppTarefas.new()
		_: m = AppRevisao.new()
	add_child(m)
	var r: Dictionary = await m.terminou
	print("Resultado do minijogo: ", r)
	get_tree().change_scene_to_file("res://tela_inicial.tscn")


## Estado de exemplo: alguns tópicos estudados há dias e tarefas em andamento.
func _semestre_de_exemplo(d: int) -> void:
	Jogo.novo_jogo()
	var estudos: Dictionary = {"calc_funcoes": 0.7, "calc_graficos": 0.5, "calc_limites": 0.55, "log_algoritmos": 0.8,
		"log_variaveis": 0.6, "log_condicionais": 0.45, "int_historia": 0.6, "dis_conjuntos": 0.5}
	for t: String in estudos:
		Jogo.pico_topico[t] = estudos[t]
		Jogo.dominio_topico[t] = estudos[t]
	Jogo.dia = 1
	var estab: Dictionary = {"calc_funcoes": 3.0, "calc_graficos": 5.0, "calc_limites": 9.0, "log_algoritmos": 25.0,
		"log_variaveis": 6.0, "log_condicionais": 14.0, "int_historia": 40.0, "dis_conjuntos": 10.0}
	for t: String in estab:
		Jogo.estabilidade[t] = estab[t]
	for k: int in range(d - 1):   # as noites passam: a curva do esquecimento age
		for t: String in Jogo.topicos:
			var base: float = float(Jogo.pico_topico[t]) * float(Jogo.consolidado[t])
			Jogo.dominio_topico[t] = base + Aprendizado.dominio_efetivo(maxf(float(Jogo.dominio_topico[t]) - base, 0.0), 1.0, float(Jogo.estabilidade[t]))
		Jogo.dia += 1
	Jogo._recalcular_dominio()
	Jogo.tarefas["lista1_calc"]["progresso"] = 0.25
	Jogo.tarefas["trabalho_intro"]["progresso"] = 0.1
