-- =============================================
-- Descripcion: Extrae las relaciones titulo-autor que sufrieron cambios entre
--              dos posiciones de RowVersion. Origen de la tabla puente
--              [BridgeTitleAuthor] del PubsDW (relacion muchos a muchos).
-- =============================================
CREATE PROCEDURE [dbo].[GetTitleAuthorChangeByRowVersion]
(
	 @startRow BIGINT
	,@endRow   BIGINT
)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT ta.[title_id]
	      ,ta.[au_id]
	      ,ta.[au_ord]
	      ,ta.[royaltyper]
	FROM [dbo].[titleauthor] AS ta
	WHERE ta.[RowVersion] > CONVERT(ROWVERSION, @startRow)
	  AND ta.[RowVersion] <= CONVERT(ROWVERSION, @endRow);
END
