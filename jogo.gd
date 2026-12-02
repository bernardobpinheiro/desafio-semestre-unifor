extends Node
## Autoload "Jogo": estado da partida, regras do dia e salvamento (user://save.json).
##
## O dia funciona assim:
##   07:00  o jogador monta a agenda (agenda.tscn) com as atividades de data/atividades.json
##   07:00 a 23:00  o dia passa de 30 em 30 min (passar_bloco): cada bloco muda os status
##   23:00  fim do dia (progresso_dia.tscn): status, eficiência (mochila) e escolha do sono
##   dormir() prepara a manhã seguinte e salva

const ARQUIVO: String = "user://save.json"
const ATIVIDADES_JSON: String = "res://data/atividades.json"
const TAREFAS_JSON: String = "res://data/tarefas.json"
const STATUS_NOMES: Array[String] = ["sono", "nutricao", "hidratacao", "energia", "estresse"]
const DISCIPLINAS: Array[String] = ["calculo", "logica", "intro", "discreta"]
const NOMES_DISCIPLINAS: Dictionary = {"calculo": "Cálculo I", "logica": "Lógica de Programação",
	"intro": "Introdução à Computação", "discreta": "Matemática Discreta"}
const NOMES_CURTOS: Dictionary = {"calculo": "Cálculo", "logica": "Lógica", "intro": "Introdução", "discreta": "Discreta"}

## Quantos dias tem o semestre. PROVISÓRIO: trocar depois da conversa com o professor.
## Depois do último dia, o jogo vai para o Boletim.
const DIAS_DO_SEMESTRE: int = 42
const DIAS_DA_SEMANA: Array[String] = ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"]

## O dia vai das 07:00 às 23:00 em blocos de 30 min = 32 blocos.
const HORA_INICIO: int = 7
const BLOCOS_DO_DIA: int = 32

## Quanto cada status muda sozinho a cada bloco acordado (cansa, dá fome, dá sede).
const DESGASTE_POR_BLOCO: Dictionary = {"sono": -1.4, "nutricao": -1.6, "hidratacao": -1.7, "energia": -1.1, "estresse": 0.25}

var dia: int = 1
var capitulo: int = 0
var variaveis: Dictionary = {}
var status: Dictionary = {}          # 0 a 100, como estão agora
var status_manha: Dictionary = {}    # como estavam às 07:00 (para mostrar a diferença)
var dinheiro: float = 300.0
var humor: int = 0                   # índice em Humor.ESTADOS (0 = Bem)
var dominio: Dictionary = {}         # disciplina -> 0 a 1 (média dos tópicos dela)
var topicos: Dictionary = {}         # id do tópico -> {nome, disciplina, requer}  (data/topicos.json)
var ordem_topicos: Dictionary = {}   # disciplina -> [ids na ordem topológica]
var dominio_topico: Dictionary = {}  # tópico -> 0 a 1 (já com o esquecimento)
var pico_topico: Dictionary = {}     # tópico -> maior domínio desde a última revisão
var estabilidade: Dictionary = {}    # tópico -> dias (curva do esquecimento; revisar aumenta)
var consolidado: Dictionary = {}     # tópico -> parte do pico que não se esquece mais (0 a 0,9)
var tarefas_info: Array = []         # data/tarefas.json
var tarefas: Dictionary = {}         # tarefa -> {progresso 0..1, entregue, nota}
var cartas: Dictionary = {}          # flashcard -> {intervalo, proxima}
var bonus_mapa: Dictionary = {}      # disciplina -> dia em que fez o mapa mental (+15% no dia)
var avisos: Array[String] = []       # notificações para mostrar (tarefas novas, entregas, prazos)
var cenas_vistas: Array = []         # ids das cenas da história que já tocaram
var capitulos_vistos: Array = []     # cartelas de capítulo já mostradas
var sono_escolhido: int = -1         # a cena "última noite" já decide quanto dormir
var cena48_na_historia: bool = false # a Cena 48 do Marcelo aberta pelo jogo (não pelo teste)
var rota_saudavel: bool = false      # tecla R: rota rápida (sol) ou saudável (sombra)
var bloco_atual: int = 0              # relógio do dia (para o celular mostrar a hora)
var dia_rodando: bool = false         # o dia está passando no campus (o celular fica à direita)
var mensagens: Array = []            # app Mensagens: [{de, texto, minha, dia, hora}]
var _rotas: Rotas

var catalogo: Array = []             # atividades possíveis (data/atividades.json)
var aulas_fixas: Array = []          # [{inicio: bloco, blocos}]
var agenda: Array = []               # agenda do dia: [{id, inicio (bloco)}]

# resultado do dia (usado na tela de fim do dia)
var atividades: Array = []           # [{hora, nome, feita, detalhe}]
var pontos_agenda: float = 0.0       # valor da agenda do jogador
var pontos_otimo: float = 0.0        # valor da melhor agenda (mochila)
var melhor_agenda: Array[String] = []  # nomes das atividades da melhor agenda
var _ganhos_dia: Dictionary = {}     # tópico -> domínio ganho hoje
var fracao_realizada: Dictionary = {} # início do bloco -> quanto da atividade rendeu (0 a 1)
var balanco_itens: Array = []        # Balanço (#13): [{hora, nome, fracao, valor, maximo}]
var bebedouros_hoje: int = 0
var eficiencias: Array = []          # eficiência de cada dia (boletim: eficiência média)
var saude_dias: Array = []           # saúde de cada noite (boletim: saúde média)
var noites_viradas: int = 0
var noites_de_8h: int = 0
var conquistas: Array = []           # ids das conquistas ganhas
var conquistas_hoje: Array = []      # ganhas hoje (aparecem no Balanço)
var amizade: Dictionary = {}         # grafo social: "a|b" -> peso (as arestas com "voce" mudam com as escolhas)
var estresse_npc: Dictionary = {}    # estresse dos colegas (difusão no grafo social)
var notas: Dictionary = {}           # disciplina -> nota da prova (0 a 10)
var local_atual: String = "parada"   # onde o personagem está no mapa
var final_id: String = ""            # final escolhido no boletim
var voltar_do_mapa: String = "res://tela_inicial.tscn"   # para onde o botão Voltar do mapa leva

# fila de cenas da história (tocadas pela tela historia.tscn)
var fila_cenas: Array = []
var legenda_cenas: String = ""
var depois_das_cenas: String = "res://agenda.tscn"


func _ready() -> void:
	_carregar_catalogo()
	_carregar_topicos()
	var t: Variant = JSON.parse_string(FileAccess.get_file_as_string(TAREFAS_JSON))
	tarefas_info = (t as Dictionary)["tarefas"] if typeof(t) == TYPE_DICTIONARY else []
	novo_jogo()


func _carregar_topicos() -> void:
	var dados: Dictionary = OrdemTopologica.carregar()
	for d: Dictionary in dados.get("disciplinas", []):
		for t: Dictionary in d["topicos"]:
			topicos[t["id"]] = {"nome": t["nome"], "disciplina": d["id"], "requer": t["requer"]}
		ordem_topicos[d["id"]] = OrdemTopologica.ordenar(d["topicos"])


func novo_jogo() -> void:
	dia = 1
	capitulo = 0
	variaveis = {"nome": "Alex", "tratamento": "ele", "cabelo": "short", "pele": "#c98b5e", "cor_roupa": "#e8edf5", "amizade_bia": 0.5, "grupo_de_estudo": false,
		"bia_ficou": true, "tiago_ajudado": false, "horas_sono": 8}
	status = {"sono": 85.0, "nutricao": 70.0, "hidratacao": 75.0, "energia": 80.0, "estresse": 35.0}
	status_manha = status.duplicate()
	dinheiro = 150.0
	humor = Humor.BEM
	Som.humor(humor)
	for t: String in topicos:
		dominio_topico[t] = 0.0
		pico_topico[t] = 0.0
		estabilidade[t] = 8.0     # dias: sem revisão, a memória cai ~12% por noite
		consolidado[t] = 0.35     # o que fica na memória de longo prazo
	_recalcular_dominio()
	tarefas = {}
	for t: Dictionary in tarefas_info:
		tarefas[t["id"]] = {"progresso": 0.0, "entregue": false, "nota": -1.0}
	cartas = {}
	bonus_mapa = {}
	avisos = []
	cenas_vistas = []
	capitulos_vistos = []
	sono_escolhido = -1
	rota_saudavel = false
	mensagens = []
	agenda = []
	notas = {}
	local_atual = "parada"
	final_id = ""
	atividades = []
	pontos_agenda = 0.0
	pontos_otimo = 0.0
	melhor_agenda.clear()
	eficiencias = []
	saude_dias = []
	noites_viradas = 0
	noites_de_8h = 0
	conquistas = []
	conquistas_hoje = []
	amizade = {"bia|voce": 0.5, "rafa|voce": 0.5, "tiago|voce": 0.3, "iara|voce": 0.2,
		"bia|rafa": 0.5, "bia|tiago": 0.5, "rafa|tiago": 0.3, "bia|iara": 0.4}
	estresse_npc = {"bia": 40.0, "rafa": 40.0, "tiago": 60.0, "iara": 45.0}


