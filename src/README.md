# src/ — código anonimizado

Aqui está o código do projeto, tirado direto dos arquivos que uso no trabalho. Troquei por valores genéricos tudo que identifica a empresa: endereços do SharePoint, servidores, bancos, nomes de tabelas, listas e views, e-mails, IDs de listas e conexões, códigos de sala, numeração dos fornos e nomes de fornecedores. A lógica está igual à original.

## Por onde começar

- `powerbi/medidas.dax`: `Cobertura (dias)` e `Situação da cobertura`, que calculam se o saldo dura até o pedido chegar
- `powerbi/medidas.dax`: `Abaixo do mínimo sem pedido` e `Divergências de saldo`, a conferência entre o saldo e o livro de movimentações
- `powerapps/scrNovoPedido.pa.yaml` e `scrEstoque.pa.yaml`: as gravações com `Patch` que mantêm o saldo e o histórico juntos

## powerapps/

Telas do app em Power Fx (.pa.yaml).

- `App.pa.yaml`: configuração geral, paleta e fórmulas nomeadas
- `scrCadastros.pa.yaml`: cadastro de itens, locais e parâmetros
- `scrEstoque.pa.yaml`: saldo por item e local, entradas e saídas
- `scrHistorico.pa.yaml`: histórico de movimentações
- `scrInicio.pa.yaml`: tela inicial e resumo
- `scrNovoPedido.pa.yaml`: abertura de pedido
- `scrPedidos.pa.yaml`: acompanhamento dos pedidos

## powerbi/

Medidas e colunas DAX e consultas Power Query.

- `colunas-calculadas.dax`: colunas calculadas do modelo
- `medidas.dax`: todas as medidas, separadas por tabela
- `power-query/`: uma consulta por tabela do modelo, com as fontes e os tratamentos

O código não roda sozinho: depende das listas, do banco e das conexões da empresa, que não estão aqui.
