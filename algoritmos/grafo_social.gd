class_name GrafoSocial
extends RefCounted
## Grafo de amizades (Storyboard #45 e #47).
##
## Cada pessoa é um vértice; cada amizade é uma aresta com peso de 0 a 1.
##  - Grupo de estudo = quem está ligado a você por amizades >= 0,5.
##    Achamos o grupo com BUSCA EM LARGURA (BFS) a partir de "voce", andando só
##    pelas arestas fortes. É a componente conexa acima do limiar.
##  - O estresse se espalha (DIFUSÃO): a cada passo, cada pessoa se aproxima do
##    estresse dos amigos:  estresse_i <- estresse_i + α · Σ peso_ij · (estresse_j - estresse_i)

const LIMIAR: float = 0.5
const ALFA: float = 0.15


## BFS: devolve a lista de pessoas do grupo (começando por "voce").
static func grupo(arestas: Dictionary, inicio: String = "voce") -> Array[String]:
	var visitados: Array[String] = [inicio]
	var fila: Array[String] = [inicio]
	while not fila.is_empty():
		var atual: String = fila.pop_front()
		for vizinho: String in vizinhos(arestas, atual):
			if not visitados.has(vizinho) and peso(arestas, atual, vizinho) >= LIMIAR:
				visitados.append(vizinho)
				fila.append(vizinho)
	return visitados


## Um passo de difusão do estresse. Devolve um dicionário novo (não mexe no original).
static func difundir(arestas: Dictionary, estresse: Dictionary) -> Dictionary:
	var novo: Dictionary = estresse.duplicate()
	for i: String in estresse:
		var soma: float = 0.0
		for j: String in vizinhos(arestas, i):
			if estresse.has(j):
				soma += peso(arestas, i, j) * (float(estresse[j]) - float(estresse[i]))
		novo[i] = clampf(float(estresse[i]) + ALFA * soma, 0.0, 100.0)
	return novo


## As arestas ficam num dicionário "a|b" -> peso (não-direcionado).
static func chave(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func peso(arestas: Dictionary, a: String, b: String) -> float:
	return float(arestas.get(chave(a, b), 0.0))


static func vizinhos(arestas: Dictionary, a: String) -> Array[String]:
	var r: Array[String] = []
	for k: String in arestas:
		var p: PackedStringArray = k.split("|")
		if p[0] == a:
			r.append(p[1])
		elif p[1] == a:
			r.append(p[0])
	return r
