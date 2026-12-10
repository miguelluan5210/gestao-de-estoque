let
    Fonte = SharePoint.Tables("https://empresa.sharepoint.com/sites/processos", [Implementation = "2.0", ViewMode = "All"]),
    Navegação = Fonte{[Title = "lstMovimentacoes"]}[Items],
    // nome de cada coluna na lista: usa o 1º que existir. O Tipo bate com a coluna de sistema "Tipo",
    // então no conector 2.0 ele vem como field_1 (igual na lstCadastros). Se uma coluna sumir (renomeada
    // ou apagada no SharePoint), a atualização para com erro em vez de mostrar a conferência errada
    Mapa = {
        {"IdMov", {"ID"}},
        {"Tipo", {"field_1", "Tipo"}},
        {"CodLocal", {"CodLocal", "field_2"}},
        {"CodItem", {"CodItem", "field_3"}},
        {"Quantidade", {"Quantidade", "field_4"}},
        {"QtdEfeito", {"QtdEfeito", "field_5"}},
        {"Estornada", {"Estornada", "field_14"}},
        {"NomeUsuario", {"NomeUsuario", "field_19"}},
        {"StatusGravacao", {"StatusGravacao", "field_21"}},
        {"DataHoraMov", {"DataHoraMov"}},
        {"CodSala", {"CodSala", "field_9"}},
        {"CodLocalContraparte", {"CodLocalContraparte", "field_10"}},
        {"CodTurno", {"CodTurno", "field_17"}}
    },
    Origem = List.Transform(Mapa, (c) =>
        let
            Achados = List.Select(c{1}, each Table.HasColumns(Navegação, _))
        in
            if List.IsEmpty(Achados)
            then error Error.Record("Coluna não encontrada", "A lista lstMovimentacoes não tem a coluna " & c{0} & ". Confira se ela foi renomeada ou apagada no SharePoint.", c{0})
            else Achados{0}),
    Colunas = Table.SelectColumns(Navegação, Origem),
    Renomeado = Table.RenameColumns(Colunas, List.Select(List.Zip({Origem, List.Transform(Mapa, each _{0})}), each _{0} <> _{1})),
    Tipos = Table.TransformColumnTypes(Renomeado, {{"IdMov", Int64.Type}, {"Tipo", type text}, {"CodLocal", type text}, {"CodItem", type text}, {"Quantidade", type number}, {"QtdEfeito", type number}, {"Estornada", type logical}, {"NomeUsuario", type text}, {"StatusGravacao", type text}, {"DataHoraMov", type datetime}, {"CodSala", type text}, {"CodLocalContraparte", type text}, {"CodTurno", type text}}),
    Textos = Table.TransformColumns(Tipos, {
        {"Tipo", each if _ = null then "" else Text.Upper(Text.Trim(_)), type text},
        {"CodLocal", each if _ = null then null else Text.Trim(_), type nullable text},
        {"CodItem", each if _ = null then null else Text.Trim(_), type nullable text},
        {"StatusGravacao", each if _ = null then "" else Text.Upper(Text.Trim(_)), type text},
        {"Estornada", each _ = true, type logical},
        {"QtdEfeito", each if _ = null then 0 else _, type number},
        {"CodSala", each if _ = null or Text.Trim(_) = "" then null else Text.Trim(_), type nullable text},
        {"CodLocalContraparte", each if _ = null or Text.Trim(_) = "" then null else Text.Trim(_), type nullable text},
        {"CodTurno", each if _ = null or Text.Trim(_) = "" then null else Text.Trim(_), type nullable text}
    }),
    // data/hora gravada com Now(): UTC -> Brasília
    HoraLocal = Table.TransformColumns(Textos, {{"DataHoraMov", each if _ = null then null else _ + #duration(0, FusoHorario, 0, 0), type nullable datetime}}),
    Chave = Table.AddColumn(HoraLocal, "ChaveEstoque", each (if [CodLocal] = null then "" else [CodLocal]) & "|" & (if [CodItem] = null then "" else [CodItem]), type text),
    // dia da movimentação (já em horário de Brasília): liga no calendário pro filtro de Período
    Dia = Table.AddColumn(Chave, "DataMov", each if [DataHoraMov] = null then null else DateTime.Date([DataHoraMov]), type nullable date),
    // rótulos pros gráficos (o código fica nas colunas Cod*; a sala só é informada em retirada/devolução)
    Sala = Table.AddColumn(Dia, "Sala", each if [CodSala] = null then "Sem sala" else [CodSala], type text),
    Turno = Table.AddColumn(Sala, "Turno", each if [CodTurno] = null then "Sem turno" else [CodTurno], type text)
in
    Turno
