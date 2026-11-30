-- =============================================
-- Descripcion: Extrae los titulos que sufrieron cambios entre dos posiciones
--              de RowVersion. La editorial (publishers) se desnormaliza dentro
--              del titulo (se "absorbe"), igual que marca/categoria en producto.
--              Origen de la dimension [DimTitle] del PubsDW.
-- =============================================
CREATE PROCEDURE [dbo].[GetTitleChangeByRowVersion]
(
	 @startRow BIGINT
	,@endRow   BIGINT
)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT t.[title_id]
	      ,t.[title]
	      ,t.[type]
	      ,t.[pub_id]
	      ,p.[pub_name]
	      ,p.[city]    AS [pub_city]
	      ,p.[state]   AS [pub_state]
	      ,p.[country] AS [pub_country]
	      ,t.[price]
	      ,t.[advance]
	      ,t.[royalty]
	      ,t.[ytd_sales]
	      ,t.[notes]
	      ,CONVERT(DATE, t.[pubdate]) AS [pubdate]
	FROM [dbo].[titles]          AS t
	LEFT JOIN [dbo].[publishers] AS p ON (t.[pub_id] = p.[pub_id])
	WHERE (t.[RowVersion] > CONVERT(ROWVERSION, @startRow) AND t.[RowVersion] <= CONVERT(ROWVERSION, @endRow))
	   OR (p.[RowVersion] > CONVERT(ROWVERSION, @startRow) AND p.[RowVersion] <= CONVERT(ROWVERSION, @endRow));
END