# ================================================================ grafo social (#45, #47)

## Arestas com o peso atual (a amizade com a Bia vem das escolhas: variaveis.amizade_bia).
func arestas_sociais() -> Dictionary:
	var a: Dictionary = amizade.duplicate()
	a["bia|voce"] = clampf(float(variaveis.get("amizade_bia", 0.5)), 0.0, 1.0)
	if bool(variaveis.get("tiago_ajudado", false)):
		a["tiago|voce"] = maxf(float(a["tiago|voce"]), 0.6)
	return a


func grupo_de_estudo() -> Array[String]:
	return GrafoSocial.grupo(arestas_sociais())


## Uma noite passa: no capítulo 3 o estresse da Bia e do Tiago sobe e se espalha pelo grafo.
func _noite_social() -> void:
	if capitulo_do_dia() < 3:
		return
	if not bool(variaveis.get("bia_foi_ao_nami", false)):
		estresse_npc["bia"] = minf(float(estresse_npc["bia"]) + 3.5, 100.0)
	estresse_npc["tiago"] = minf(float(estresse_npc["tiago"]) + (0.0 if bool(variaveis.get("tiago_ajudado", false)) else 3.5), 100.0)
	var todos: Dictionary = estresse_npc.duplicate()
	todos["voce"] = float(status["estresse"])
	var novo: Dictionary = GrafoSocial.difundir(arestas_sociais(), todos)
	for k: String in estresse_npc:
		estresse_npc[k] = novo[k]
	status["estresse"] = lerpf(float(status["estresse"]), float(novo["voce"]), 0.5)


# ================================================================ catálogo e horários

func _carregar_catalogo() -> void:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(ATIVIDADES_JSON))
	if typeof(dados) != TYPE_DICTIONARY:
		push_error("Não consegui ler " + ATIVIDADES_JSON)
		return
	catalogo = dados["atividades"]
	aulas_fixas = []
	for a: Dictionary in dados["aulas_fixas"]:
		aulas_fixas.append({"inicio": bloco_de(a["inicio"]), "blocos": int(a["blocos"])})


func atividade(id: String) -> Dictionary:
	for a: Dictionary in catalogo:
		if a["id"] == id:
			return a
	return {}


## "14:00" -> 14 (número do bloco a partir das 07:00)
func bloco_de(hora: String) -> int:
	var p: PackedStringArray = hora.split(":")
	return (int(p[0]) - HORA_INICIO) * 2 + int(p[1]) / 30


## 14 -> "14:00"
func hora_de(bloco: int) -> String:
	var minutos: int = HORA_INICIO * 60 + bloco * 30
	return "%02d:%02d" % [minutos / 60, minutos % 60]


## Nome das aulas do dia (alterna as disciplinas).
## Nome das aulas do dia. No capítulo 1 só há Cálculo (08:00) e Lógica (14:00);
## a partir do dia 8 os dias se alternam com Introdução e Discreta.
func nome_aula(indice: int) -> String:
	var pares: Array = [["Cálculo I", "Lógica de Programação"], ["Matemática Discreta", "Introdução à Computação"]]
	var par: int = 0 if dia < 8 else dia % 2
	return "Aula de " + pares[par][indice]


func blocos_livres() -> int:
	var ocupados: int = 0
	for a: Dictionary in aulas_fixas:
		ocupados += int(a["blocos"])
	return BLOCOS_DO_DIA - ocupados


## O que tem num bloco da agenda: {tipo: "aula"/"atividade"/"livre", ...}
func no_bloco(b: int, ag: Array = agenda) -> Dictionary:
	for i: int in range(aulas_fixas.size()):
		var f: Dictionary = aulas_fixas[i]
		if b >= f["inicio"] and b < f["inicio"] + f["blocos"]:
			return {"tipo": "aula", "nome": nome_aula(i), "inicio": f["inicio"], "blocos": f["blocos"]}
	for item: Dictionary in ag:
		var a: Dictionary = atividade(item["id"])
		if b >= item["inicio"] and b < item["inicio"] + int(a["blocos"]):
			return {"tipo": "atividade", "id": item["id"], "atividade": a, "inicio": item["inicio"], "item": item}
	return {"tipo": "livre"}


## Nome que aparece na grade: "Estudar: Funções", "Tarefa: Lista 1 de Cálculo I"...
func nome_do_item(item: Dictionary) -> String:
	var a: Dictionary = atividade(item["id"])
	if item.has("topico"):
		return "%s: %s" % ["Monitoria" if item["id"] == "monitoria" else "Estudar", topicos[item["topico"]]["nome"]]
	if item.has("tarefa"):
		return "Tarefa: " + str(tarefa_info(item["tarefa"]).get("nome", ""))
	return str(a.get("nome", ""))


## 0 = segunda ... 6 = domingo (o dia 1 é uma segunda-feira)
func dia_da_semana(d: int = dia) -> int:
	return (d - 1) % 7


func disponivel_hoje(id: String) -> bool:
	var a: Dictionary = atividade(id)
	if int(a.get("capitulo", 0)) > capitulo_do_dia():
		return false                     # ex.: grupo de estudo só no capítulo 3
	if a.has("requer_cena") and not cenas_vistas.has(a["requer_cena"]):
		return false                     # ex.: monitoria só depois que o Rafa se apresenta
	return not a.has("dias_semana") or (a["dias_semana"] as Array).has(dia_da_semana())


## Dá para colocar a atividade "id" começando no bloco "b"?
func cabe(id: String, b: int, ag: Array = agenda) -> bool:
	var a: Dictionary = atividade(id)
	if a.is_empty() or b < 0 or b + int(a["blocos"]) > BLOCOS_DO_DIA:
		return false
	if not disponivel_hoje(id):
		return false
	if a.has("horario") and b != bloco_de(a["horario"]):
		return false                         # monitoria: só no horário dela
	var vezes: int = 0
	for item: Dictionary in ag:
		if item["id"] == id:
			vezes += 1
	if vezes >= int(a.get("repetivel", 1)):
		return false                         # quantas vezes por dia pode
	for k: int in range(b, b + int(a["blocos"])):
		if no_bloco(k, ag)["tipo"] != "livre":
			return false
	return true


# ================================================================ valor (para a mochila)

## Quanto a atividade vale HOJE: vale mais quando o personagem precisa dela.
## Ex.: almoço vale mais com fome; estudar vale mais com o estresse no ponto certo.
func valor_hoje(a: Dictionary, s: Dictionary = status_manha) -> float:
	var precisa: float = 0.5
	match str(a["categoria"]):
		"refeicao":
			precisa = 1.0 - float(s["nutricao"]) / 100.0
		"estudo":
			precisa = Aprendizado.rendimento(float(s["estresse"]))
			if a.get("escolhe", "") == "tarefa":
				precisa = minf(precisa + pressao_prazos(), 1.0)   # prazo perto: tarefa vale mais
		"descanso":
			precisa = maxf(1.0 - float(s["energia"]) / 100.0, float(s["estresse"]) / 100.0)
		"saude":
			if a["efeitos"].has("hidratacao"):
				precisa = 1.0 - float(s["hidratacao"]) / 100.0
			else:
				precisa = float(s["estresse"]) / 100.0
	return snappedf(float(a["valor"]) * (0.6 + 0.8 * precisa), 0.1)


## Melhor agenda possível hoje (problema da mochila com os blocos livres).
## Atividades que podem repetir entram como cópias com valor menor ("Estudar um tópico (2°)").
const FATOR_REPETICAO: Array[float] = [1.0, 0.85, 0.7]


func calcular_melhor_agenda() -> Dictionary:
	var itens: Array = []
	for a: Dictionary in catalogo:
		if not disponivel_hoje(a["id"]):
			continue
		if a.get("escolhe", "") == "tarefa" and tarefas_abertas().is_empty():
			continue
		for k: int in range(int(a.get("repetivel", 1))):
			var nome: String = a["nome"] if k == 0 else "%s (%d°)" % [a["nome"], k + 1]
			itens.append({"nome": nome, "blocos": int(a["blocos"]), "valor": snappedf(valor_hoje(a) * FATOR_REPETICAO[k], 0.1)})
	var r: Dictionary = Mochila.melhor_agenda(itens, blocos_livres())
	r["itens"] = itens
	return r


