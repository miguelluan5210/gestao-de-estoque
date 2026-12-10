# Modelo de dados

[← Voltar ao README](../README.md)

Seis listas do SharePoint. A chave de estoque é o par **local + item**. Os nomes de colunas abaixo foram levantados das gravações do app.

## lstItens: catálogo

`Title` (código do item, único e fixo), nome padronizado, `Descricao`, `CodCategoria`, `UnidadeMedida`, `LeadTimeDias`, código do material no ERP (opcional), `Ativo`.

## lstEstoque: saldo por local

| Coluna | Para que serve |
|---|---|
| `CodLocal`, `CodItem` | Local e item (o vínculo) |
| `Saldo` | Saldo atual |
| `EstoqueMinimo` | Mínimo daquele item naquele local |
| `DataUltimaMov` | Data da última movimentação |
| `Ativo` | Vínculo ativo |

## lstMovimentacoes: livro de movimentações

| Coluna | Para que serve |
|---|---|
| `Tipo` | SALDO_INICIAL, ENTRADA_PEDIDO, SAIDA_USO, DEVOLUCAO, TRANSF_SAIDA, TRANSF_ENTRADA, AJUSTE, ESTORNO |
| `CodLocal`, `CodItem` | Onde e o quê |
| `Quantidade`, `QtdEfeito` | Quantidade digitada e efeito no saldo (com sinal) |
| `QtdContada` | Contagem física, no ajuste |
| `SaldoAnterior`, `SaldoPosterior` | Saldo antes e depois |
| `CodSala`, `CodTurno` | Sala atendida e turno do lançamento |
| `CodLocalContraparte`, `IdTransferencia` | Outro local e ligação entre as duas metades de uma transferência |
| `IdLinhaPedido` | Linha de pedido recebida (entradas) |
| `IdMovOrigem`, `Estornada` | Ligação do estorno com a movimentação original |
| `StatusGravacao` | OK ou FALHA_SALDO |
| `DataHoraMov`, `Observacao` e dados do usuário | Quando, por quê e quem |

## lstPedidos: uma linha por item pedido

| Coluna | Para que serve |
|---|---|
| `CodPedido` | Agrupa as linhas de um mesmo pedido |
| `CodLocal`, `CodItem` | Pra onde e o quê |
| `QtdSolicitada`, `QtdRecebida` | Pedido × recebido |
| `Status` | NECESSIDADE, ABERTO, PARCIAL, ENTREGUE, ENCERRADO, CANCELADO |
| `NumeroRequisicao`, `NumeroPedido`, `Fornecedor` | Dados da compra no ERP |
| `DataNecessidade`, `DataAbertura`, `DataPrevista`, `DataEntrega`, `DataStatus` | Linha do tempo do pedido |
| `MotivoCancelamento`, `Observacao` e dados do solicitante e de quem abriu | Rastreio |

## lstCadastros: tabelas de apoio numa lista só

A coluna `Tipo` define o cadastro:

- **LOCAL:** com `SalasAtendidas` (lista separada por `;`)
- **SALA**
- **CATEGORIA**
- **TURNO:** com `HoraInicio` e `HoraFim`
- **PARAMETRO:** com `Valor`. São eles: `LEAD_TIME_PADRAO`, `DIAS_ENTREGA_PROXIMA`, `DIAS_NECESSIDADE_SEM_PEDIDO` e `HORAS_ESTORNO_PROPRIO`

Todos têm `Ordem` e `Ativo`.

## lstAcessos

`Email`, `Matricula`, `Perfil` (ADMIN / LANCADOR), `CodLocal` (`*` = todos), `Ativo`.

## Dados de exemplo

Em [`examples/dados_ficticios`](../examples/dados_ficticios) tem CSVs inventados no formato dessas listas (com parte das colunas).
