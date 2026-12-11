-- =============================================
-- Descripcion: Extrae las ventas que sufrieron cambios entre dos posiciones
--              de RowVersion. Origen de la tabla de hechos [FactSales].
--              OrderDateKey se calcula con formato AAAAMMDD para enlazar
--              con [DimDate].[DateKey].
--              UnitPrice se toma del precio del titulo al momento de la
--              extraccion y SalesAmount = qty * price (medida derivada).
-- =============================================
CREATE PROCEDURE [dbo].[GetSalesChangeByRowVersion]
(
	 @startRow BIGINT
	,@endRow   BIGINT
)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT s.[stor_id]
	      ,s.[ord_num]
	      ,s.[title_id]
	      ,OrderDateKey = CONVERT(INT, CONVERT(CHAR(8), s.[ord_date], 112))
	      ,qty          = CONVERT(INT, s.[qty])
	      ,UnitPrice    = t.[price]
	      ,SalesAmount  = s.[qty] * t.[price]
	      ,s.[payterms]
	      ,OrderDate    = CONVERT(DATE, s.[ord_date])
	FROM [dbo].[sales]       AS s
	INNER JOIN [dbo].[titles] AS t ON (s.[title_id] = t.[title_id])
	WHERE s.[RowVersion] > CONVERT(ROWVERSION, @startRow)
	  AND s.[RowVersion] <= CONVERT(ROWVERSION, @endRow);
END