func valor_da_agenda(ag: Array = agenda) -> float:
	var total: float = 0.0
	var vezes: Dictionary = {}
	for item: Dictionary in ag:
		var k: int = int(vezes.get(item["id"], 0))
		vezes[item["id"]] = k + 1
		total += valor_hoje(atividade(item["id"])) * FATOR_REPETICAO[mini(k, 2)]
	return total


# ================================================================ o dia passando

## Aplica 1 bloco de 30 min no status "s" (desgaste + efeito da atividade daquele bloco).
func efeito_do_bloco(s: Dictionary, b: int, ag: Array = agenda) -> void:
	for k: String in STATUS_NOMES:
		s[k] = float(s[k]) + DESGASTE_POR_BLOCO[k]
	var o: Dictionary = no_bloco(b, ag)
	if o["tipo"] == "aula":
		s["energia"] -= 1.5
		s["estresse"] += 0.5
	elif o["tipo"] == "atividade":
		var a: Dictionary = o["atividade"]
		for k: String in a["efeitos"]:
			s[k] = float(s[k]) + float(a["efeitos"][k]) / float(a["blocos"])
	s["estresse"] += pressao_prazos() * 0.25    # prazos perto deixam o dia mais tenso
	for k: String in STATUS_NOMES:
		s[k] = clampf(float(s[k]), 0.0, 100.0)


## Previsão: como os status ficam às 23:00 com esta agenda (sem mexer no jogo).
func prever(ag: Array = agenda) -> Dictionary:
	var s: Dictionary = status_manha.duplicate()
	for b: int in range(BLOCOS_DO_DIA):
		efeito_do_bloco(s, b, ag)
	return s


func custo_da_agenda(ag: Array = agenda) -> float:
	var total: float = 0.0
	for item: Dictionary in ag:
		total += float(atividade(item["id"]).get("dinheiro", 0))
	return total


## Começa o dia: guarda como estava às 07:00.
func comecar_dia() -> void:
	status_manha = status.duplicate()
	local_atual = "parada"
	_ganhos_dia = {}
	fracao_realizada = {}
	bebedouros_hoje = 0
	dinheiro -= custo_da_agenda()


## Passa um bloco de verdade (chamado pela agenda durante a animação do dia).
## foco = multiplicador do pomodoro para o estudo deste bloco (1.0 = normal).
func passar_bloco(b: int, foco: float = 1.0) -> void:
	efeito_do_bloco(status, b)
	var o: Dictionary = no_bloco(b)
	if o["tipo"] == "aula":
		_aula_bloco(o)
	elif o["tipo"] == "atividade":
		var item: Dictionary = o["item"]
		if item.has("topico"):
			estudar_topico(item["topico"], 0.12 * foco * float(o["atividade"].get("bonus", 1.0)))
		elif item.has("tarefa"):
			_trabalhar_tarefa(item["tarefa"], foco)
		elif o["atividade"].get("estuda", "") == "grupo":
			_estudo_em_grupo()
	# humor sorteado a cada 30 min (Cadeia de Markov, matriz modulada pelos status)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	humor = Humor.proximo(humor, Humor.matriz(status["estresse"], status["energia"], status["sono"]), rng)
	Som.humor(humor)


## Crise de ansiedade (cena 50): a Cadeia de Markov sorteou o estado Crise
## (só é possível com o estresse acima de 90).
func em_crise() -> bool:
	return humor == Humor.CRISE


# ================================================================ estudo por tópico

## Ganha domínio num tópico. O rendimento cai com estresse alto (Yerkes-Dodson) e com
## pré-requisito fraco (Maldição de Cálculo: Limites fraco -> Derivadas rende menos).
## Mapa mental feito hoje na disciplina: +15%.
func estudar_topico(t: String, base: float) -> float:
	var d: String = topicos[t]["disciplina"]
	var ganho: float = base * rendimento_estudo() * fator_prerequisito(t)
	if int(bonus_mapa.get(d, -1)) == dia:
		ganho *= 1.15
	if dia == 18:
		ganho *= 1.2                     # trabalho em dupla com a Bia (cena 39)
	dominio_topico[t] = minf(float(dominio_topico[t]) + ganho, 1.0)
	estabilidade[t] = float(estabilidade[t]) + 0.4    # estudar de novo também firma a memória
	consolidado[t] = minf(float(consolidado[t]) + 0.02, 0.9)
	pico_topico[t] = maxf(float(pico_topico[t]), float(dominio_topico[t]))
	_ganhos_dia[t] = float(_ganhos_dia.get(t, 0.0)) + ganho
	_recalcular_dominio()
	return ganho


## 1.0 se os pré-requisitos estão bons; até 0.4 se estão fracos.
func fator_prerequisito(t: String) -> float:
	var fator: float = 1.0
	for r: String in topicos[t]["requer"]:
		fator = minf(fator, clampf(0.4 + float(dominio_topico[r]) / 0.6 * 0.6, 0.4, 1.0))
	return fator


## Memória do tópico: quanto do que já foi aprendido ainda está na cabeça (0 a 1).
func memoria(t: String) -> float:
	if float(pico_topico[t]) <= 0.0:
		return 1.0
	return clampf(float(dominio_topico[t]) / float(pico_topico[t]), 0.0, 1.0)


## Revisar (flashcards): a memória volta ao pico e a curva passa a cair mais devagar.
func revisar_topico(t: String, qualidade: float) -> void:
	dominio_topico[t] = lerpf(float(dominio_topico[t]), float(pico_topico[t]), qualidade)
	estabilidade[t] = float(estabilidade[t]) * (1.0 + 0.4 * qualidade)
	consolidado[t] = minf(float(consolidado[t]) + 0.12 * qualidade, 0.9)
	_recalcular_dominio()


func _recalcular_dominio() -> void:
	for d: String in DISCIPLINAS:
		var soma: float = 0.0
		var n: int = 0
		for t: String in ordem_topicos.get(d, []):
			soma += float(dominio_topico.get(t, 0.0))
			n += 1
		dominio[d] = soma / maxf(n, 1)


## Disciplinas do semestre até agora (capítulo 2 começa no dia 8).
func disciplinas_liberadas() -> Array[String]:
	return DISCIPLINAS.duplicate() if dia >= 8 else (["calculo", "logica"] as Array[String])


## Tópico que o professor está dando agora: a matéria avança pelo calendário
## (o professor não espera), na ordem topológica, até o dia 35.
func topico_da_aula(d: String) -> String:
	var inicio: int = 1 if d in ["calculo", "logica"] else 8
	var lista: Array = ordem_topicos[d]
	var por_topico: float = float(35 - inicio + 1) / lista.size()
	return lista[clampi(int(float(maxi(dia - inicio, 0)) / por_topico), 0, lista.size() - 1)]


## Aula: o professor avança a matéria (o tópico da vez ganha um pouco de domínio).
## Qual disciplina é esta aula ("Aula de Cálculo I" -> "calculo").
func disciplina_da_aula(o: Dictionary) -> String:
	for d: String in DISCIPLINAS:
		if str(o.get("nome", "")).contains(str(NOMES_DISCIPLINAS[d]).split(" ")[0]):
			return d
	return ""


func _aula_bloco(o: Dictionary) -> void:
	for d: String in DISCIPLINAS:
		if str(o["nome"]).contains(str(NOMES_DISCIPLINAS[d]).split(" ")[0]):
			estudar_topico(topico_da_aula(d), 0.05 * foco_aula)
			return


func _estudo_em_grupo() -> void:
	# grupo: reforça o tópico mais fraco já começado de cada disciplina liberada
	# quanto mais gente no grupo (BFS no grafo social), mais rende; a Iara entra com convites repetidos
	var membros: int = grupo_de_estudo().size() - 1
	for d: String in disciplinas_liberadas():
		estudar_topico(topico_da_aula(d), 0.02 + 0.005 * membros)
	variaveis["amizade_bia"] = float(variaveis["amizade_bia"]) + 0.01
	amizade["iara|voce"] = minf(float(amizade.get("iara|voce", 0.2)) + 0.03, 0.9)
	# estudar junto baixa o estresse de todo mundo do grupo
	for m: String in grupo_de_estudo():
		if estresse_npc.has(m):
			estresse_npc[m] = maxf(float(estresse_npc[m]) - 1.5, 0.0)


# ================================================================ tarefas com prazo

func tarefa_info(id: String) -> Dictionary:
	for t: Dictionary in tarefas_info:
		if t["id"] == id:
			return t
	return {}


