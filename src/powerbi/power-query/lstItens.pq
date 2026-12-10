let
    Fonte = SharePoint.Tables("https://empresa.sharepoint.com/sites/processos", [Implementation = "2.0", ViewMode = "All"]),
    Navegação = Fonte{[Title = "lstItens"]}[Items],
    Colunas = Table.SelectColumns(Navegação, {"Title", "Nome", "CodCategoria", "UnidadeMedida", "CodigoSAP", "LeadTimeDias", "Ativo"}, MissingField.UseNull),
    Renomeado = Table.RenameColumns(Colunas, {{"Title", "CodItem"}, {"Nome", "NomeCadastro"}}),
    Tipos = Table.TransformColumnTypes(Renomeado, {{"CodItem", type text}, {"NomeCadastro", type text}, {"CodCategoria", type text}, {"UnidadeMedida", type text}, {"CodigoSAP", type text}, {"LeadTimeDias", type number}, {"Ativo", type logical}}),
    Codigos = Table.TransformColumns(Tipos, {{"CodItem", each if _ = null then null else Text.Trim(_), type nullable text}, {"CodCategoria", each if _ = null then null else Text.Trim(_), type nullable text}}),
    SemVazio = Table.SelectRows(Codigos, each [CodItem] <> null and [CodItem] <> ""),
    // relação exige código único: se tiver repetido fica o primeiro
    Unico = Table.Distinct(SemVazio, {"CodItem", Comparer.OrdinalIgnoreCase}),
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
    Categorias = Table.Distinct(Table.SelectRows(Cad, each [Tipo] = "CATEGORIA" and [Codigo] <> null), {"Codigo", Comparer.OrdinalIgnoreCase}),
    ComCategoria = Table.NestedJoin(Unico, {"CodCategoria"}, Categorias, {"Codigo"}, "Cat", JoinKind.LeftOuter),
    Expandido = Table.ExpandTableColumn(ComCategoria, "Cat", {"Nome"}, {"NomeCategoria"}),
    NomeItem = Table.AddColumn(Expandido, "NomeItem", each if [NomeCadastro] <> null and [NomeCadastro] <> "" then [NomeCadastro] else [CodItem], type text),
    Categoria = Table.AddColumn(NomeItem, "Categoria", each if [NomeCategoria] <> null and [NomeCategoria] <> "" then [NomeCategoria] else if [CodCategoria] <> null and [CodCategoria] <> "" then [CodCategoria] else "Sem categoria", type text),
    Final = Table.SelectColumns(Categoria, {"CodItem", "NomeItem", "CodCategoria", "Categoria", "UnidadeMedida", "CodigoSAP", "LeadTimeDias", "Ativo"})
in
    Final
