class_name OrdemTopologica
extends RefCounted
## Ordem dos conteúdos com ORDENAÇÃO TOPOLÓGICA (algoritmo de Kahn).
##
## Cada tópico pode ter pré-requisitos (ex.: Limites depende de Funções).
## Isso forma um grafo direcionado sem ciclos (DAG). A ordenação topológica
## devolve uma ordem em que todo tópico vem DEPOIS dos seus pré-requisitos.
##
## Kahn: começa pelos tópicos sem pré-requisito; ao "estudar" um, tira ele da conta
## dos que dependem dele; quem ficar sem pendência entra na fila. O(V + E).
##
## Os tópicos estão em data/topicos.json.

const ARQUIVO: String = "res://data/topicos.json"


static func carregar() -> Dictionary:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return dados if typeof(dados) == TYPE_DICTIONARY else {}


## topicos = [{"id": "limites", "nome": "Limites", "requer": ["funcoes"]}, ...]
## Devolve a lista de ids em ordem, ou [] se houver ciclo (pré-requisitos impossíveis).
static func ordenar(topicos: Array) -> Array[String]:
	var pendentes: Dictionary = {}     # quantos pré-requisitos faltam para cada tópico
	var libera: Dictionary = {}        # tópico -> lista de tópicos que dependem dele
	for t: Dictionary in topicos:
		pendentes[t["id"]] = (t["requer"] as Array).size()
		libera[t["id"]] = []
	for t: Dictionary in topicos:
		for r: String in t["requer"]:
			libera[r].append(t["id"])

	var fila: Array[String] = []
	for t: Dictionary in topicos:          # mantém a ordem do arquivo entre empates
		if pendentes[t["id"]] == 0:
			fila.append(t["id"])

	var ordem: Array[String] = []
	while not fila.is_empty():
		var atual: String = fila.pop_front()
		ordem.append(atual)
		for prox: String in libera[atual]:
			pendentes[prox] -= 1
			if pendentes[prox] == 0:
				fila.append(prox)

	if ordem.size() != topicos.size():
		push_warning("Há um ciclo nos pré-requisitos.")
		return []
	return ordem


## Tópicos que o jogador já pode estudar (todos os pré-requisitos concluídos).
static func liberados(topicos: Array, concluidos: Array) -> Array[String]:
	var lista: Array[String] = []
	for t: Dictionary in topicos:
		if concluidos.has(t["id"]):
			continue
		var ok: bool = true
		for r: String in t["requer"]:
			if not concluidos.has(r):
				ok = false
		if ok:
			lista.append(t["id"])
	return lista
