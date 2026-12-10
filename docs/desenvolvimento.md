# Desenvolvimento e decisões técnicas

[← Voltar ao README](../README.md)

Os trechos aqui são curtos e adaptados: o código completo do app e do BI não é publicado.

## 1. Situação de cada item no local

A situação é calculada numa fórmula nomeada, que leva em conta o que já está a caminho:

```powerfx
Pendente,   Sum(Filter(colPedLocal, CodItem = e.CodItem &&
                Status in ["NECESSIDADE", "ABERTO", "PARCIAL"]), QtdSolicitada - QtdRecebida),
Situacao,   If(EstoqueMinimo <= 0 || Saldo >= EstoqueMinimo, "OK",
               Saldo + Pendente >= EstoqueMinimo,           "AGUARDANDO",
               "PEDIR"),
Sugerido,   Max(1, EstoqueMinimo - Saldo - Pendente)
```

O mesmo critério está no BI (colunas `SituacaoItem` e `Pendente`). Assim, o app e o relatório mostram a mesma situação.

## 2. Gravação em duas etapas sem transação

O SharePoint não tem transação. Por isso, cada movimentação segue esta ordem:

1. Grava a movimentação com `StatusGravacao = "OK"`.
2. Confere `Errors()` da lista. Se falhou, avisa e para, e o saldo não muda.
3. Grava o novo saldo no estoque.
4. Se o saldo falhar, volta na movimentação e marca `FALHA_SALDO`.

```powerfx
Patch(lstEstoque, varEstMov, {Saldo: varSaldoAntMov + varEfeitoMov, DataUltimaMov: Today()});
If(!IsEmpty(Errors(lstEstoque)),
    Patch(lstMovimentacoes, varMovNova, {StatusGravacao: "FALHA_SALDO"});
    Notify("A movimentação foi gravada, mas o saldo NÃO atualizou. Avise o administrador.", NotificationType.Error)
)
```

A movimentação com falha não entra na conferência do BI e não pode ser estornada. O admin acerta o saldo com um ajuste de contagem, que fica registrado como uma movimentação normal.

## 3. Estorno com checagem antes de gravar

O botão de estorno só aparece liberado se uma fórmula nomeada (`nfBloqueioEstorno`) devolver texto vazio. Quando há bloqueio, ela devolve o motivo:

- é um estorno ou já foi estornada;
- tem falha de saldo;
- o perfil não permite estornar naquele local;
- o lançador não é o autor;
- passou do prazo em horas (parâmetro `HORAS_ESTORNO_PROPRIO`).

Na hora de gravar, o app ainda confere outras coisas:
- se já existe uma movimentação com `IdMovOrigem` apontando pra original (estorno gravado em que a marca não pegou);
- se o estorno não deixa o saldo negativo;
- na transferência, se a outra metade existe e está íntegra.

## 4. GroupBy com coluna interna do SharePoint

O código do pedido é uma coluna cujo nome interno é `field_1`, e o `GroupBy` perde o nome de exibição dela. A saída foi agrupar por uma cópia da coluna e devolver o código como coluna normal:

```powerfx
GroupBy(AddColumns(colPedLocal, CodGrupo, CodPedido), CodGrupo, Linhas)
```

## 5. Turno calculado pelo horário

O turno de cada lançamento vem do cadastro de turnos (`HoraInicio`/`HoraFim`), tratando o turno que vira a meia-noite. Se o cadastro estiver vazio ou inválido, cai num cálculo padrão pela hora.

## 6. Conferência de saldo no BI

```dax
SaldoMov  = SUMX(FILTER(lstMovimentacoes, [ChaveEstoque] = k && [StatusGravacao] <> "FALHA_SALDO"), [QtdEfeito])
DifSaldo  = lstEstoque[Saldo] - lstEstoque[SaldoMov]
TemDivergencia = ABS(lstEstoque[DifSaldo]) > 0.0001
```

Se o saldo gravado e o saldo recalculado pelo livro divergem, a página de conferência mostra o item. É a forma de pegar erro de gravação ou uma edição manual direto na lista.

## 7. Cobertura em dias

```dax
Cobertura (dias) = IF(NOT ISBLANK([Saldo atual]) && [Consumo médio/dia] > 0,
                      DIVIDE([Saldo atual], [Consumo médio/dia]))
```

O consumo considera as retiradas menos as devoluções (sem as estornadas), nos últimos 90 dias. Se o histórico ainda é menor que 90 dias, o BI divide pelos dias que existem. A cobertura é comparada com o lead time do item, e o resultado separa os itens que acabam antes de um pedido novo chegar e os que acabam antes, mas já têm pedido a caminho.

## 8. Power Query resistente a mudança no SharePoint

Coluna do SharePoint pode aparecer pelo nome de exibição ou pelo nome interno (`field_N`), dependendo de como foi criada. A consulta aceita os dois. Se uma coluna essencial sumir (renomeada ou apagada), a atualização para com erro em vez de mostrar indicador zerado sem ninguém perceber.

## O que eu faria em seguida

- Adicionar preço dos itens quando houver uma fonte confiável, pra ter valor em estoque e consumo em R$.
- Avaliar uma integração com o ERP pra puxar o status das compras sem digitação.
