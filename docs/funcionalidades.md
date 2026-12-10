# Funcionalidades

[← Voltar ao README](../README.md)

## App

### Início
- Local selecionado, com a opção de trocar.
- Situação dos itens no local: em dia, a caminho e precisam ser pedidos.
- "Precisa de atenção": itens críticos com a quantidade sugerida pra pedir.
- Próximas entregas, pedidos atrasados e necessidades paradas sem número de compra.

### Estoque
- Lista dos itens do local, com busca e situação de cada um.
- Detalhe do item: saldo, mínimo, pendente, próxima previsão e últimas movimentações.
- Ações: **Retirar**, **Devolver**, **Transferir** pra outro local, **Ajustar contagem** e **Saldo inicial**. O saldo inicial é só pro admin e só quando o saldo é zero.
- Na retirada, o app registra a sala atendida, conforme as salas que aquele local atende. Também grava o turno, calculado pelo horário com base nos turnos cadastrados.

### Pedidos e Novo pedido
- Novo pedido com várias linhas (itens e quantidades) e data de necessidade.
- Registro do número do pedido no ERP e da data prevista de entrega.
- Recebimento total ou parcial por linha, que gera a entrada no estoque.
- Encerrar o saldo restante de uma linha ou cancelar uma linha ou o pedido inteiro.
- Grupos na lista: atrasados, sem número de compra, a caminho e concluídos nos últimos 90 dias.
- Aviso de quantos pedidos estão atrasados direto no menu.

### Histórico
- Movimentações por local, com filtro de tipo: retiradas, devoluções, entradas, transferências, ajustes, saldo inicial e estornos.
- Indicação visual de movimentação estornada ou com falha de saldo.
- **Estorno** com motivo e as regras de bloqueio (prazo, autor, saldo negativo, estorno já existente).

### Cadastros (admin)
- **Itens:** código único, nome padronizado, categoria, unidade, lead time e código do material no ERP (opcional).
- **Vínculo item × local** com o estoque mínimo daquele local, e a opção de copiar os vínculos de outro local.
- **Tabelas:** locais (com as salas que cada um atende), salas, categorias, turnos e parâmetros.
- **Acessos:** e-mail, perfil e local.

## Power BI

| Página | O que mostra |
|---|---|
| Hoje | Fila de pedidos por prioridade, críticos, chegadas próximas e atrasos |
| Necessidades | Itens abaixo do mínimo, zerados e abaixo do mínimo sem pedido |
| Consumo | Retiradas e devoluções no período, consumo de 90 dias, consumo médio por dia e cobertura em dias |
| Desempenho | Entregas no prazo, atraso médio, tempo até abrir a compra e prazo do fornecedor |
| Conferência | Divergências entre o saldo gravado e o saldo recalculado pelas movimentações, falhas de saldo, ajustes e estornos |
| Detalhe do pedido | Etapas do pedido, prioridade, motivo, próximo passo e link pra abrir no app |

A **cobertura em dias** é o saldo dividido pelo consumo médio diário (retiradas menos devoluções) dos últimos 90 dias. Essa cobertura é comparada com o lead time do item, e o BI destaca o que acaba antes de um pedido novo chegar.
