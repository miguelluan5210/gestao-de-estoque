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
    Agora = DateTimeZone.RemoveZone(DateTimeZone.SwitchZone(DateTimeZone.UtcNow(), FusoHorario)),
    // parâmetros do lstCadastros (mesmos códigos do app). valor inválido ou vazio cai no padrão do app
    Valor = (codigo as text, padrao as number) as number =>
        let
            Linhas = Table.SelectRows(Cad, each [Codigo] = codigo),
            Texto = if Table.IsEmpty(Linhas) then null else Linhas{0}[Valor],
            Numero = try Number.FromText(Text.Replace(Texto, ",", "."), "en-US") otherwise null
        in
            if Numero = null or Numero < 0 then padrao else Numero,
    Tabela = #table(
        type table [AtualizadoEm = datetime, Hoje = date, DiasEntregaProxima = number, DiasNecessidadeSemPedido = number, UrlApp = text, Fuso = number],
        {{Agora, DateTime.Date(Agora), Valor("DIAS_ENTREGA_PROXIMA", 7), Valor("DIAS_NECESSIDADE_SEM_PEDIDO", 5), URL_App, FusoHorario}}
    )
in
    Tabela
