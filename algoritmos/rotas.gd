class_name Rotas
extends RefCounted
## Rotas no campus com o algoritmo de Dijkstra.
##
## O campus é um GRAFO: cada local é um vértice e cada caminho entre dois locais é
## uma aresta com peso. O peso depende do tipo de rota:
##   - rota rápida:   peso = minutos de caminhada
##   - rota saudável: peso = minutos + λ · minutos no sol, com λ = 3 (prefere a sombra)
##   (no app Mapa: "Mais rápida" é λ = 0 e "Mais saudável" é λ = 3)
## Com chuva, os caminhos descobertos ficam 30% mais lentos e a rota é recalculada.
##
## Os locais e caminhos estão em data/campus.json.

const ARQUIVO: String = "res://data/campus.json"
const CASTIGO_SOL: float = 3.0      # λ: cada minuto no sol "pesa" 4 minutos na rota saudável
const CHUVA_MAIS_LENTO: float = 1.3
const AGUA_POR_MINUTO_SOL: float = 0.6
const AGUA_POR_MINUTO_SOMBRA: float = 0.15

var locais: Dictionary = {}      # id -> {nome, pos: Vector2, bebedouro}
var arestas: Array = []          # [{de, para, minutos, coberto}]
var vizinhos: Dictionary = {}    # id -> [{para, minutos, coberto}]


func _init() -> void:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if typeof(dados) != TYPE_DICTIONARY:
		push_error("Não consegui ler " + ARQUIVO)
		return
	for l: Dictionary in dados["locais"]:
		locais[l["id"]] = {"nome": l["nome"], "pos": Vector2(l["x"], l["y"]), "bebedouro": bool(l.get("bebedouro", false))}
		vizinhos[l["id"]] = []
	for a: Dictionary in dados["caminhos"]:
		arestas.append(a)
		# o grafo é não-direcionado: dá para ir e voltar pelo mesmo caminho
		vizinhos[a["de"]].append({"para": a["para"], "minutos": float(a["minutos"]), "coberto": bool(a["coberto"])})
		vizinhos[a["para"]].append({"para": a["de"], "minutos": float(a["minutos"]), "coberto": bool(a["coberto"])})


## Peso de uma aresta conforme o tipo de rota e o clima.
func peso(aresta: Dictionary, saudavel: bool, chovendo: bool) -> float:
	var minutos: float = aresta["minutos"]
	if chovendo and not aresta["coberto"]:
		minutos *= CHUVA_MAIS_LENTO
	if saudavel and not aresta["coberto"]:
		minutos += aresta["minutos"] * CASTIGO_SOL
	return minutos


## Dijkstra: menor caminho de "origem" até "destino".
## Devolve {caminho: [ids], minutos, agua, no_sol (minutos ao sol), bebedouros}.
func menor_caminho(origem: String, destino: String, saudavel: bool = false, chovendo: bool = false) -> Dictionary:
	var dist: Dictionary = {}       # melhor distância conhecida até cada local
	var anterior: Dictionary = {}   # de onde viemos (para montar o caminho no final)
	for id: String in locais:
		dist[id] = INF
	dist[origem] = 0.0

	var fila: FilaPrioridade = FilaPrioridade.new()
	fila.inserir(origem, 0.0)
	var visitados: Dictionary = {}

	while not fila.vazia():
		var atual: String = fila.remover()      # o local mais próximo ainda não fechado
		if visitados.has(atual):
			continue
		visitados[atual] = true
		if atual == destino:
			break
		for v: Dictionary in vizinhos[atual]:
			var nova: float = dist[atual] + peso(v, saudavel, chovendo)
			if nova < dist[v["para"]]:          # achamos um caminho melhor: "relaxa" a aresta
				dist[v["para"]] = nova
				anterior[v["para"]] = atual
				fila.inserir(v["para"], nova)

	if dist[destino] == INF:
		return {"caminho": [], "minutos": INF, "agua": 0.0, "no_sol": 0.0, "bebedouros": 0}

	# volta pelo "anterior" para montar o caminho
	var caminho: Array[String] = [destino]
	while caminho[0] != origem:
		caminho.push_front(anterior[caminho[0]])
	return _resumo(caminho, chovendo)


## Calcula tempo real, água perdida e bebedouros de um caminho já escolhido.
func _resumo(caminho: Array[String], chovendo: bool) -> Dictionary:
	var minutos: float = 0.0
	var no_sol: float = 0.0
	var agua: float = 0.0
	var bebedouros: int = 0
	for i: int in range(caminho.size() - 1):
		var a: Dictionary = _aresta(caminho[i], caminho[i + 1])
		var m: float = a["minutos"] * (CHUVA_MAIS_LENTO if chovendo and not a["coberto"] else 1.0)
		minutos += m
		if not a["coberto"]:
			no_sol += m
		agua += m * (AGUA_POR_MINUTO_SOMBRA if a["coberto"] or chovendo else AGUA_POR_MINUTO_SOL)
	for id: String in caminho:
		if locais[id]["bebedouro"]:
			bebedouros += 1
	return {"caminho": caminho, "minutos": minutos, "agua": agua, "no_sol": no_sol, "bebedouros": bebedouros}


func _aresta(a: String, b: String) -> Dictionary:
	for v: Dictionary in vizinhos[a]:
		if v["para"] == b:
			return v
	return {}