## Tarefas liberadas, ainda não entregues e dentro do prazo, na ordem do heap
## (prazo mais perto e maior peso primeiro).
func tarefas_abertas() -> Array:
	var fila: FilaPrioridade = FilaPrioridade.new()
	for t: Dictionary in tarefas_info:
		var e: Dictionary = tarefas[t["id"]]
		if int(t["liberada"]) <= dia and not e["entregue"] and dia <= int(t["prazo"]):
			fila.inserir(t, prioridade_tarefa(t))
	var lista: Array = []
	while not fila.vazia():
		lista.append(fila.remover())
	return lista


## Prioridade no heap: dias até o prazo, puxada para frente pelo peso na nota.
func prioridade_tarefa(t: Dictionary) -> float:
	return float(int(t["prazo"]) - dia) - float(t["peso"]) * 20.0


## Pressão de um prazo (0 a 1): cresce exponencialmente perto da data.
func pressao(t: Dictionary) -> float:
	var dias: float = maxf(float(int(t["prazo"]) - dia), 0.0)
	var falta: float = 1.0 - float(tarefas[t["id"]]["progresso"])
	return clampf(exp(-dias / 2.5) * falta * (0.5 + float(t["peso"]) * 5.0), 0.0, 1.0)


func pressao_prazos() -> float:
	var total: float = 0.0
	for t: Dictionary in tarefas_abertas():
		total += pressao(t)
	return minf(total, 1.5)


func _trabalhar_tarefa(id: String, foco: float) -> void:
	var t: Dictionary = tarefa_info(id)
	var e: Dictionary = tarefas[id]
	if e["entregue"]:
		return
	var rend: float = Aprendizado.rendimento(float(status["estresse"]))
	e["progresso"] = minf(float(e["progresso"]) + foco * (0.6 + 0.4 * rend) / float(t["blocos"]), 1.0)
	if e["progresso"] >= 1.0:
		e["entregue"] = true
		e["nota"] = snappedf(clampf(4.0 + 6.0 * float(dominio[t["disciplina"]]) * 1.4, 0.0, 10.0), 0.1)
		avisos.append("Entregou: %s · nota %s" % [t["nome"], ("%.1f" % e["nota"]).replace(".", ",")])


## Na virada do dia: tarefas que passaram do prazo ficam com zero; tarefas novas avisam.
func _virar_dia_tarefas() -> void:
	for t: Dictionary in tarefas_info:
		var e: Dictionary = tarefas[t["id"]]
		if not e["entregue"] and dia > int(t["prazo"]):
			e["entregue"] = true
			e["nota"] = 0.0
			avisos.append("Prazo perdido: %s (nota 0)" % t["nome"])
		if int(t["liberada"]) == dia:
			var peso: String = "vale %d%% da nota" % int(round(float(t["peso"]) * 100)) if float(t["peso"]) > 0 else "sem nota"
			avisos.append("Nova tarefa: %s · Prazo: Dia %d · %s" % [t["nome"], t["prazo"], peso])


# ================================================================ flashcards (repetição espaçada)

## Cartas para revisar hoje: as que venceram, das disciplinas liberadas, memória mais fraca primeiro.
func cartas_de_hoje(maximo: int = 6) -> Array:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/flashcards.json"))
	var todas: Array = (dados as Dictionary)["cartas"] if typeof(dados) == TYPE_DICTIONARY else []
	var vencidas: Array = todas.filter(func(c: Dictionary) -> bool:
		return disciplinas_liberadas().has(c["disciplina"]) and int(cartas.get(c["id"], {}).get("proxima", 0)) <= dia)
	vencidas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return memoria(a["topico"]) * 2.0 + float(dominio_topico[a["topico"]]) < memoria(b["topico"]) * 2.0 + float(dominio_topico[b["topico"]]))
	return vencidas.slice(0, maximo)


## Errei = volta amanhã; Difícil = intervalo × 1,2; Fácil = intervalo × 2,5.
func responder_carta(c: Dictionary, resposta: String) -> void:
	var e: Dictionary = cartas.get(c["id"], {"intervalo": 1.0, "proxima": 0})
	match resposta:
		"errei":
			e["intervalo"] = 1.0
			revisar_topico(c["topico"], 0.2)
		"dificil":
			e["intervalo"] = maxf(float(e["intervalo"]) * 1.2, 1.0)
			revisar_topico(c["topico"], 0.6)
		_:
			e["intervalo"] = maxf(float(e["intervalo"]) * 2.5, 2.0)
			revisar_topico(c["topico"], 1.0)
	e["proxima"] = dia + int(ceil(float(e["intervalo"])))
	cartas[c["id"]] = e


## Fim do dia: monta a lista para a tela de progresso e calcula a eficiência (mochila).
func fechar_dia() -> void:
	var r: Dictionary = calcular_melhor_agenda()
	pontos_otimo = r["valor"]
	if bebedouros_hoje >= 5:
		registrar_conquista("hidratado")
	if agenda.any(func(i: Dictionary) -> bool: return i["id"] == "monitoria"):
		variaveis["monitorias"] = int(variaveis.get("monitorias", 0)) + 1
	if agenda.any(func(i: Dictionary) -> bool: return i["id"] == "nami"):
		registrar_conquista("pediu_ajuda")
	# Balanço: cada atividade vale o benefício da manhã × a fração realizada
	balanco_itens = []
	var vezes2: Dictionary = {}
	var ordenada: Array = agenda.duplicate()
	ordenada.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["inicio"] < y["inicio"])
	pontos_agenda = 0.0
	for item: Dictionary in ordenada:
		var k2: int = int(vezes2.get(item["id"], 0))
		vezes2[item["id"]] = k2 + 1
		var maximo: float = valor_hoje(atividade(item["id"])) * FATOR_REPETICAO[mini(k2, 2)]
		var fr: float = float(fracao_realizada.get(item["inicio"], 1.0))
		balanco_itens.append({"hora": hora_de(item["inicio"]), "nome": nome_do_item(item), "fracao": fr, "valor": maximo * fr, "maximo": maximo})
		pontos_agenda += maximo * fr
	melhor_agenda.clear()
	for i: int in r["escolhidas"]:
		melhor_agenda.append(r["itens"][i]["nome"])

	atividades = []   # as aulas não entram na lista: são fixas
	var feitas: Array[String] = []
	var vezes: Dictionary = {}
	for item: Dictionary in agenda:
		var a: Dictionary = atividade(item["id"])
		var k: int = int(vezes.get(item["id"], 0))
		vezes[item["id"]] = k + 1
		feitas.append(a["nome"] if k == 0 else "%s (%d°)" % [a["nome"], k + 1])
		var det: String = ""
		if item.has("topico") and _ganhos_dia.has(item["topico"]):
			det = "+%d%% de domínio" % int(round(_ganhos_dia[item["topico"]] * 100))
		elif item.has("tarefa"):
			det = "%d%% feita" % int(round(float(tarefas[item["tarefa"]]["progresso"]) * 100))
		elif float(a.get("dinheiro", 0)) > 0:
			det = "R$ %d" % int(a["dinheiro"])
		atividades.append({"inicio": item["inicio"], "hora": hora_de(item["inicio"]), "nome": nome_do_item(item), "feita": true, "detalhe": det})
	atividades.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["inicio"] < y["inicio"])
	# o que a melhor agenda tinha e o jogador não fez
	for nome: String in melhor_agenda:
		if not feitas.has(nome):
			atividades.append({"inicio": 99, "hora": "--:--", "nome": nome, "feita": false, "detalhe": "faltou"})


# ================================================================ conquistas (GDD / Entregáveis)

const CONQUISTAS: Dictionary = {
	"sono_dos_justos": ["Sono dos justos", "7 noites de 8 h"],
	"hidratado": ["Hidratado", "5 bebedouros num dia"],
	"pediu_ajuda": ["Pediu ajuda", "primeira visita ao NAMI"],
	"otimo_de_pareto": ["Ótimo de Pareto", "100% de eficiência"],
}


func registrar_conquista(id: String) -> void:
	if conquistas.has(id) or not CONQUISTAS.has(id):
		return
	conquistas.append(id)
	conquistas_hoje.append(id)
	avisos.append("Conquista: %s (%s)" % CONQUISTAS[id])


## Revisar sem o minijogo de flashcards: revisa os cartões do dia, mas firma menos a memória.
func revisar_sem_minijogo() -> void:
	var feitos: Dictionary = {}
	for c: Dictionary in cartas_de_hoje():
		if not feitos.has(c["topico"]):
			feitos[c["topico"]] = true
			revisar_topico(c["topico"], 0.5)


