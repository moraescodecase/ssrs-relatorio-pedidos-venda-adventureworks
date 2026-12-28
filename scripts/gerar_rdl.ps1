$ErrorActionPreference = "Stop"
$root = "."
$logoBytes = [System.IO.File]::ReadAllBytes("$root\assets\logo_infnet_ssrs.png")
$logoB64   = [System.Convert]::ToBase64String($logoBytes)

$rdlPath = Join-Path $root "Pedidos_de_Venda_AdventureWorks.rdl"

# Helper to build header cell XML
function New-HeaderCell {
  param([string]$Name, [string]$Text, [string]$Align = "Left")
@"
                    <TablixCell>
                      <CellContents>
                        <Textbox Name="$Name">
                          <CanGrow>true</CanGrow>
                          <KeepTogether>true</KeepTogether>
                          <Paragraphs>
                            <Paragraph>
                              <TextRuns>
                                <TextRun>
                                  <Value>$Text</Value>
                                  <Style>
                                    <FontFamily>Segoe UI</FontFamily>
                                    <FontSize>9pt</FontSize>
                                    <FontWeight>Bold</FontWeight>
                                    <Color>#FFFFFF</Color>
                                  </Style>
                                </TextRun>
                              </TextRuns>
                              <Style>
                                <TextAlign>$Align</TextAlign>
                              </Style>
                            </Paragraph>
                          </Paragraphs>
                          <Style>
                            <Border>
                              <Color>#173865</Color>
                              <Style>Solid</Style>
                            </Border>
                            <BackgroundColor>#213664</BackgroundColor>
                            <VerticalAlign>Middle</VerticalAlign>
                            <PaddingLeft>4pt</PaddingLeft>
                            <PaddingRight>4pt</PaddingRight>
                            <PaddingTop>4pt</PaddingTop>
                            <PaddingBottom>4pt</PaddingBottom>
                          </Style>
                        </Textbox>
                      </CellContents>
                    </TablixCell>
"@
}

function New-TotalCell {
  param([string]$Name, [string]$Expr, [string]$Align = "Right", [string]$Format = "")
  $fmtXml = if ($Format) { "<Format>$Format</Format>" } else { "" }
  $cultXml = if ($Format -match '\$') { "<rd:FormatSymbolCulture>en-US</rd:FormatSymbolCulture>" } else { "" }
@"
                    <TablixCell>
                      <CellContents>
                        <Textbox Name="$Name">
                          <CanGrow>true</CanGrow>
                          <KeepTogether>true</KeepTogether>
                          <Paragraphs>
                            <Paragraph>
                              <TextRuns>
                                <TextRun>
                                  <Value>$Expr</Value>
                                  <Style>
                                    <FontFamily>Segoe UI</FontFamily>
                                    <FontSize>8.5pt</FontSize>
                                    <FontWeight>Bold</FontWeight>
                                    <Color>#213664</Color>
                                    $fmtXml
                                  </Style>
                                </TextRun>
                              </TextRuns>
                              <Style>
                                <TextAlign>$Align</TextAlign>
                              </Style>
                            </Paragraph>
                          </Paragraphs>
                          <Style>
                            <Border>
                              <Color>#8FA7D6</Color>
                              <Style>Solid</Style>
                            </Border>
                            <BottomBorder>
                              <Color>#156EB7</Color>
                              <Style>Solid</Style>
                              <Width>1.5pt</Width>
                            </BottomBorder>
                            <BackgroundColor>#D9E4F4</BackgroundColor>
                            <VerticalAlign>Middle</VerticalAlign>
                            <PaddingLeft>4pt</PaddingLeft>
                            <PaddingRight>4pt</PaddingRight>
                            <PaddingTop>3pt</PaddingTop>
                            <PaddingBottom>3pt</PaddingBottom>
                            $cultXml
                          </Style>
                        </Textbox>
                      </CellContents>
                    </TablixCell>
"@
}

