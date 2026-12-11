-- =============================================
-- Descripcion: Extrae los autores que sufrieron cambios entre dos posiciones
--              de RowVersion. Origen de la dimension [DimAuthor] del PubsDW.
-- =============================================
CREATE PROCEDURE [dbo].[GetAuthorChangeByRowVersion]
(
	 @startRow BIGINT
	,@endRow   BIGINT
)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT a.[au_id]
	      ,a.[au_fname]
	      ,a.[au_lname]
	      ,a.[phone]
	      ,a.[address]
	      ,a.[city]
	      ,a.[state]
	      ,a.[zip]
	      ,a.[contract]
	FROM [dbo].[authors] AS a
	WHERE a.[RowVersion] > CONVERT(ROWVERSION, @startRow)
	  AND a.[RowVersion] <= CONVERT(ROWVERSION, @endRow);
END