## Mesada semanal de R$ 150 (Entregáveis: "Dinheiro: mesada semanal de R$ 150").
func _mesada() -> void:
	if dia > 1 and (dia - 1) % 7 == 0:
		dinheiro += 150.0
		avisos.append("Mesada da semana: +R$ 150")


## Mensagens que chegam de manhã no celular (data/dialogos.json > mensagens_do_dia).
func mensagens_de_hoje() -> Array:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogos.json"))
	if typeof(dados) != TYPE_DICTIONARY:
		return []
	var lista: Array = (dados as Dictionary).get("mensagens_do_dia", {}).get(str(dia), [])
	var pers: Dictionary = (dados as Dictionary).get("personagens", {})
	var r: Array = []
	for m: Array in lista:
		var nome: String = str(pers.get(m[0], {}).get("nome", m[0]))
		r.append([nome, texto(str(m[1]))])
	return r


# ================================================================ escolhas e interações

var foco_aula: float = 1.0            # resultado da atividade da aula (minijogo dentro da aula)
var topico_atual: String = ""        # tópico da atividade de agora (as escolhas podem estudar ele)
var foco_atividade: float = 1.0      # multiplicador que a interação deu para a atividade de agora


## Efeito de uma escolha de diálogo. Chaves:
##   "status.nutricao": "+10"   ·  "dinheiro": "-8"  ·  "amizade.tiago": "+0.1"
##   "estudo": "+0.04" (estuda o tópico de agora)  ·  "foco": 1.2 (rende mais/menos)
##   "minijogo": "respiracao"  ·  qualquer outra chave vira uma variável da história
func aplicar_efeito(efeito: Dictionary) -> void:
	for chave: String in efeito:
		var v: Variant = efeito[chave]
		var relativo: bool = typeof(v) == TYPE_STRING and (str(v).begins_with("+") or str(v).begins_with("-"))
		if chave.begins_with("status."):
			var k: String = chave.substr(7)
			status[k] = clampf(float(status[k]) + float(v), 0.0, 100.0)
		elif chave == "dinheiro":
			dinheiro += float(v)
		elif chave.begins_with("amizade."):
			var quem: String = chave.substr(8)
			if quem == "bia":
				variaveis["amizade_bia"] = clampf(float(variaveis.get("amizade_bia", 0.5)) + float(v), 0.0, 1.0)
			else:
				var aresta: String = GrafoSocial.chave(quem, "voce")
				amizade[aresta] = clampf(float(amizade.get(aresta, 0.2)) + float(v), 0.0, 1.0)
		elif chave == "estudo":
			var t: String = topico_atual if topico_atual != "" else _topico_mais_fraco()
			if t != "":
				estudar_topico(t, float(v))
		elif chave == "foco":
			foco_atividade = float(v)
		elif chave == "minijogo":
			variaveis["_minijogo"] = v
		elif relativo:
			variaveis[chave] = float(variaveis.get(chave, 0.0)) + float(v)
		else:
			variaveis[chave] = v


## Condição de uma fala/opção/cena: {"variavel": valor} ou {"amizade.iara>=": 0.5}
func condicao_ok(c: Dictionary) -> bool:
	for k: String in c:
		var v: Variant = c[k]
		if k.ends_with(">="):
			var nome: String = k.trim_suffix(">=")
			var atual: float = 0.0
			if nome.begins_with("amizade."):
				var quem: String = nome.substr(8)
				atual = float(variaveis.get("amizade_bia", 0.5)) if quem == "bia" else float(amizade.get(GrafoSocial.chave(quem, "voce"), 0.0))
			else:
				atual = float(variaveis.get(nome, 0.0))
			if atual < float(v):
				return false
		elif typeof(v) == TYPE_BOOL:
			if bool(variaveis.get(k, false)) != bool(v):
				return false
		elif variaveis.get(k, null) != v:
			return false
	return true


func _topico_mais_fraco() -> String:
	var melhor: String = ""
	var m: float = 9.0
	for d: String in disciplinas_liberadas():
		for t: String in ordem_topicos[d]:
			if float(pico_topico[t]) > 0.0 and memoria(t) < m:
				m = memoria(t)
				melhor = t
	return melhor


## Qual cena de interação toca quando uma atividade começa (data/dialogos.json, cenas com
## "atividade"). Gira entre as versões para não repetir, respeitando condições e capítulo.
func interacao_para(atividade_id: String) -> String:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogos.json"))
	if typeof(dados) != TYPE_DICTIONARY:
		return ""
	var opcoes: Array = []
	for c: Dictionary in (dados as Dictionary)["cenas"]:
		if str(c.get("atividade", "")) == atividade_id and capitulo_do_dia() >= int(c.get("capitulo_min", 0)) and condicao_ok(c.get("se", {})):
			opcoes.append(c["id"])
	if opcoes.is_empty():
		return ""
	var vezes: int = int(variaveis.get("vezes_" + atividade_id, 0))
	variaveis["vezes_" + atividade_id] = vezes + 1
	return str(opcoes[vezes % opcoes.size()])


## Cenas da história marcadas no JSON com "quando": {"dia": 26, "momento": "manha"|"noite"|"bloco",
## "bloco": 10, "se": {...}}. Assim os caminhos das escolhas viram cenas novas mais tarde.
func cenas_agendadas(momento: String, b: int = -1) -> Array:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogos.json"))
	if typeof(dados) != TYPE_DICTIONARY:
		return []
	var ids: Array = []
	for c: Dictionary in (dados as Dictionary)["cenas"]:
		var q: Dictionary = c.get("quando", {})
		if q.is_empty() or int(q.get("dia", -1)) != dia or str(q.get("momento", "")) != momento:
			continue
		if momento == "bloco" and int(q.get("bloco", -1)) != b:
			continue
		if condicao_ok(q.get("se", {})):
			ids.append(c["id"])
	return _novas(ids)


func ganhos_do_dia() -> Dictionary:
	return _ganhos_dia


func registrar_eficiencia(e: float) -> void:
	if eficiencias.size() < dia:
		eficiencias.append(e)
	if e >= 0.995 and pontos_otimo > 0.0:
		registrar_conquista("otimo_de_pareto")


## Sono da manhã seguinte: 8 h -> 100, 6 h -> 77, virar a noite -> 41 (× qualidade do sono).
func sono_apos(horas: int, qualidade: float = 1.0) -> float:
	var base: float = {8: 100.0, 6: 77.0, 0: 41.0}.get(horas, 80.0)
	return clampf(41.0 + (base - 41.0) * qualidade, 0.0, 100.0) if horas > 0 else base


## Escolha do sono no fim do dia: prepara a manhã seguinte e salva.
func dormir(horas: int, qualidade: float = 1.0) -> void:
	variaveis["horas_sono"] = horas
	saude_dias.append(saude_media())
	if horas == 0:
		noites_viradas += 1
	if horas == 8:
		noites_de_8h += 1
		if noites_de_8h >= 7:
			registrar_conquista("sono_dos_justos")
	var manha: Dictionary = status.duplicate()
	manha["sono"] = sono_apos(horas, qualidade)
	manha["energia"] = {8: 88.0, 6: 70.0, 0: 38.0}.get(horas, 70.0)
	manha["estresse"] = clampf(float(status["estresse"]) + {8: -25.0, 6: -12.0, 0: 6.0}.get(horas, 0.0), 0.0, 100.0)
	manha["nutricao"] = maxf(float(status["nutricao"]) - 12.0, 0.0)
	manha["hidratacao"] = maxf(float(status["hidratacao"]) - 15.0, 0.0)
	# curva do esquecimento: uma noite se passa; dormir bem firma a memória
	# só a parte "fresca" é esquecida: o consolidado fica (base = pico × consolidado)
	for t: String in topicos:
		var base: float = float(pico_topico[t]) * float(consolidado[t])
		var fresco: float = maxf(float(dominio_topico[t]) - base, 0.0)
		dominio_topico[t] = base + Aprendizado.dominio_efetivo(fresco, 1.0, float(estabilidade[t]))
		if horas >= 8:
			estabilidade[t] = float(estabilidade[t]) * 1.1
			consolidado[t] = minf(float(consolidado[t]) + 0.01, 0.9)
	_recalcular_dominio()
	status = manha
	_noite_social()
	conquistas_hoje = []
	status_manha = manha.duplicate()
	agenda = []
	dia += 1
	capitulo = capitulo_do_dia()
	_mesada()
	sono_escolhido = -1
	_virar_dia_tarefas()
	salvar()


# ================================================================ save

func tem_save() -> bool:
	return FileAccess.file_exists(ARQUIVO)