function New-DetailCell {
  param([string]$Name, [string]$Expr, [string]$Align = "Left", [string]$Format = "", [bool]$Bold = $false)
  $fmtXml  = if ($Format) { "<Format>$Format</Format>" } else { "" }
  $boldXml = if ($Bold) { "<FontWeight>SemiBold</FontWeight><Color>#213664</Color>" } else { "<Color>#202020</Color>" }
  $cultXml = if ($Format -match '\$') { "<rd:FormatSymbolCulture>en-US</rd:FormatSymbolCulture>" } else { "" }
@"
                    <TablixCell>
                      <CellContents>
                        <Textbox Name="$Name">
                          <CanGrow>true</CanGrow>
                          <KeepTogether>true</KeepTogether>
                          <Paragraphs>
                            <Paragraph>
                              <TextRuns>
                                <TextRun>
                                  <Value>$Expr</Value>
                                  <Style>
                                    <FontFamily>Segoe UI</FontFamily>
                                    <FontSize>8.5pt</FontSize>
                                    $boldXml
                                    $fmtXml
                                  </Style>
                                </TextRun>
                              </TextRuns>
                              <Style>
                                <TextAlign>$Align</TextAlign>
                              </Style>
                            </Paragraph>
                          </Paragraphs>
                          <Style>
                            <Border>
                              <Color>#D9E2EC</Color>
                              <Style>Solid</Style>
                            </Border>
                            <BackgroundColor>=IIf(RowNumber(Nothing) Mod 2 = 0, "#F4F7FC", "#FFFFFF")</BackgroundColor>
                            <VerticalAlign>Middle</VerticalAlign>
                            <PaddingLeft>4pt</PaddingLeft>
                            <PaddingRight>4pt</PaddingRight>
                            <PaddingTop>2.5pt</PaddingTop>
                            <PaddingBottom>2.5pt</PaddingBottom>
                            $cultXml
                          </Style>
                        </Textbox>
                      </CellContents>
                    </TablixCell>
"@
}

$hdrCells = @(
  (New-HeaderCell "HdrRegiao"       "Região"             "Left"),
  (New-HeaderCell "HdrDataPedido"   "Data Pedido"        "Center"),
  (New-HeaderCell "HdrCodPedido"    "Cód. Pedido"        "Center"),
  (New-HeaderCell "HdrProduto"      "Produto"            "Left"),
  (New-HeaderCell "HdrQtdProdutos"  "Qtd. Produtos"      "Right"),
  (New-HeaderCell "HdrValorProd"    "Valor por Produto"  "Right"),
  (New-HeaderCell "HdrValorImposto" "Valor de Imposto"   "Right"),
  (New-HeaderCell "HdrValorFrete"   "Valor de Frete"     "Right"),
  (New-HeaderCell "HdrValorTotal"   "Valor Total"        "Right")
) -join "`n"

$totCells = @(
  (New-TotalCell "TotLabel"        "Total Geral:"                            "Left"),
  (New-TotalCell "TotBlank1"       ""                                        "Center"),
  (New-TotalCell "TotBlank2"       "=CountDistinct(Fields!Cod_Pedido.Value) &amp; &quot; pedidos&quot;" "Center"),
  (New-TotalCell "TotBlank3"       "=CountRows() &amp; &quot; itens&quot;"   "Left"),
  (New-TotalCell "TotQtdProdutos"  "=Sum(Fields!Quantidade_Produtos.Value)"  "Right" "#,0"),
  (New-TotalCell "TotValorProd"    "=Sum(Fields!Valor_Produto.Value)"        "Right" "'$'#,0.00;('$'#,0.00)"),
  (New-TotalCell "TotValorImposto" "=Sum(Fields!Valor_Imposto.Value)"        "Right" "'$'#,0.00;('$'#,0.00)"),
  (New-TotalCell "TotValorFrete"   "=Sum(Fields!Valor_Frete.Value)"          "Right" "'$'#,0.00;('$'#,0.00)"),
  (New-TotalCell "TotValorTotal"   "=Sum(Fields!Valor.Value)"                "Right" "'$'#,0.00;('$'#,0.00)")
) -join "`n"

