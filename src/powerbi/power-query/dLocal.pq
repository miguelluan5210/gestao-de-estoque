let
    Fonte = SharePoint.Tables("https://empresa.sharepoint.com/sites/processos", [Implementation = "2.0", ViewMode = "All"]),
    // lstCadastros: no conector 2.0 o Tipo aparece como field_1 e o Title como Codigo
    Cad0 = Fonte{[Title = "lstCadastros"]}[Items],
    Cad1 = Table.SelectColumns(Cad0, {"field_1", "Codigo", "Nome", "Valor", "Ordem", "SalasAtendidas"}, MissingField.UseNull),
    Cad = Table.TransformColumns(Table.RenameColumns(Cad1, {{"field_1", "Tipo"}}), {
        {"Tipo", each if _ = null then null else Text.Upper(Text.Trim(Text.From(_))), type nullable text},
        {"Codigo", each if _ = null then null else Text.Trim(Text.From(_)), type nullable text},
        {"Nome", each if _ = null then null else Text.Trim(Text.From(_)), type nullable text},
        {"Valor", each if _ = null then null else Text.Trim(Text.From(_)), type nullable text},
        {"SalasAtendidas", each if _ = null then null else Text.From(_), type nullable text}
    }),
    // lstEstoque: saldo e mínimo atuais por local + item (mesmo critério do app: Coalesce(Ativo, true))
    Est0 = Fonte{[Title = "lstEstoque"]}[Items],
    Est1 = Table.SelectColumns(Est0, {"CodLocal", "CodItem", "EstoqueMinimo", "Saldo", "Ativo"}, MissingField.UseNull),
    Est2 = Table.SelectRows(Table.TransformColumnTypes(Est1, {{"CodLocal", type text}, {"CodItem", type text}, {"EstoqueMinimo", type number}, {"Saldo", type number}, {"Ativo", type logical}}), each [Ativo] <> false),
    Est3 = Table.AddColumn(Est2, "ChaveEstoque", each (if [CodLocal] = null then "" else Text.Trim([CodLocal])) & "|" & (if [CodItem] = null then "" else Text.Trim([CodItem])), type text),
    Ped0 = Fonte{[Title = "lstPedidos"]}[Items],
    LocaisPedidos = List.Transform(Table.SelectColumns(Ped0, {"CodLocal"}, MissingField.UseNull)[CodLocal], each if _ = null then null else Text.Trim(Text.From(_))),
    LocaisEstoque = List.Transform(Est3[CodLocal], each if _ = null then null else Text.Trim(_)),
    // locais cadastrados como LOCAL + os que aparecem nos pedidos e no estoque
    Cadastrados = Table.Distinct(Table.SelectRows(Cad, each [Tipo] = "LOCAL" and [Codigo] <> null and [Codigo] <> ""), {"Codigo", Comparer.OrdinalIgnoreCase}),
    Codigos = List.Distinct(List.Select(List.Combine({Cadastrados[Codigo], LocaisPedidos, LocaisEstoque}), each _ <> null and _ <> ""), Comparer.OrdinalIgnoreCase),
    Tabela = #table(type table [CodLocal = text], List.Transform(Codigos, each {_})),
    ComCadastro = Table.NestedJoin(Tabela, {"CodLocal"}, Cadastrados, {"Codigo"}, "Cad", JoinKind.LeftOuter),
    Expandido = Table.ExpandTableColumn(ComCadastro, "Cad", {"Nome", "Ordem", "SalasAtendidas"}, {"NomeCadastro", "Ordem", "SalasAtendidas"}),
    Local = Table.AddColumn(Expandido, "Local", each if [NomeCadastro] <> null and [NomeCadastro] <> "" then [NomeCadastro] else [CodLocal], type text),
    Final = Table.SelectColumns(Local, {"CodLocal", "Local", "Ordem", "SalasAtendidas"}),
    Tipos = Table.TransformColumnTypes(Final, {{"Ordem", type number}, {"SalasAtendidas", type text}})
in
    Tipos