func salvar() -> void:
	var dados: Dictionary = {
		"versao": 2, "dia": dia, "capitulo": capitulo, "variaveis": variaveis, "status": status,
		"status_manha": status_manha, "dinheiro": dinheiro, "humor": humor,
		"dominio_topico": dominio_topico, "pico_topico": pico_topico, "estabilidade": estabilidade, "consolidado": consolidado,
		"notas": notas, "tarefas": tarefas, "cartas": cartas, "bonus_mapa": bonus_mapa,
		"cenas_vistas": cenas_vistas, "capitulos_vistos": capitulos_vistos,
		"mensagens": mensagens, "rota_saudavel": rota_saudavel,
		"eficiencias": eficiencias, "saude_dias": saude_dias, "noites_viradas": noites_viradas,
		"amizade": amizade, "estresse_npc": estresse_npc,
		"conquistas": conquistas, "noites_de_8h": noites_de_8h,
	}
	var f: FileAccess = FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f == null:
		push_warning("Não consegui salvar o jogo.")
		return
	f.store_string(JSON.stringify(dados, "  "))


func carregar() -> bool:
	if not tem_save():
		return false
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if typeof(lido) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = lido as Dictionary
	dia = int(d.get("dia", dia))
	capitulo = int(d.get("capitulo", capitulo))
	variaveis.merge(d.get("variaveis", {}) as Dictionary, true)
	status = d.get("status", status) as Dictionary
	status_manha = d.get("status_manha", status) as Dictionary
	dinheiro = float(d.get("dinheiro", dinheiro))
	humor = clampi(int(d.get("humor", humor)), 0, Humor.ESTADOS.size() - 1)
	Som.humor(humor)
	dominio_topico.merge(d.get("dominio_topico", {}) as Dictionary, true)
	pico_topico.merge(d.get("pico_topico", {}) as Dictionary, true)
	estabilidade.merge(d.get("estabilidade", {}) as Dictionary, true)
	consolidado.merge(d.get("consolidado", {}) as Dictionary, true)
	tarefas.merge(d.get("tarefas", {}) as Dictionary, true)
	cartas = d.get("cartas", {}) as Dictionary
	bonus_mapa = d.get("bonus_mapa", {}) as Dictionary
	cenas_vistas = d.get("cenas_vistas", []) as Array
	capitulos_vistos = d.get("capitulos_vistos", []) as Array
	mensagens = d.get("mensagens", []) as Array
	rota_saudavel = bool(d.get("rota_saudavel", false))
	eficiencias = d.get("eficiencias", []) as Array
	saude_dias = d.get("saude_dias", []) as Array
	noites_viradas = int(d.get("noites_viradas", 0))
	conquistas = d.get("conquistas", []) as Array
	noites_de_8h = int(d.get("noites_de_8h", 0))
	amizade.merge(d.get("amizade", {}) as Dictionary, true)
	estresse_npc.merge(d.get("estresse_npc", {}) as Dictionary, true)
	capitulo = capitulo_do_dia()
	_recalcular_dominio()
	notas = d.get("notas", {}) as Dictionary
	agenda = []
	return true


# ================================================================ clima, rendimento e deslocamento

## Chuva sorteada por dia (quadra chuvosa: mais chuva a partir do capítulo 2).
## O sorteio usa o número do dia, então o mesmo dia sempre tem o mesmo clima.
func chove_hoje(d: int = dia) -> bool:
	# sorteio fixo por dia (o mesmo dia sempre tem o mesmo clima, mesmo recarregando)
	var x: int = (d * 2654435761 + 97) & 0xffffffff
	x = ((x ^ (x >> 15)) * 0x2c1b3c6d) & 0xffffffff
	x = ((x ^ (x >> 12)) * 0x297a2d39) & 0xffffffff
	x = x ^ (x >> 15)
	var sorteio: float = float(x % 1000) / 1000.0
	return sorteio < (0.2 if capitulo_do_dia(d) <= 1 else 0.45)


const BLOCO_CHUVA: int = 21          # 17:30


func chovendo(b: int) -> bool:
	return chove_hoje() and b >= BLOCO_CHUVA


## Horário de pico: passarelas lotadas (11:30 às 13:30 e 17:00 às 18:30).
func horario_de_pico(b: int) -> bool:
	return (b >= 9 and b < 13) or (b >= 20 and b < 23)


func sol_forte(b: int) -> bool:
	return b >= 8 and b < 16 and not chovendo(b)


func clima_texto(b: int) -> String:
	var partes: Array[String] = []
	if chovendo(b):
		partes.append("Chuva" + (" · noite" if b >= 27 else ""))
	elif b >= 27:
		partes.append("Noite")
	elif sol_forte(b):
		partes.append("Sol forte")
	else:
		partes.append("Tempo bom")
	if horario_de_pico(b):
		partes.append("Horário de pico")
	return " · ".join(partes)


## O rendimento de estudo agora: curva de Yerkes-Dodson × saúde × humor.
## Cada status abaixo de 50 puxa o rendimento para baixo (até 70%).
func fatores_rendimento() -> Array:
	var f: Array = [["Estresse (Yerkes-Dodson)", Aprendizado.rendimento(float(status["estresse"]))]]
	for k: String in ["sono", "energia", "nutricao", "hidratacao"]:
		var v: float = float(status[k])
		f.append([{"sono": "Sono", "energia": "Energia", "nutricao": "Nutrição", "hidratacao": "Hidratação"}[k],
			1.0 if v >= 50.0 else 0.7 + 0.3 * v / 50.0])
	f.append(["Humor: " + Humor.ESTADOS[humor], [1.0, 0.9, 0.9, 0.8, 0.7][humor]])
	return f


func rendimento_estudo() -> float:
	var r: float = 1.0
	for par: Array in fatores_rendimento():
		r *= float(par[1])
	return clampf(r, 0.0, 1.05)


## Onde acontece cada coisa (ids de data/campus.json).
func local_do_bloco(o: Dictionary) -> String:
	if o["tipo"] == "aula":
		return "bloco_aulas" if str(o["nome"]).contains("Cálculo") or str(o["nome"]).contains("Discreta") else "laboratorio"
	if o["tipo"] == "atividade":
		return str(o["atividade"].get("local", local_atual))
	return local_atual


## Vai até o local da próxima atividade pela rota do Dijkstra: gasta água (mais no sol),
## bebedouros no caminho dão +30 de hidratação; no pico as passarelas ficam 50% mais lentas.
## Devolve o resumo da viagem (ou {} se já está lá).
func deslocar(destino: String, b: int) -> Dictionary:
	if destino == local_atual or destino == "":
		return {}
	if _rotas == null:
		_rotas = Rotas.new()
	var r: Dictionary = _rotas.menor_caminho(local_atual, destino, rota_saudavel, chovendo(b))
	if r["caminho"].is_empty():
		return {}
	if horario_de_pico(b):
		r["minutos"] = float(r["minutos"]) + (float(r["minutos"]) - float(r["no_sol"])) * 0.5
	status["hidratacao"] = clampf(float(status["hidratacao"]) - float(r["agua"]) + 30.0 * int(r["bebedouros"]), 0.0, 100.0)
	local_atual = destino
	r["destino"] = str(_rotas.locais[destino]["nome"])
	return r


# ================================================================ capítulos e cenas da história

const CAPITULOS: Array = [
	{"nome": "Prólogo · Chegada", "dias": "Dia 1", "libera": [], "meta": "Chegar, conhecer o campus e sobreviver ao primeiro dia."},
	{"nome": "Primeira semana", "dias": "Dias 1 a 7", "libera": ["Cálculo I", "Lógica de Programação", "Monitoria"], "meta": "Pegar o ritmo: ir às aulas, comer, beber água e dormir."},
	{"nome": "O ritmo aperta", "dias": "Dias 8 a 21", "libera": ["Introdução à Computação", "Matemática Discreta", "App Tarefas", "App Revisão"], "meta": "Duas matérias novas e os primeiros prazos. Revise antes de esquecer."},
	{"nome": "Ninguém passa sozinho", "dias": "Dias 22 a 35", "libera": ["App Mensagens", "Grupo de estudo", "Colegas no campus", "Eventos"], "meta": "Ninguém passa sozinho: cuide dos amigos e estude em grupo."},
	{"nome": "Semana de Provas", "dias": "Dias 36 a 42", "libera": ["Provas", "Mochila 3D: tempo, energia, dinheiro", "Escolha final"], "meta": "Quatro provas em quatro dias. Mostre o que aprendeu."},
]
## Dia em que cada cartela aparece (de manhã). A do capítulo 1 aparece no dia 2, depois do prólogo.
const INICIO_CAPITULO: Dictionary = {1: 2, 2: 8, 3: 22, 4: 36}