$detCells = @(
  (New-DetailCell "Regiao"              "=Fields!Regiao.Value"              "Left"),
  (New-DetailCell "Data_Pedido"         "=Fields!Data_Pedido.Value"         "Center" "dd/MM/yyyy"),
  (New-DetailCell "Cod_Pedido"          "=Fields!Cod_Pedido.Value"          "Center"),
  (New-DetailCell "Produto"             "=Fields!Produto.Value"             "Left"),
  (New-DetailCell "Quantidade_Produtos" "=Fields!Quantidade_Produtos.Value" "Right"  "#,0"),
  (New-DetailCell "Valor_Produto"       "=Fields!Valor_Produto.Value"       "Right"  "'$'#,0.00;('$'#,0.00)"),
  (New-DetailCell "Valor_Imposto"       "=Fields!Valor_Imposto.Value"       "Right"  "'$'#,0.00;('$'#,0.00)"),
  (New-DetailCell "Valor_Frete"         "=Fields!Valor_Frete.Value"         "Right"  "'$'#,0.00;('$'#,0.00)"),
  (New-DetailCell "Valor"               "=Fields!Valor.Value"               "Right"  "'$'#,0.00;('$'#,0.00)" $true)
) -join "`n"

$rdlXml = @"
<?xml version="1.0" encoding="utf-8"?>
<Report MustUnderstand="df" xmlns="http://schemas.microsoft.com/sqlserver/reporting/2016/01/reportdefinition" xmlns:rd="http://schemas.microsoft.com/SQLServer/reporting/reportdesigner" xmlns:df="http://schemas.microsoft.com/sqlserver/reporting/2016/01/reportdefinition/defaultfontfamily">
  <df:DefaultFontFamily>Segoe UI</df:DefaultFontFamily>
  <AutoRefresh>0</AutoRefresh>
  <DataSources>
    <DataSource Name="AdventureWorks">
      <ConnectionProperties>
        <DataProvider>SQL</DataProvider>
        <ConnectString>Data Source=localhost;Initial Catalog=AdventureWorks</ConnectString>
        <IntegratedSecurity>true</IntegratedSecurity>
      </ConnectionProperties>
      <rd:SecurityType>Integrated</rd:SecurityType>
      <rd:DataSourceID>c517ebca-5913-4b98-aa33-dbc8822805d6</rd:DataSourceID>
    </DataSource>
  </DataSources>
  <DataSets>
    <DataSet Name="Pedidos">
      <Query>
        <DataSourceName>AdventureWorks</DataSourceName>
        <QueryParameters>
          <QueryParameter Name="@Grupo">
            <Value>=Parameters!Grupo.Value</Value>
          </QueryParameter>
          <QueryParameter Name="@DataInicial">
            <Value>=Parameters!DataInicial.Value</Value>
          </QueryParameter>
          <QueryParameter Name="@DataFinal">
            <Value>=Parameters!DataFinal.Value</Value>
          </QueryParameter>
        </QueryParameters>
        <CommandText>-- Consulta evoluida: Pedidos de Venda por Grupo, Regiao, Data, Produto, Quantidade, Imposto, Frete e Valor
