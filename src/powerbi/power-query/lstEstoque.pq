let
    Fonte = SharePoint.Tables("https://empresa.sharepoint.com/sites/processos", [Implementation = "2.0", ViewMode = "All"]),
    Navegação = Fonte{[Title = "lstEstoque"]}[Items],
    // colunas essenciais: aceita o nome de exibição ou o interno (field_N). Se alguma sumir (renomeada ou
    // apagada no SharePoint), a atualização para com erro em vez de mostrar os números zerados
    Essenciais = {{"CodLocal", "field_1"}, {"CodItem", "field_2"}, {"EstoqueMinimo", "field_3"}, {"Saldo", "field_4"}},
    Conferida = List.Accumulate(Essenciais, Navegação, (t, c) =>
        if Table.HasColumns(t, c{0}) then t
        else if Table.HasColumns(t, c{1}) then Table.RenameColumns(t, {{c{1}, c{0}}})
        else error Error.Record("Coluna não encontrada", "A lista lstEstoque não tem a coluna " & c{0} & ". Confira se ela foi renomeada ou apagada no SharePoint.", c{0})),
    Colunas = Table.SelectColumns(Conferida, {"CodLocal", "CodItem", "EstoqueMinimo", "Saldo", "Ativo", "DataUltimaMov"}, MissingField.UseNull),
    Tipos = Table.TransformColumnTypes(Colunas, {{"CodLocal", type text}, {"CodItem", type text}, {"EstoqueMinimo", type number}, {"Saldo", type number}, {"Ativo", type logical}, {"DataUltimaMov", type datetime}}),
    // mesmo critério do app: Coalesce(Ativo, true)
    Ativos = Table.SelectRows(Tipos, each [Ativo] <> false),
    Codigos = Table.TransformColumns(Ativos, {{"CodLocal", each if _ = null then null else Text.Trim(_), type nullable text}, {"CodItem", each if _ = null then null else Text.Trim(_), type nullable text}}),
    // data de dia gravada com Today(): +12h antes de cortar a hora (mesmo critério das datas do pedido)
    SoDia = Table.TransformColumns(Codigos, {{"DataUltimaMov", each if _ = null then null else DateTime.Date(_ + #duration(0, 12, 0, 0)), type nullable date}}),
    Chave = Table.AddColumn(SoDia, "ChaveEstoque", each (if [CodLocal] = null then "" else [CodLocal]) & "|" & (if [CodItem] = null then "" else [CodItem]), type text)
in
    Chave