func capitulo_do_dia(d: int = dia) -> int:
	if d <= 1:
		return 0
	if d <= 7:
		return 1
	if d <= 21:
		return 2
	if d <= 35:
		return 3
	return 4


## Cartela que precisa aparecer hoje de manhã (ou -1).
func cartela_de_hoje() -> int:
	for cap: int in INICIO_CAPITULO:
		if dia >= int(INICIO_CAPITULO[cap]) and not capitulos_vistos.has(cap) and capitulo_do_dia() == cap:
			return cap
	return -1


## Marca as cenas como vistas e devolve só as que ainda não tocaram.
func _novas(ids: Array) -> Array:
	var lista: Array = ids.filter(func(i: String) -> bool: return not cenas_vistas.has(i))
	cenas_vistas.append_array(lista)
	return lista


## Cenas de manhã, antes da agenda (gatilhos do roteiro, data/dialogos.json).
func cenas_da_manha() -> Array:
	var ids: Array = []
	if dia == 5 and int(variaveis.get("horas_sono", 8)) < 6:
		ids.append("primeiro_cansaco")               # sexta do capítulo 1, se dormiu pouco
	if capitulo_do_dia() == 2 and topicos.keys().any(func(t: String) -> bool: return float(pico_topico[t]) >= 0.2 and memoria(t) < 0.5):
		ids.append("rafa_esquecimento")             # primeiro tópico abaixo de 50%
	if dia == 18:
		ids.append("trabalho_em_dupla")
	if dia == 33 and bool(variaveis.get("bia_ficou", false)) and cenas_vistas.has("bia_vai_trancar"):
		ids.append("nami_lucia")                    # dia seguinte à Cena 48, se a Bia ficou
	if dia == 18 and not cenas_vistas.has("trabalho_em_dupla"):
		variaveis["amizade_bia"] = float(variaveis.get("amizade_bia", 0.5)) + 0.1
	var novas: Array = _novas(ids)
	novas.append_array(cenas_agendadas("manha"))
	if novas.has("nami_lucia"):
		variaveis["bia_foi_ao_nami"] = true
		registrar_conquista("pediu_ajuda")
		estresse_npc["bia"] = maxf(float(estresse_npc.get("bia", 50.0)) - 30.0, 20.0)
	return novas


## Cenas que acontecem quando um bloco começa durante o dia.
## o = Jogo.no_bloco(b) (o que acontece nesse bloco).
func cenas_do_bloco(b: int, o: Dictionary) -> Array:
	var ids: Array = []
	var comeca: bool = o["tipo"] != "livre" and int(o.get("inicio", -1)) == b
	var item: Dictionary = o.get("item", {})
	if dia == 1 and b == 2:
		ids.append("helena_primeira_aula")
	if dia == 1 and comeca and o.get("id", "") == "almoco":
		ids.append("almoco_cantina")
	if dia == 2 and b == 14:
		ids.append("aula_logica")
	if dia == 2 and b == 18:
		ids.append_array(["rafa_monitoria", "tiago_provoca"])   # no laboratório, depois da aula
	if dia == 3 and b == 10:
		ids.append("lenda_atalho")                  # primeiro dia de sol forte, 12:00
	if dia == 8 and b == 2:
		ids.append("novas_materias")
	if dia == 15 and b == 8:
		ids.append("bia_pede_material")             # 11:20, mensagem
	if dia == 22 and b == 7:
		ids.append("campus_vivo")
	if dia == 24 and b == 12:
		ids.append("bia_chama_biblioteca")          # 13:00, mensagem
	if comeca and capitulo_do_dia() >= 2 and o.get("id", "") == "almoco":
		ids.append("socorro_capitulo2")              # Dona Socorro: "cérebro não roda sem feijão"
	if comeca and o.get("id", "") == "monitoria" and int(variaveis.get("monitorias", 0)) >= 4:
		ids.append("rafa_cansado")                   # arco do Rafa: aprende a dizer não
	if comeca and o.get("id", "") == "grupo":
		ids.append("iara_apresenta")
	if comeca and o["tipo"] == "aula" and capitulo_do_dia() >= 3 and disciplina_da_aula(o) == "calculo" and float(dominio.get("calculo", 0.0)) >= 0.6:
		ids.append("helena_elogio")                  # conversa especial de quem vai bem na matéria
	if comeca and capitulo_do_dia() == 2 and item.get("topico", "") == "calc_derivada" and float(dominio_topico["calc_limites"]) < 0.5:
		ids.append("maldicao_calculo")
	if comeca and capitulo_do_dia() == 2 and o.get("id", "") == "estudar" and b >= bloco_de("21:00"):
		ids.append("lenda_fantasma")                # estudando na biblioteca depois das 21:00
	var r: Array = _novas(ids)
	r.append_array(cenas_agendadas("bloco", b))
	return r


## Cenas que acontecem quando uma atividade termina (ex.: depois do 1º grupo de estudo).
func cenas_depois_do_bloco(b: int, o: Dictionary) -> Array:
	if o.get("id", "") == "grupo" and capitulo_do_dia() >= 3 and b == int(o["inicio"]) + int(o["atividade"]["blocos"]) - 1:
		return _novas(["lenda_arvore"])
	return []


## Cenas da noite, antes do Balanço. "bia_vai_trancar" é a Cena 48 do Marcelo (cena_48.tscn).
func cenas_da_noite() -> Array:
	var ids: Array = []
	if dia == 1:
		ids.append("mae_primeiro_dia")
	if dia == 21:
		ids.append("mae_meio_semestre")
	if dia == 35:
		ids.append("vespera_provas")
	if dia == 32:
		ids.append("bia_vai_trancar")
	if dia == 37:
		ids.append("tiago_desaba")       # #54: Tiago dormindo no laboratório
	if dia == 38:
		ids.append("ultima_noite")       # #56: véspera da última prova
	var r: Array = _novas(ids)
	r.append_array(cenas_agendadas("noite"))
	return r


# ================================================================ Semana de Provas (#52 a #57)

## Seg: Cálculo · Ter: Lógica · Qua: Introdução · Qui: Discreta (cartaz do quarto, #21 e #56)
const DIAS_DE_PROVA: Dictionary = {36: "calculo", 37: "logica", 38: "intro", 39: "discreta"}


func prova_de_hoje() -> String:
	return str(DIAS_DE_PROVA.get(dia, ""))


## Chance de o personagem acertar uma questão da prova (Narrativas, cena 55):
## "depende do domínio efetivo do tópico e do rendimento do momento"; o foco cai com estresse alto.
func chance_de_acerto(d: String, nome_topico: String, foco: float) -> float:
	var t: String = _topico_por_nome(d, nome_topico)
	var dom: float = float(dominio_topico[t]) if t != "" else _dominio_medio(d)
	return clampf(dom * rendimento_estudo() * (0.7 + 0.3 * foco), 0.05, 0.97)


func _topico_por_nome(d: String, nome: String) -> String:
	var chave: String = nome.to_lower().left(6)
	for t: String in ordem_topicos.get(d, []):
		if str(topicos[t]["nome"]).to_lower().contains(chave):
			return t
	return ""


func _dominio_medio(d: String) -> float:
	var soma: float = 0.0
	var n: int = 0
	for t: String in ordem_topicos.get(d, []):
		soma += float(dominio_topico[t])
		n += 1
	return soma / maxf(n, 1)


## Nota da prova (cena 57): "a nota mostra de onde veio: domínio, rendimento do dia, bônus do grupo".
## Nota = questões certas (de 8) em escala de 10, mais o bônus de quem fez grupo de estudo.
func calcular_nota_prova(d: String, certas: int, _foco_medio: float) -> Dictionary:
	var bonus: float = 0.3 if (bool(variaveis.get("grupo_de_estudo", false)) or bool(variaveis.get("viu_grafo_grupo", false))) else 0.0
	var nota_final: float = snappedf(clampf(10.0 * certas / 8.0 + bonus, 0.0, 10.0), 0.1)
	notas[d] = nota_final
	return {"nota": nota_final, "dominio": _dominio_medio(d), "rendimento": rendimento_estudo(), "bonus": bonus, "certas": certas,
		"horas_sono": int(variaveis.get("horas_sono", 8))}


# ================================================================ texto do personagem

## Troca {nome} e as terminações "(a)" conforme o tratamento escolhido (ele / ela).
## Ex.: "Tu também tá perdido(a)?" -> perdido / perdida
func texto(t: String) -> String:
	var fim: String = "a" if str(variaveis.get("tratamento", "ele")) == "ela" else "o"
	t = t.replace("{nome}", str(variaveis.get("nome", "Alex")))
	t = t.replace("o(a)", fim)
	t = t.replace("(a)", "" if fim == "o" else fim)
	return t


