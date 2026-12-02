class_name Mochila
extends RefCounted
## Melhor agenda do dia com PROGRAMAÇÃO DINÂMICA (problema da mochila 0/1).
##
## Cada atividade ocupa alguns blocos de 30 minutos ("peso") e vale alguns pontos
## ("valor"). O dia tem um número limitado de blocos livres ("capacidade").
## Queremos escolher as atividades que somam o MAIOR valor sem passar da capacidade.
##
## Tabela: dp[i][c] = melhor valor usando só as i primeiras atividades com c blocos.
##   dp[i][c] = max( dp[i-1][c],                          (não faz a atividade i)
##                   dp[i-1][c - blocos_i] + valor_i )     (faz a atividade i, se couber)
## Custo: O(n × capacidade).


## atividades = [{"nome": "Almoço completo", "blocos": 2, "valor": 22.0}, ...]
## Devolve {valor, escolhidas: [índices], tabela: dp, usados: blocos}
static func melhor_agenda(atividades: Array, capacidade: int) -> Dictionary:
	var n: int = atividades.size()
	var dp: Array = []
	for i: int in range(n + 1):
		var linha: Array = []
		linha.resize(capacidade + 1)
		linha.fill(0.0)
		dp.append(linha)

	for i: int in range(1, n + 1):
		var blocos: int = int(atividades[i - 1]["blocos"])
		var valor: float = float(atividades[i - 1]["valor"])
		for c: int in range(capacidade + 1):
			dp[i][c] = dp[i - 1][c]                                  # não faz
			if blocos <= c and dp[i - 1][c - blocos] + valor > dp[i][c]:
				dp[i][c] = dp[i - 1][c - blocos] + valor             # faz

	# reconstrução: anda de trás para frente vendo quais atividades entraram
	var escolhidas: Array[int] = []
	var c2: int = capacidade
	for i: int in range(n, 0, -1):
		if dp[i][c2] != dp[i - 1][c2]:
			escolhidas.push_front(i - 1)
			c2 -= int(atividades[i - 1]["blocos"])

	return {"valor": dp[n][capacidade], "escolhidas": escolhidas, "tabela": dp, "usados": capacidade - c2}


## Soma o valor de uma agenda qualquer (por exemplo, a que o jogador montou).
static func valor_de(atividades: Array, indices: Array) -> float:
	var total: float = 0.0
	for i: int in indices:
		total += float(atividades[i]["valor"])
	return total


## MOCHILA MULTIDIMENSIONAL (Semana de Provas, Storyboard #53).
## Cada atividade gasta 3 recursos ao mesmo tempo: tempo (blocos), energia e dinheiro.
## Com poucas atividades (8), dá para testar TODAS as combinações (2^8 = 256) e ficar
## com a de maior valor que respeita os três limites. É a busca exaustiva: garante o ótimo.
## itens = [{"valor": float, "custos": [tempo, energia, dinheiro]}], limites = [tempo, energia, dinheiro]
## Devolve {valor, escolhidas: [índices]}
static func melhor_multidimensional(itens: Array, limites: Array) -> Dictionary:
	var n: int = itens.size()
	var melhor: float = 0.0
	var melhor_mascara: int = 0
	for mascara: int in range(1 << n):
		var gasto: Array[float] = [0.0, 0.0, 0.0]
		var valor: float = 0.0
		for i: int in range(n):
			if mascara & (1 << i):
				for r: int in range(3):
					gasto[r] += float(itens[i]["custos"][r])
				valor += float(itens[i]["valor"])
		if gasto[0] <= float(limites[0]) and gasto[1] <= float(limites[1]) and gasto[2] <= float(limites[2]) and valor > melhor:
			melhor = valor
			melhor_mascara = mascara
	var escolhidas: Array[int] = []
	for i: int in range(n):
		if melhor_mascara & (1 << i):
			escolhidas.append(i)
	return {"valor": melhor, "escolhidas": escolhidas}
