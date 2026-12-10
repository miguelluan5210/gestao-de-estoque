let
    Fonte = SharePoint.Tables("https://empresa.sharepoint.com/sites/processos", [Implementation = "2.0", ViewMode = "All"]),
    Navegação = Fonte{[Title = "lstPedidos"]}[Items],
    // colunas essenciais: aceita o nome de exibição ou o interno (field_N). Se alguma sumir (renomeada ou
    // apagada no SharePoint), a atualização para com erro em vez de mostrar os números zerados
    Essenciais = {{"ID", "ID"}, {"CodPedido", "field_1"}, {"NumeroPedido", "field_2"}, {"Status", "field_4"}, {"CodLocal", "field_5"}, {"CodItem", "field_6"}, {"QtdSolicitada", "field_7"}, {"QtdRecebida", "field_8"}, {"DataNecessidade", "DataNecessidade"}, {"DataAbertura", "DataAbertura"}, {"DataPrevista", "DataPrevista"}, {"DataEntrega", "DataEntrega"}},
    Conferida = List.Accumulate(Essenciais, Navegação, (t, c) =>
        if Table.HasColumns(t, c{0}) then t
        else if Table.HasColumns(t, c{1}) then Table.RenameColumns(t, {{c{1}, c{0}}})
        else error Error.Record("Coluna não encontrada", "A lista lstPedidos não tem a coluna " & c{0} & ". Confira se ela foi renomeada ou apagada no SharePoint.", c{0})),
    Colunas = Table.SelectColumns(Conferida, {"ID", "CodPedido", "NumeroPedido", "NumeroRequisicao", "Status", "CodLocal", "CodItem", "QtdSolicitada", "QtdRecebida", "Fornecedor", "NomeSolicitante", "NomeAbertura", "DataNecessidade", "DataAbertura", "DataPrevista", "DataEntrega", "DataStatus"}, MissingField.UseNull),
    Renomeado = Table.RenameColumns(Colunas, {{"ID", "IdLinha"}}),
    Tipos = Table.TransformColumnTypes(Renomeado, {{"IdLinha", Int64.Type}, {"CodPedido", type text}, {"NumeroPedido", type text}, {"NumeroRequisicao", type text}, {"Status", type text}, {"CodLocal", type text}, {"CodItem", type text}, {"QtdSolicitada", type number}, {"QtdRecebida", type number}, {"Fornecedor", type text}, {"NomeSolicitante", type text}, {"NomeAbertura", type text}, {"DataNecessidade", type datetime}, {"DataAbertura", type datetime}, {"DataPrevista", type datetime}, {"DataEntrega", type datetime}, {"DataStatus", type datetime}}),
    Codigos = Table.TransformColumns(Tipos, {
        {"Status", each if _ = null then "" else Text.Upper(Text.Trim(_)), type text},
        {"CodLocal", each if _ = null then null else Text.Trim(_), type nullable text},
        {"CodItem", each if _ = null then null else Text.Trim(_), type nullable text}
    }),
    // data/hora gravada com Now(): UTC -> Brasília
    HoraLocal = Table.TransformColumns(Codigos, {
        {"DataNecessidade", each if _ = null then null else _ + #duration(0, FusoHorario, 0, 0), type nullable datetime},
        {"DataStatus", each if _ = null then null else _ + #duration(0, FusoHorario, 0, 0), type nullable datetime}
    }),
    // datas de dia (Today() / seletor de data): +12h antes de cortar a hora, assim o dia fica certo vindo em UTC ou em hora local
    SoDia = Table.TransformColumns(HoraLocal, {
        {"DataAbertura", each if _ = null then null else DateTime.Date(_ + #duration(0, 12, 0, 0)), type nullable date},
        {"DataPrevista", each if _ = null then null else DateTime.Date(_ + #duration(0, 12, 0, 0)), type nullable date},
        {"DataEntrega", each if _ = null then null else DateTime.Date(_ + #duration(0, 12, 0, 0)), type nullable date}
    }),
    DataPedido = Table.AddColumn(SoDia, "DataPedido", each if [DataNecessidade] = null then null else DateTime.Date([DataNecessidade]), type nullable date),
    Chave = Table.AddColumn(DataPedido, "ChaveEstoque", each (if [CodLocal] = null then "" else [CodLocal]) & "|" & (if [CodItem] = null then "" else [CodItem]), type text),
    // lstEstoque: saldo e mínimo atuais por local + item (mesmo critério do app: Coalesce(Ativo, true))
    Est0 = Fonte{[Title = "lstEstoque"]}[Items],
    Est1 = Table.SelectColumns(Est0, {"CodLocal", "CodItem", "EstoqueMinimo", "Saldo", "Ativo"}, MissingField.UseNull),
    Est2 = Table.SelectRows(Table.TransformColumnTypes(Est1, {{"CodLocal", type text}, {"CodItem", type text}, {"EstoqueMinimo", type number}, {"Saldo", type number}, {"Ativo", type logical}}), each [Ativo] <> false),
    Est3 = Table.AddColumn(Est2, "ChaveEstoque", each (if [CodLocal] = null then "" else Text.Trim([CodLocal])) & "|" & (if [CodItem] = null then "" else Text.Trim([CodItem])), type text),
    EstoquePorChave = Table.Group(Est3, {"ChaveEstoque"}, {{"SaldoLocal", each List.Sum([Saldo]), type nullable number}, {"MinimoLocal", each List.Max([EstoqueMinimo]), type nullable number}}),
    ComEstoque = Table.NestedJoin(Chave, {"ChaveEstoque"}, EstoquePorChave, {"ChaveEstoque"}, "Est", JoinKind.LeftOuter),
    Expandido = Table.ExpandTableColumn(ComEstoque, "Est", {"SaldoLocal", "MinimoLocal"}, {"SaldoLocal", "MinimoLocal"}),
    TiposFinais = Table.TransformColumnTypes(Expandido, {{"SaldoLocal", type number}, {"MinimoLocal", type number}})
in
    TiposFinais