# ================================================================ boletim

## Nota de uma disciplina: a da prova, se já fez; senão, uma estimativa pelo domínio.
## Entram as tarefas: cada uma vale o seu peso (ex.: 10%), a prova vale o resto.
## Tarefas que ainda não venceram não contam.
func nota(d: String) -> float:
	var prova: float = float(notas[d]) if notas.has(d) else 10.0 * Aprendizado.chance_acerto(float(dominio.get(d, 0.0)), float(status_manha.get("estresse", 50.0)))
	var peso_tarefas: float = 0.0
	var soma: float = 0.0
	var peso_contado: float = 0.0
	for t: Dictionary in tarefas_info:
		if t["disciplina"] != d:
			continue
		peso_tarefas += float(t["peso"])
		var e: Dictionary = tarefas[t["id"]]
		if e["entregue"]:
			soma += float(e["nota"]) * float(t["peso"])
			peso_contado += float(t["peso"])
	var peso_prova: float = 1.0 - peso_tarefas
	return snappedf((prova * peso_prova + soma) / maxf(peso_prova + peso_contado, 0.01), 0.1)


func prova_feita(d: String) -> bool:
	return notas.has(d)


## Média da saúde (estresse conta ao contrário: quanto menor, melhor).
func saude_media() -> float:
	var soma: float = 0.0
	for k: String in STATUS_NOMES:
		var v: float = float(status.get(k, 50.0))
		soma += (100.0 - v) if k == "estresse" else v
	return soma / STATUS_NOMES.size()


## Textos do botão do final no boletim (#58).
const FINAIS_BOLETIM: Dictionary = {
	"equilibrio": ["Equilíbrio", "Aprovado(a) em todas, sem destruir a saúde"],
	"ninguem_passa_sozinho": ["Ninguém passa sozinho", "Aprovado(a) em todas, com a Bia e o Tiago junto"],
	"bateria_baixa": ["Nota alta, bateria baixa", "Aprovado(a) em tudo, com saúde média abaixo de 40"],
	"quase_la": ["Quase lá", "Uma disciplina ficou para o próximo semestre"],
	"recomeco": ["Recomeço", "Reprovar não é o fim"],
}


## Saúde média do semestre (média das noites) e eficiência média da agenda.
func saude_semestre() -> float:
	if saude_dias.is_empty():
		return saude_media()
	var soma: float = 0.0
	for v: Variant in saude_dias:
		soma += float(v)
	return soma / saude_dias.size()


func eficiencia_media() -> float:
	if eficiencias.is_empty():
		return 0.0
	var soma: float = 0.0
	for v: Variant in eficiencias:
		soma += float(v)
	return soma / eficiencias.size()


func semestre_acabou() -> bool:
	return notas.size() >= DISCIPLINAS.size() or dia > DIAS_DO_SEMESTRE


# ================================================================ história

## Resultado da Cena 48: guarda a escolha.
func registrar_cena_48(bia_fica: bool) -> void:
	variaveis["bia_ficou"] = bia_fica
	status["estresse"] = clampf(float(status["estresse"]) + (-4.0 if bia_fica else 6.0), 0.0, 100.0)


## Qual dos 5 finais o jogador ganha (regras do roteiro, data/dialogos.json > finais).
func escolher_final(aprovadas: int, total: int, saude_media: float) -> String:
	var passou_todas: bool = aprovadas >= total
	if passou_todas and bool(variaveis.get("bia_ficou", false)) and bool(variaveis.get("tiago_ajudado", false)):
		return "ninguem_passa_sozinho"
	if passou_todas and saude_media < 40.0:
		return "bateria_baixa"       # Narrativas, cena 62: saúde média < 40
	if passou_todas:
		return "equilibrio"          # cena 59 pede ≥ 65; a equipe decidiu que 40 a 65 também é Equilíbrio
	if total - aprovadas == 1:
		return "quase_la"
	return "recomeco"


## ================================================================ avançar dias (partida mais curta)
## Dias com acontecimentos principais da história: o "Avançar dias" sempre para neles,
## para o jogador viver a cena. Os outros dias podem ser simulados repetindo a agenda.
const DIAS_DE_HISTORIA: Array[int] = [1, 2, 8, 21, 22, 32, 35, 36]


func dia_com_historia(d: int) -> bool:
	if DIAS_DE_HISTORIA.has(d) or d >= 36:
		return true
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogos.json"))
	if typeof(dados) == TYPE_DICTIONARY:
		for c: Dictionary in (dados as Dictionary)["cenas"]:
			var q: Dictionary = c.get("quando", {})
			if int(q.get("dia", -1)) == d and condicao_ok(q.get("se", {})) and not cenas_vistas.has(c["id"]):
				return true
	return false


## Próximo dia (depois de hoje) em que a história tem um acontecimento.
func proximo_dia_de_historia() -> int:
	var d: int = dia + 1
	while d < DIAS_DO_SEMESTRE and not dia_com_historia(d):
		d += 1
	return d


## Simula os dias até o próximo acontecimento da história, repetindo a agenda "modelo"
## (a que o jogador montou hoje). Os blocos de estudo giram entre as matérias e pegam o
## tópico mais fraco que a aula já deu. Cada dia passa pelas mesmas regras do jogo: os status
## mudam bloco a bloco, o estudo vira domínio, as tarefas andam, o personagem dorme 8 h
## e o esquecimento acontece. Devolve quantos dias passaram.
## Tópico que um estudante sensato estudaria na disciplina: o de menor domínio entre os que a
## aula já deu (até o tópico atual), de preferência com os pré-requisitos em dia.
func _topico_para_estudar(d: String) -> String:
	var lista: Array = ordem_topicos[d]
	var ate: int = lista.find(topico_da_aula(d))
	var melhor: String = topico_da_aula(d)
	var m: float = 9.0
	for i: int in range(ate + 1):
		var t: String = lista[i]
		var v: float = float(dominio_topico[t]) + (0.0 if fator_prerequisito(t) >= 0.8 else 0.5)
		if v < m:
			m = v
			melhor = t
	return melhor


func simular_dias(modelo: Array) -> int:
	var n: int = 0
	while not dia_com_historia(dia) and dia < DIAS_DO_SEMESTRE:
		agenda = []
		var libs: Array[String] = disciplinas_liberadas()
		var k_estudo: int = 0
		for it: Dictionary in modelo:
			var c: Dictionary = it.duplicate(true)
			# "Estudar um tópico" repetido: cada dia estuda a matéria que a aula está dando,
			# girando entre as disciplinas liberadas
			if str(c["id"]) == "estudar" and c.has("topico") and not libs.is_empty():
				c["topico"] = _topico_para_estudar(libs[(dia + k_estudo) % libs.size()])
				k_estudo += 1
			if c.has("tarefa"):
				var abertas: Array = tarefas_abertas()
				if abertas.is_empty():
					continue
				c["tarefa"] = str((abertas[0] as Dictionary)["id"])
			if cabe(str(c["id"]), int(c["inicio"])):
				agenda.append(c)
		# sem dinheiro, tira o que custa
		if custo_da_agenda() > dinheiro:
			agenda = agenda.filter(func(i: Dictionary) -> bool: return float(atividade(i["id"]).get("dinheiro", 0)) <= 0.0)
		comecar_dia()
		for b: int in range(BLOCOS_DO_DIA):
			bloco_atual = b
			var o: Dictionary = no_bloco(b)
			if o["tipo"] == "atividade" and int(o["inicio"]) == b:
				fracao_realizada[b] = clampf(rendimento_estudo(), 0.4, 1.0) if str(o["atividade"]["categoria"]) == "estudo" else 1.0
				if str(o["item"]["id"]) == "revisar":
					revisar_sem_minijogo()      # revisão automática das cartas vencidas
			passar_bloco(b, 1.0)
		fechar_dia()
		registrar_eficiencia(pontos_agenda / maxf(pontos_otimo, 0.1))
		dormir(8)
		n += 1
	return n


## Dia de exemplo para abrir a tela de fim do dia direto pelo "Testar telas".
func carregar_exemplo() -> void:
	agenda = [{"id": "estudar", "inicio": 6, "topico": "calc_funcoes"}, {"id": "almoco", "inicio": 10},
		{"id": "estudar", "inicio": 18, "topico": "log_algoritmos"}, {"id": "jantar", "inicio": 24}]
	status_manha = {"sono": 80.0, "nutricao": 62.0, "hidratacao": 70.0, "energia": 80.0, "estresse": 48.0}
	status = status_manha.duplicate()
	comecar_dia()
	for b: int in range(BLOCOS_DO_DIA):
		passar_bloco(b)
	fechar_dia()
