# Gestão de Estoque · Power Platform

Controle de estoque de ferramentas e materiais de uma área industrial. Os lançamentos são feitos num app em **Power Apps + SharePoint**, e a análise de consumo, pedidos e cobertura fica no **Power BI**.

> Versão de portfólio. Nomes de locais, listas e fontes de dados foram trocados ou removidos, os dados de exemplo são fictícios e, nas imagens, a marca da empresa, os nomes dos itens e os locais foram borrados.

**In English:** Inventory control for tools and materials in an industrial area: a Power Apps + SharePoint app for every transaction, with the balance backed by a movement ledger that is never edited, and Power BI for consumption, orders and days of coverage. Portfolio version: names, data sources and data were replaced or removed.

![Tela inicial do app](assets/screenshots/01-app-inicio.png)


## O desafio técnico

O saldo precisava ser confiável num banco sem transação. Separei o saldo atual de um livro de movimentações que não se altera: quando a movimentação grava e o saldo não, ela fica marcada como falha em vez de sumir, e o BI recalcula o saldo pelas movimentações e mostra qualquer divergência. Também liguei o BI ao app: cada pedido no relatório tem um link que abre o app direto naquele pedido.

---

## Sumário

- [O problema](#o-problema)
- [A solução](#a-solução)
- [Como funciona na prática](#como-funciona-na-prática)
- [Arquitetura](#arquitetura)
- [Decisões técnicas](#decisões-técnicas)
- [Tecnologias](#tecnologias)
- [Limitações conhecidas](#limitações-conhecidas)
- [Estrutura do repositório](#estrutura-do-repositório)
- [Autor](#autor)

---

## O problema

Ferramentas e materiais de uso diário ficam em vários pontos de estoque da área. Sem controle centralizado, era difícil responder perguntas simples:

- quanto tem de cada item em cada local?
- o que está abaixo do mínimo e ainda não foi pedido?
- o que foi pedido, já tem número de compra e quando chega?
- o saldo vai durar até o próximo pedido chegar?

## A solução

Dividi a solução em duas ferramentas, cada uma com um papel:

| Ferramenta | Papel |
|---|---|
| **App (Power Apps + SharePoint)** | Ferramenta operacional: retirada, devolução, transferência, ajuste, pedidos e recebimento |
| **BI (Power BI)** | Só consulta e análise: fila de pedidos por prioridade, consumo, cobertura em dias, desempenho de entrega e conferência de saldo |

O app não calcula indicador histórico e o BI não faz lançamento. Mantive essa separação de propósito.

## Como funciona na prática

1. O usuário entra no app pelo e-mail corporativo. O perfil vem da lista de acessos: **Administrador**, **Lançador** (por local) ou **Consulta**.
2. Na tela **Início**, vê o local selecionado: quantos itens estão em dia, quantos estão a caminho e quantos precisam ser pedidos, além das entregas previstas e dos pedidos atrasados.
3. Em **Estoque**, escolhe o item e registra a movimentação: retirar, devolver, transferir entre locais, ajustar a contagem ou lançar o saldo inicial.
4. Em **Pedidos**, abre uma necessidade com os itens e quantidades sugeridas. Quando a compra é aberta no ERP, registra o número do pedido e a previsão de entrega, e depois lança o recebimento, total ou parcial.
5. Em **Histórico**, consulta as movimentações e faz o estorno de um lançamento, com regras de prazo e permissão.
6. No **Power BI**, a gestão acompanha a fila de pedidos, o consumo, a cobertura e a conferência de saldo. Cada pedido no BI tem um link que abre direto no app.

Detalhes de cada tela em [`docs/funcionalidades.md`](docs/funcionalidades.md).

| BI · página Hoje | App no celular |
|---|---|
| ![BI](assets/screenshots/02-bi-hoje.png) | ![Celular](assets/screenshots/03-app-celular.png) |

O app se adapta ao tamanho da tela: menu lateral no computador e barra de abas embaixo no celular.

## Arquitetura

```mermaid
flowchart LR
    U([Lançadores e administradores]) --> APP[Power Apps<br/>6 telas]
    APP <-->|Patch · leitura| SP[(SharePoint<br/>itens · estoque · movimentações<br/>pedidos · cadastros · acessos)]
    APP -.->|e-mail → matrícula| FUNC[(Base de funcionários<br/>ativos)]
    T((timer 15 s)) -.->|relê e compara| SP
    SP --> PBI[Power BI<br/>fila · consumo · cobertura<br/>desempenho · conferência]
    PBI -->|link ?pedido=| APP
    G([Gestão]) --> PBI
```

Mais em [`docs/arquitetura.md`](docs/arquitetura.md).

## Decisões técnicas

**1. Saldo + livro de movimentações.** A lista de estoque guarda o saldo atual de cada item por local, e toda alteração gera uma linha imutável na lista de movimentações, com a quantidade e o efeito no saldo. O saldo serve pra consulta rápida no app, e o livro serve pra auditar.

**2. Conferência de saldo no BI.** O BI recalcula o saldo de cada item somando o efeito de todas as movimentações e compara com o saldo gravado. Qualquer diferença aparece na página de conferência. Assim, um erro de gravação não passa despercebido.

**3. Falha de gravação marcada, não escondida.** O SharePoint não tem transação. Se a movimentação grava mas o saldo não atualiza, a movimentação fica marcada como `FALHA_SALDO`: ela não entra na conferência e não pode ser estornada. O admin corrige com um ajuste de contagem. Na transferência, que grava duas metades (saída e entrada), se só uma metade gravar, ela também fica marcada e o saldo não muda.

**4. Estorno com regras.** Estorno não pode ser estornado. Uma movimentação com falha também não. O lançador só estorna os próprios lançamentos, dentro de um prazo em horas configurável, e o admin estorna qualquer um. O app também bloqueia o estorno que deixaria o saldo negativo e confere se já não existe um estorno gravado pra aquela movimentação.

**5. Situação calculada com o que está a caminho.** Pra cada item no local, o app calcula `Saldo + Pendente` (o que já foi pedido e ainda não chegou) contra o mínimo:
- **Em dia:** o saldo já cobre o mínimo.
- **A caminho:** o saldo não cobre, mas vai cobrir quando os pedidos chegarem.
- **Precisa pedir:** nem com os pedidos o mínimo é atingido. Nesse caso o app sugere a quantidade.

**6. Status do pedido derivado das linhas.** Um pedido tem várias linhas (itens), cada uma com o próprio status: NECESSIDADE, ABERTO, PARCIAL, ENTREGUE, ENCERRADO ou CANCELADO. O status do pedido não é gravado; o app calcula a partir das linhas. Assim, ele nunca fica inconsistente.

**7. Parâmetros no cadastro, não no código.** Lead time padrão, janela de "entrega próxima", dias pra cobrar uma necessidade sem pedido aberto e prazo do estorno ficam numa lista de parâmetros. O admin ajusta sem publicar o app de novo.

**8. Sincronização sem piscar.** Um timer de 15 s relê as listas e compara uma assinatura `ID:Modificado`; a tela só é atualizada se algo mudou. Se o acesso do usuário muda enquanto ele está no app, aparece um aviso ("agora você pode lançar em…").

**9. Fila de prioridade no BI.** Cada linha de pedido recebe uma prioridade (Crítica, Alta, Atenção ou Normal) conforme o atraso, se o item está zerado ou abaixo do mínimo, e há quantos dias a necessidade está sem pedido. A fila ordena por prioridade e tempo de espera, e cada pedido mostra o motivo e o próximo passo.

Mais detalhes em [`docs/desenvolvimento.md`](docs/desenvolvimento.md).

## Tecnologias

| Ferramenta | Como usei |
|---|---|
| **Power Apps** (canvas) | 6 telas, fórmulas nomeadas, layout responsivo pra celular e computador, deep link por parâmetro |
| **Power Fx** | `Patch` com checagem de `Errors()`, `GroupBy` pra montar os pedidos, coleções de sincronização |
| **SharePoint Online** | 6 listas: itens, estoque, movimentações, pedidos, cadastros e acessos |
| **Power BI** | 7 páginas, cerca de 110 medidas, além de colunas calculadas pra fila, situação e conferência |
| **Power Query** | Leitura das listas aceitando o nome de exibição ou o interno da coluna, com erro explícito se uma coluna essencial sumir |

## Limitações conhecidas

- Não existe transação no SharePoint. A consistência depende das marcações de falha e da conferência no BI, não de um rollback automático.
- O app precisa de conexão pra lançar.
- Não há valores financeiros, porque ainda não existe um campo de preço confiável.
- O status de compra depende de alguém registrar no app o número do pedido e a previsão do ERP. Não há integração direta.

## Estrutura do repositório

```
├── README.md
├── src/                      código anonimizado (veja src/README.md)
│   ├── powerapps/            telas do app em Power Fx (.pa.yaml)
│   └── powerbi/              medidas e colunas DAX e consultas Power Query
├── assets/screenshots/       telas do app e do BI (borradas)
├── docs/
│   ├── arquitetura.md        listas, perfis e sincronização
│   ├── funcionalidades.md    o que cada tela e página faz
│   ├── desenvolvimento.md    decisões técnicas com trechos de código
│   └── modelo-de-dados.md    listas e colunas
└── examples/
    └── dados_ficticios/      CSVs fictícios no formato das listas
```

Os arquivos originais (o app exportado e o arquivo do Power BI) não estão aqui, porque pertencem à empresa. O código em `src/` foi tirado deles, com conexões, endereços, e-mails e nomes trocados por valores genéricos.

## Autor

**Miguel Santos.** Estudante de Química Industrial e estagiário de Engenharia de Processos na indústria. Trabalho entre processo e dados, com Power Platform, Power BI e SQL.

Desenvolvi o app e o BI: modelo de dados, regras de movimentação e estorno, fluxo de pedidos e indicadores.

[LinkedIn](https://www.linkedin.com/in/miguellsantos) · [GitHub](https://github.com/miguelluan5210)