-- Rateio proporcional de Imposto, Frete e TotalDue pelo LineTotal/SubTotal evita duplicacao (fan-out) nos totais
SELECT
    T.[Group]                                                                           AS Grupo,
    T.Name                                                                              AS Regiao,
    YEAR(SOH.OrderDate)                                                                 AS Ano,
    MONTH(SOH.OrderDate)                                                                AS Mes,
    SOH.OrderDate                                                                       AS Data_Pedido,
    SOH.SalesOrderID                                                                    AS Cod_Pedido,
    P.Name                                                                              AS Produto,
    SOD.OrderQty                                                                        AS Quantidade_Produtos,
    CAST(SOD.LineTotal AS DECIMAL(18,4))                                                AS Valor_Produto,
    CAST(SOH.TaxAmt   * (SOD.LineTotal / NULLIF(SOH.SubTotal, 0)) AS DECIMAL(18,4))     AS Valor_Imposto,
    CAST(SOH.Freight  * (SOD.LineTotal / NULLIF(SOH.SubTotal, 0)) AS DECIMAL(18,4))     AS Valor_Frete,
    CAST(SOH.TotalDue * (SOD.LineTotal / NULLIF(SOH.SubTotal, 0)) AS DECIMAL(18,4))     AS Valor
FROM Sales.SalesOrderHeader AS SOH
JOIN Sales.SalesTerritory   AS T   ON SOH.TerritoryID  = T.TerritoryID
JOIN Sales.SalesOrderDetail AS SOD ON SOH.SalesOrderID = SOD.SalesOrderID
JOIN Production.Product     AS P   ON SOD.ProductID    = P.ProductID
WHERE 1 = 1
  AND T.[Group] IN (@Grupo)
  AND SOH.OrderDate &gt;= @DataInicial
  AND SOH.OrderDate &lt;= @DataFinal
ORDER BY SOH.OrderDate DESC, SOH.SalesOrderID DESC, P.Name ASC;</CommandText>
      </Query>
      <Fields>
        <Field Name="Grupo"><DataField>Grupo</DataField><rd:TypeName>System.String</rd:TypeName></Field>
        <Field Name="Regiao"><DataField>Regiao</DataField><rd:TypeName>System.String</rd:TypeName></Field>
        <Field Name="Ano"><DataField>Ano</DataField><rd:TypeName>System.Int32</rd:TypeName></Field>
        <Field Name="Mes"><DataField>Mes</DataField><rd:TypeName>System.Int32</rd:TypeName></Field>
        <Field Name="Data_Pedido"><DataField>Data_Pedido</DataField><rd:TypeName>System.DateTime</rd:TypeName></Field>
        <Field Name="Cod_Pedido"><DataField>Cod_Pedido</DataField><rd:TypeName>System.Int32</rd:TypeName></Field>
        <Field Name="Produto"><DataField>Produto</DataField><rd:TypeName>System.String</rd:TypeName></Field>
        <Field Name="Quantidade_Produtos"><DataField>Quantidade_Produtos</DataField><rd:TypeName>System.Int16</rd:TypeName></Field>
        <Field Name="Valor_Produto"><DataField>Valor_Produto</DataField><rd:TypeName>System.Decimal</rd:TypeName></Field>
        <Field Name="Valor_Imposto"><DataField>Valor_Imposto</DataField><rd:TypeName>System.Decimal</rd:TypeName></Field>
        <Field Name="Valor_Frete"><DataField>Valor_Frete</DataField><rd:TypeName>System.Decimal</rd:TypeName></Field>
        <Field Name="Valor"><DataField>Valor</DataField><rd:TypeName>System.Decimal</rd:TypeName></Field>
      </Fields>
    </DataSet>
    <DataSet Name="Grupo">
      <Query>
        <DataSourceName>AdventureWorks</DataSourceName>
        <CommandText>-- Consulta para listar todos os grupos disponiveis
SELECT DISTINCT T.[Group] AS Grupo
FROM Sales.SalesOrderHeader AS SOH
JOIN Sales.SalesTerritory AS T
  ON SOH.TerritoryID = T.TerritoryID
ORDER BY T.[Group];</CommandText>
      </Query>
      <Fields>
        <Field Name="Grupo"><DataField>Grupo</DataField><rd:TypeName>System.String</rd:TypeName></Field>
      </Fields>
    </DataSet>
    <DataSet Name="Datas">
      <Query>
        <DataSourceName>AdventureWorks</DataSourceName>
        <CommandText>-- Dataset dedicado aos filtros de Data Inicial e Data Final
