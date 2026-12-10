# Arquitetura

[← Voltar ao README](../README.md)

## Peças

| Peça | Papel |
|---|---|
| Power Apps (canvas) | Lançamentos: movimentações, pedidos, recebimento, estorno e cadastros |
| SharePoint: 6 listas | `lstItens`, `lstEstoque`, `lstMovimentacoes`, `lstPedidos`, `lstCadastros`, `lstAcessos` |
| Base de funcionários ativos | Identifica o usuário (e-mail → nome e matrícula) |
| Power BI | Só leitura: fila de pedidos, consumo, cobertura, desempenho de entrega e conferência de saldo |

## Como uma movimentação é gravada

```mermaid
sequenceDiagram
    autonumber
    participant U as Lançador
    participant App as Power Apps
    participant M as lstMovimentacoes
    participant E as lstEstoque

    U->>App: confirma retirada / devolução / ajuste
    App->>M: Patch nova movimentação (StatusGravacao = OK)
    alt erro ao gravar a movimentação
        App-->>U: avisa, saldo não muda
    else gravou
        App->>E: Patch novo saldo
        alt erro ao gravar o saldo
            App->>M: marca FALHA_SALDO
            App-->>U: avisa pra chamar o administrador
        else gravou
            App-->>U: movimentação registrada
        end
    end
```

Na **transferência**, o app grava duas movimentações (`TRANSF_SAIDA` no local de origem e `TRANSF_ENTRADA` no destino) e depois os dois saldos. Se só uma das metades gravar, a que ficou é marcada como `FALHA_SALDO` e nenhum saldo muda.

## Ciclo de um pedido

```mermaid
stateDiagram-v2
    [*] --> NECESSIDADE: pedido criado no app
    NECESSIDADE --> ABERTO: nº do pedido no ERP + previsão
    ABERTO --> PARCIAL: recebimento parcial
    PARCIAL --> ENTREGUE: recebeu tudo
    ABERTO --> ENTREGUE: recebeu tudo
    PARCIAL --> ENCERRADO: encerrar saldo restante
    NECESSIDADE --> CANCELADO
    ABERTO --> CANCELADO
```

O status vale **por linha** (item) do pedido. O status do pedido inteiro é calculado a partir das linhas. Cada recebimento gera uma movimentação `ENTRADA_PEDIDO` no estoque do local.

## Perfis

| Perfil | Pode |
|---|---|
| Administrador | Tudo, inclusive cadastros, saldo inicial e estorno de qualquer lançamento |
| Lançador | Lançar nos locais liberados pra ele (ou em todos, com `*`). Estorna só os próprios lançamentos, dentro do prazo |
| Consulta | Ver estoque, pedidos e histórico |

Quem não está na lista de acessos é Consulta.

## Sincronização

- Cada tela tem um timer de 15 s que relê as listas em coleções separadas (`colSync*`).
- O app compara uma assinatura `ID:Modificado` e só troca a coleção da tela quando algo mudou.
- Os parâmetros (lead time padrão, prazos) são relidos junto com os cadastros.
- Se o perfil ou a permissão do usuário mudar, o app avisa na hora.

## Power BI

- **Fontes:** as listas do SharePoint, lidas pelo Power Query. A consulta aceita o nome de exibição ou o nome interno (`field_N`) de cada coluna. Se uma coluna essencial sumir, a atualização falha com erro em vez de mostrar números zerados.
- **Modelo:** listas de estoque, itens, movimentações e pedidos, tabela de locais, calendário e uma tabela de configuração com os parâmetros e a data de referência.
- **Páginas:** Hoje, Necessidades, Consumo, Desempenho, Conferência, Detalhe do pedido e uma dica (tooltip) de pedido.
- Cada pedido tem uma medida de link que monta a URL do app com `?pedido=<código>`. O app lê esse parâmetro e abre direto na tela de pedidos.
