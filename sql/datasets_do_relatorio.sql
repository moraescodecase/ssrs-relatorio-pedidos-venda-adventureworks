/* =====================================================================
   Relatório paginado: Pedidos de Venda (AdventureWorks2019)
   Consultas T-SQL extraidas dos datasets do arquivo .rdl, para leitura e
   teste direto no SSMS (os parametros @... devem ser declarados antes).
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Dataset: Pedidos
-- ---------------------------------------------------------------------
-- Consulta evoluida: Pedidos de Venda por Grupo, Regiao, Data, Produto, Quantidade, Imposto, Frete e Valor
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
  AND SOH.OrderDate >= @DataInicial
  AND SOH.OrderDate <= @DataFinal
ORDER BY SOH.OrderDate DESC, SOH.SalesOrderID DESC, P.Name ASC;
GO

-- ---------------------------------------------------------------------
-- Dataset: Grupo
-- ---------------------------------------------------------------------
-- Consulta para listar todos os grupos disponiveis
SELECT DISTINCT T.[Group] AS Grupo
FROM Sales.SalesOrderHeader AS SOH
JOIN Sales.SalesTerritory AS T
  ON SOH.TerritoryID = T.TerritoryID
ORDER BY T.[Group];
GO

-- ---------------------------------------------------------------------
-- Dataset: Datas
-- ---------------------------------------------------------------------
-- Dataset dedicado aos filtros de Data Inicial e Data Final
SELECT
    MIN(OrderDate)                        AS Data_Minima,
    MAX(OrderDate)                        AS Data_Maxima,
    DATEADD(DAY, -30, MAX(OrderDate))     AS Data_Padrao_Inicial
FROM Sales.SalesOrderHeader;
GO

-- ---------------------------------------------------------------------
-- Dataset: Subtitulo
-- ---------------------------------------------------------------------
WITH Consulta AS (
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
WHERE Grupo IN (@Grupo);
GO