SELECT
    MIN(OrderDate)                        AS Data_Minima,
    MAX(OrderDate)                        AS Data_Maxima,
    DATEADD(DAY, -30, MAX(OrderDate))     AS Data_Padrao_Inicial
FROM Sales.SalesOrderHeader;</CommandText>
      </Query>
      <Fields>
        <Field Name="Data_Minima"><DataField>Data_Minima</DataField><rd:TypeName>System.DateTime</rd:TypeName></Field>
        <Field Name="Data_Maxima"><DataField>Data_Maxima</DataField><rd:TypeName>System.DateTime</rd:TypeName></Field>
        <Field Name="Data_Padrao_Inicial"><DataField>Data_Padrao_Inicial</DataField><rd:TypeName>System.DateTime</rd:TypeName></Field>
      </Fields>
    </DataSet>
    <DataSet Name="Subtitulo">
      <Query>
        <DataSourceName>AdventureWorks</DataSourceName>
        <QueryParameters>
          <QueryParameter Name="@Grupo">
            <Value>=Parameters!Grupo.Value</Value>
          </QueryParameter>
          <QueryParameter Name="@DataInicial">
            <Value>=Parameters!DataInicial.Value</Value>
          </QueryParameter>
          <QueryParameter Name="@DataFinal">
            <Value>=Parameters!DataFinal.Value</Value>
          </QueryParameter>
        </QueryParameters>
        <CommandText>WITH Consulta AS (
    SELECT DISTINCT T.[Group] AS Grupo
    FROM Sales.SalesOrderHeader AS SOH
    JOIN Sales.SalesTerritory AS T
      ON SOH.TerritoryID = T.TerritoryID
)
SELECT
    'Análise do(s) grupo(s): ' + STRING_AGG(Grupo, '; ') WITHIN GROUP (ORDER BY Grupo)
    + '  |  Período: ' + CONVERT(VARCHAR(10), @DataInicial, 103)
    + ' a ' + CONVERT(VARCHAR(10), @DataFinal, 103) AS subtitulo
