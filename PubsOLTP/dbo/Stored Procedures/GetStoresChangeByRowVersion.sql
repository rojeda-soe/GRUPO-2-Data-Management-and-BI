-- =============================================
-- Descripcion: Extrae las tiendas (y su descuento asociado) que sufrieron
--              cambios entre dos posiciones de RowVersion.
--              Origen de la dimension [DimStore] del PubsDW.
-- =============================================
CREATE PROCEDURE [dbo].[GetStoresChangeByRowVersion]
(
	 @startRow BIGINT
	,@endRow   BIGINT
)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT s.[stor_id]
	      ,s.[stor_name]
	      ,s.[stor_address]
	      ,s.[city]
	      ,s.[state]
	      ,s.[zip]
	      ,d.[discounttype]
	      ,d.[lowqty]
	      ,d.[highqty]
	      ,d.[discount]
	FROM [dbo].[stores]         AS s
	LEFT JOIN [dbo].[discounts] AS d ON (s.[stor_id] = d.[stor_id])
	WHERE (s.[RowVersion] > CONVERT(ROWVERSION, @startRow) AND s.[RowVersion] <= CONVERT(ROWVERSION, @endRow))
	   OR (d.[RowVersion] > CONVERT(ROWVERSION, @startRow) AND d.[RowVersion] <= CONVERT(ROWVERSION, @endRow));
END
