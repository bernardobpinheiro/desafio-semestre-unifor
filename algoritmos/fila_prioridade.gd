class_name FilaPrioridade
extends RefCounted
## Heap mínimo (fila de prioridade).
## Sempre devolve primeiro o item com a MENOR prioridade.
## Usada no Dijkstra (menor distância primeiro) e para ordenar tarefas pelo prazo.
##
## O heap é guardado num Array: o item i tem os filhos 2i+1 e 2i+2, e o pai (i-1)/2.
## Inserir e remover custam O(log n).

var _itens: Array = []   # cada item é [prioridade, valor]


func tamanho() -> int:
	return _itens.size()


func vazia() -> bool:
	return _itens.is_empty()


## Coloca um valor na fila com a prioridade dada.
func inserir(valor: Variant, prioridade: float) -> void:
	_itens.append([prioridade, valor])
	_subir(_itens.size() - 1)


## Olha o item de menor prioridade sem tirar da fila.
func topo() -> Variant:
	return null if vazia() else _itens[0][1]


## Tira e devolve o valor de menor prioridade.
func remover() -> Variant:
	if vazia():
		return null
	var menor: Variant = _itens[0][1]
	var ultimo: Array = _itens.pop_back()
	if not vazia():
		_itens[0] = ultimo
		_descer(0)
	return menor


## Sobe o item enquanto ele for menor que o pai.
func _subir(i: int) -> void:
	while i > 0:
		var pai: int = (i - 1) / 2
		if _itens[i][0] >= _itens[pai][0]:
			break
		_trocar(i, pai)
		i = pai


## Desce o item enquanto algum filho for menor que ele.
func _descer(i: int) -> void:
	var n: int = _itens.size()
	while true:
		var menor: int = i
		var esq: int = 2 * i + 1
		var dir: int = 2 * i + 2
		if esq < n and _itens[esq][0] < _itens[menor][0]:
			menor = esq
		if dir < n and _itens[dir][0] < _itens[menor][0]:
			menor = dir
		if menor == i:
			return
		_trocar(i, menor)
		i = menor


func _trocar(a: int, b: int) -> void:
	var tmp: Array = _itens[a]
	_itens[a] = _itens[b]
	_itens[b] = tmp


## Exemplo de uso fora do Dijkstra: tarefas ordenadas pelo prazo (dia de entrega).
## tarefas = [{"nome": "Lista de Cálculo", "prazo": 12}, ...]
static func ordenar_por_prazo(tarefas: Array) -> Array:
	var fila: FilaPrioridade = FilaPrioridade.new()
	for t: Dictionary in tarefas:
		fila.inserir(t, float(t["prazo"]))
	var ordem: Array = []
	while not fila.vazia():
		ordem.append(fila.remover())
	return ordem