FROM Consulta
WHERE Grupo IN (@Grupo);</CommandText>
      </Query>
      <Fields>
        <Field Name="subtitulo"><DataField>subtitulo</DataField><rd:TypeName>System.String</rd:TypeName></Field>
      </Fields>
    </DataSet>
  </DataSets>
  <ReportSections>
    <ReportSection>
      <Body>
        <ReportItems>
          <!-- Barra superior de acento Azul Institucional Infnet -->
          <Rectangle Name="RectTopAccent">
            <KeepTogether>true</KeepTogether>
            <Top>0in</Top>
            <Left>0in</Left>
            <Height>0.06in</Height>
            <Width>10.1in</Width>
            <Style>
              <Border><Style>None</Style></Border>
              <BackgroundColor>#156EB7</BackgroundColor>
            </Style>
          </Rectangle>
          <!-- Logo Oficial do Instituto Infnet -->
          <Image Name="ImgLogoInfnet">
            <Source>Embedded</Source>
            <Value>LogoInfnet</Value>
            <Sizing>FitProportional</Sizing>
            <Top>0.14in</Top>
            <Left>0in</Left>
            <Height>0.62in</Height>
            <Width>2.45in</Width>
            <ZIndex>1</ZIndex>
            <Style>
              <Border><Style>None</Style></Border>
            </Style>
          </Image>
          <!-- Titulo Principal -->
          <Textbox Name="TxtTitulo">
            <CanGrow>true</CanGrow>
            <KeepTogether>true</KeepTogether>
            <Paragraphs>
              <Paragraph>
                <TextRuns>
                  <TextRun>
                    <Value>Pedidos de Venda</Value>
                    <Style>
                      <FontFamily>Segoe UI</FontFamily>
                      <FontSize>20pt</FontSize>
                      <FontWeight>Bold</FontWeight>
                      <Color>#213664</Color>
                    </Style>
                  </TextRun>
                </TextRuns>
                <Style>
                  <TextAlign>Right</TextAlign>
                </Style>
              </Paragraph>
            </Paragraphs>
            <Top>0.12in</Top>
            <Left>2.6in</Left>
            <Height>0.38in</Height>
            <Width>7.5in</Width>
            <ZIndex>2</ZIndex>
            <Style>
              <Border><Style>None</Style></Border>
              <PaddingLeft>2pt</PaddingLeft>
              <PaddingRight>2pt</PaddingRight>
              <PaddingTop>2pt</PaddingTop>
              <PaddingBottom>2pt</PaddingBottom>
            </Style>
          </Textbox>
          <!-- Subtitulo Dinamico (Grupos + Periodo) -->
          <Textbox Name="TxtSubtitulo">
            <CanGrow>true</CanGrow>
            <KeepTogether>true</KeepTogether>
            <Paragraphs>
              <Paragraph>
                <TextRuns>
                  <TextRun>
                    <Value>=First(Fields!subtitulo.Value, "Subtitulo")</Value>
                    <Style>
                      <FontFamily>Segoe UI</FontFamily>
                      <FontSize>9.5pt</FontSize>
                      <FontWeight>SemiBold</FontWeight>
                      <Color>#5C5C61</Color>
                    </Style>
                  </TextRun>
                </TextRuns>
                <Style>
                  <TextAlign>Right</TextAlign>
                </Style>
              </Paragraph>
            </Paragraphs>
            <Top>0.52in</Top>
            <Left>2.6in</Left>
            <Height>0.26in</Height>
            <Width>7.5in</Width>
            <ZIndex>3</ZIndex>
            <Style>
              <Border><Style>None</Style></Border>
              <PaddingLeft>2pt</PaddingLeft>
              <PaddingRight>2pt</PaddingRight>
              <PaddingTop>2pt</PaddingTop>
              <PaddingBottom>2pt</PaddingBottom>
            </Style>
          </Textbox>
          <!-- Linha divisoria do cabecalho -->
          <Line Name="LineHeaderDivider">
            <Top>0.85in</Top>
            <Left>0in</Left>
            <Height>0in</Height>
            <Width>10.1in</Width>
            <ZIndex>4</ZIndex>
            <Style>
              <Border>
                <Color>#156EB7</Color>
                <Style>Solid</Style>
                <Width>2pt</Width>
              </Border>
            </Style>
          </Line>
          <!-- Tabela Principal com 9 colunas -->
          <Tablix Name="TablixPedidos">
            <TablixBody>
              <TablixColumns>
                <TablixColumn><Width>1.05in</Width></TablixColumn>
                <TablixColumn><Width>0.95in</Width></TablixColumn>
                <TablixColumn><Width>0.85in</Width></TablixColumn>
                <TablixColumn><Width>2.25in</Width></TablixColumn>
                <TablixColumn><Width>0.90in</Width></TablixColumn>
                <TablixColumn><Width>1.05in</Width></TablixColumn>
                <TablixColumn><Width>1.00in</Width></TablixColumn>
                <TablixColumn><Width>0.95in</Width></TablixColumn>
                <TablixColumn><Width>1.10in</Width></TablixColumn>
              </TablixColumns>
              <TablixRows>
                <TablixRow>
                  <Height>0.32in</Height>
                  <TablixCells>
$hdrCells
                  </TablixCells>
                </TablixRow>
                <TablixRow>
                  <Height>0.28in</Height>
                  <TablixCells>
$totCells
                  </TablixCells>
                </TablixRow>
                <TablixRow>
                  <Height>0.24in</Height>
                  <TablixCells>
