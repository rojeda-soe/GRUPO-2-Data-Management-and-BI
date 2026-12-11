/*
 ==========================================================================
  Pubs (OLTP) - Procedimientos de extraccion incremental por RowVersion
  Requiere que las tablas de pubs ya tengan la columna [RowVersion]
  (publicada desde el proyecto PubsOLTP de la Semana 1).
  Cambie [pubs] por el nombre de su base OLTP si es diferente.
 ==========================================================================
*/
USE [pubs]
GO

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE OR ALTER PROCEDURE dbo.GetDatabaseRowVersion
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	set transaction isolation level read uncommitted
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT DBTS=(CONVERT(bigint, MIN_ACTIVE_ROWVERSION())-1);
END

GO

-- =============================================
-- Descripcion: Extrae las tiendas (y su descuento asociado) que sufrieron
--              cambios entre dos posiciones de RowVersion.
--              Origen de la dimension [DimStore] del PubsDW.
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GetStoresChangeByRowVersion]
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

GO

-- =============================================
-- Descripcion: Extrae los titulos que sufrieron cambios entre dos posiciones
--              de RowVersion. La editorial (publishers) se desnormaliza dentro
--              del titulo (se "absorbe"), igual que marca/categoria en producto.
--              Origen de la dimension [DimTitle] del PubsDW.
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GetTitleChangeByRowVersion]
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

GO

-- =============================================
-- Descripcion: Extrae los autores que sufrieron cambios entre dos posiciones
--              de RowVersion. Origen de la dimension [DimAuthor] del PubsDW.
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GetAuthorChangeByRowVersion]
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

GO

-- =============================================
-- Descripcion: Extrae las relaciones titulo-autor que sufrieron cambios entre
--              dos posiciones de RowVersion. Origen de la tabla puente
--              [BridgeTitleAuthor] del PubsDW (relacion muchos a muchos).
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GetTitleAuthorChangeByRowVersion]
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

GO

-- =============================================
-- Descripcion: Extrae las ventas que sufrieron cambios entre dos posiciones
--              de RowVersion. Origen de la tabla de hechos [FactSales].
--              OrderDateKey se calcula con formato AAAAMMDD para enlazar
--              con [DimDate].[DateKey].
--              UnitPrice se toma del precio del titulo al momento de la
--              extraccion y SalesAmount = qty * price (medida derivada).
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[GetSalesChangeByRowVersion]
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

GO