$detCells
                  </TablixCells>
                </TablixRow>
              </TablixRows>
            </TablixBody>
            <TablixColumnHierarchy>
              <TablixMembers>
                <TablixMember /><TablixMember /><TablixMember />
                <TablixMember /><TablixMember /><TablixMember />
                <TablixMember /><TablixMember /><TablixMember />
              </TablixMembers>
            </TablixColumnHierarchy>
            <TablixRowHierarchy>
              <TablixMembers>
                <TablixMember>
                  <KeepWithGroup>After</KeepWithGroup>
                  <RepeatOnNewPage>true</RepeatOnNewPage>
                  <FixedData>true</FixedData>
                </TablixMember>
                <TablixMember>
                  <KeepWithGroup>After</KeepWithGroup>
                  <RepeatOnNewPage>true</RepeatOnNewPage>
                  <FixedData>true</FixedData>
                </TablixMember>
                <TablixMember>
                  <Group Name="Details" />
                </TablixMember>
              </TablixMembers>
            </TablixRowHierarchy>
            <RepeatColumnHeaders>true</RepeatColumnHeaders>
            <DataSetName>Pedidos</DataSetName>
            <Top>0.98in</Top>
            <Left>0in</Left>
            <Height>0.84in</Height>
            <Width>10.1in</Width>
            <ZIndex>5</ZIndex>
            <Style>
              <Border><Style>None</Style></Border>
            </Style>
          </Tablix>
        </ReportItems>
        <Height>1.95in</Height>
        <Style />
      </Body>
      <Width>10.1in</Width>
      <Page>
        <PageFooter>
          <Height>0.35in</Height>
          <PrintOnFirstPage>true</PrintOnFirstPage>
          <PrintOnLastPage>true</PrintOnLastPage>
          <ReportItems>
            <Line Name="LineFooter">
              <Top>0.03in</Top>
              <Left>0in</Left>
              <Height>0in</Height>
              <Width>10.1in</Width>
              <Style>
                <Border>
                  <Color>#CBD5E1</Color>
                  <Style>Solid</Style>
                  <Width>1pt</Width>
                </Border>
              </Style>
            </Line>
            <Textbox Name="TxtFooterLeft">
              <CanGrow>true</CanGrow>
              <KeepTogether>true</KeepTogether>
              <Paragraphs>
                <Paragraph>
                  <TextRuns>
                    <TextRun>
                      <Value>Instituto Infnet • Engenharia de Dados • @moraescodecase (DR3 — TP2)</Value>
                      <Style>
                        <FontFamily>Segoe UI</FontFamily>
                        <FontSize>8pt</FontSize>
                        <Color>#5C5C61</Color>
                      </Style>
                    </TextRun>
                  </TextRuns>
                  <Style />
                </Paragraph>
              </Paragraphs>
              <Top>0.08in</Top>
              <Left>0in</Left>
              <Height>0.22in</Height>
              <Width>6.5in</Width>
              <ZIndex>1</ZIndex>
              <Style><Border><Style>None</Style></Border></Style>
            </Textbox>
            <Textbox Name="TxtFooterRight">
              <CanGrow>true</CanGrow>
              <KeepTogether>true</KeepTogether>
              <Paragraphs>
                <Paragraph>
                  <TextRuns>
                    <TextRun>
                      <Value>="Emitido em " &amp; Format(Globals!ExecutionTime, "dd/MM/yyyy HH:mm") &amp; "  |  Página " &amp; Globals!PageNumber &amp; " de " &amp; Globals!TotalPages</Value>
                      <Style>
                        <FontFamily>Segoe UI</FontFamily>
                        <FontSize>8pt</FontSize>
                        <FontWeight>SemiBold</FontWeight>
                        <Color>#213664</Color>
                      </Style>
                    </TextRun>
                  </TextRuns>
                  <Style><TextAlign>Right</TextAlign></Style>
                </Paragraph>
              </Paragraphs>
              <Top>0.08in</Top>
              <Left>6.6in</Left>
              <Height>0.22in</Height>
              <Width>3.5in</Width>
              <ZIndex>2</ZIndex>
              <Style><Border><Style>None</Style></Border></Style>
            </Textbox>
          </ReportItems>
          <Style />
        </PageFooter>
        <PageHeight>8.5in</PageHeight>
        <PageWidth>11in</PageWidth>
        <LeftMargin>0.45in</LeftMargin>
        <RightMargin>0.45in</RightMargin>
        <TopMargin>0.4in</TopMargin>
        <BottomMargin>0.4in</BottomMargin>
        <Style />
      </Page>
    </ReportSection>
  </ReportSections>
  <ReportParameters>
    <ReportParameter Name="Grupo">
      <DataType>String</DataType>
      <DefaultValue>
        <DataSetReference>
          <DataSetName>Grupo</DataSetName>
          <ValueField>Grupo</ValueField>
        </DataSetReference>
      </DefaultValue>
      <Prompt>Grupo</Prompt>
      <ValidValues>
        <DataSetReference>
          <DataSetName>Grupo</DataSetName>
          <ValueField>Grupo</ValueField>
          <LabelField>Grupo</LabelField>
        </DataSetReference>
      </ValidValues>
      <MultiValue>true</MultiValue>
    </ReportParameter>
    <ReportParameter Name="DataInicial">
      <DataType>DateTime</DataType>
      <DefaultValue>
        <DataSetReference>
          <DataSetName>Datas</DataSetName>
          <ValueField>Data_Padrao_Inicial</ValueField>
        </DataSetReference>
      </DefaultValue>
      <Prompt>Data Inicial</Prompt>
    </ReportParameter>
    <ReportParameter Name="DataFinal">
      <DataType>DateTime</DataType>
      <DefaultValue>
        <DataSetReference>
          <DataSetName>Datas</DataSetName>
          <ValueField>Data_Maxima</ValueField>
        </DataSetReference>
      </DefaultValue>
      <Prompt>Data Final</Prompt>
    </ReportParameter>
  </ReportParameters>
  <ReportParametersLayout>
    <GridLayoutDefinition>
      <NumberOfColumns>3</NumberOfColumns>
      <NumberOfRows>1</NumberOfRows>
      <CellDefinitions>
        <CellDefinition>
          <ColumnIndex>0</ColumnIndex>
          <RowIndex>0</RowIndex>
          <ParameterName>Grupo</ParameterName>
        </CellDefinition>
        <CellDefinition>
          <ColumnIndex>1</ColumnIndex>
          <RowIndex>0</RowIndex>
          <ParameterName>DataInicial</ParameterName>
        </CellDefinition>
        <CellDefinition>
          <ColumnIndex>2</ColumnIndex>
          <RowIndex>0</RowIndex>
          <ParameterName>DataFinal</ParameterName>
        </CellDefinition>
      </CellDefinitions>
    </GridLayoutDefinition>
  </ReportParametersLayout>
  <EmbeddedImages>
    <EmbeddedImage Name="LogoInfnet">
      <MIMEType>image/png</MIMEType>
      <ImageData>$logoB64</ImageData>
    </EmbeddedImage>
  </EmbeddedImages>
  <rd:ReportUnitType>Inch</rd:ReportUnitType>
  <rd:ReportID>f28e41a0-c00d-461a-8b62-459e03e27168</rd:ReportID>
</Report>
"@

# Save UTF-8 with BOM (standard for SSRS .rdl)
$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText($rdlPath, $rdlXml, $utf8Bom)

# Validate well-formed XML
[xml]$check = Get-Content $rdlPath -Raw -Encoding UTF8
Write-Output ("RDL gerado e validado como XML: {0} ({1} bytes)" -f $rdlPath, (Get-Item $rdlPath).Length)
Write-Output ("DataSets: " + (($check.Report.DataSets.DataSet | ForEach-Object { $_.Name }) -join ", "))
Write-Output ("Parameters: " + (($check.Report.ReportParameters.ReportParameter | ForEach-Object { $_.Name }) -join ", "))
Write-Output ("EmbeddedImages: " + (($check.Report.EmbeddedImages.EmbeddedImage | ForEach-Object { $_.Name }) -join ", "))
