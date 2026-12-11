/*
 ==========================================================================
  PubsDW - Script de creacion del Data Warehouse (modelo estrella)
  Grupo 2 - Data Management and Business Intelligence
  Orden de ejecucion: 01 -> 02 -> 03 -> 04
 ==========================================================================
*/
USE [master]
GO
IF DB_ID(N'PubsDW') IS NULL
	CREATE DATABASE [PubsDW] COLLATE Modern_Spanish_CI_AS;
GO
USE [PubsDW]
GO

/****** Objeto: Security/schemas/staging.sql ******/
-- Area de ensayo (staging): tablas "cache" sin PK ni indices donde el ETL
-- deposita temporalmente los registros existentes que sufrieron cambios,
-- antes de sincronizarlos (merge) con las tablas finales del warehouse.
CREATE SCHEMA [staging]
    AUTHORIZATION [dbo];
GO

/****** Objeto: Tables/dbo/DimDate.sql ******/
-- Dimension de analisis de tiempo (no usa llave subrogada IDENTITY).
-- DateKey con formato AAAAMMDD. DateKey = 0 representa "fecha desconocida".
CREATE TABLE [dbo].[DimDate]
(
	[DateKey]           [int]          NOT NULL CONSTRAINT [PK_DimDate] PRIMARY KEY,
	[FullDate]          [date]         NOT NULL,
	[DayNumberOfWeek]   [tinyint]      NOT NULL,
	[DayNameOfWeek]     [nvarchar](10) NOT NULL,
	[DayNumberOfMonth]  [tinyint]      NOT NULL,
	[DayNumberOfYear]   [smallint]     NOT NULL,
	[WeekNumberOfYear]  [tinyint]      NOT NULL,
	[MonthName]         [nvarchar](10) NOT NULL,
	[MonthNumberOfYear] [tinyint]      NOT NULL,
	[CalendarQuarter]   [tinyint]      NOT NULL,
	[CalendarYear]      [smallint]     NOT NULL,
	[CalendarSemester]  [tinyint]      NOT NULL
);
GO

/****** Objeto: Tables/dbo/DimStore.sql ******/
-- Dimension Tienda. Origen: pubs.dbo.stores + pubs.dbo.discounts (desnormalizado).
-- StoreSK: llave subrogada. StoreID: llave de negocio del OLTP.
CREATE TABLE [dbo].[DimStore]
(
	[StoreSK]      [int] IDENTITY(1,1) NOT NULL CONSTRAINT [PK_DimStore] PRIMARY KEY,
	[StoreID]      [char](4)       NOT NULL,
	[StoreName]    [varchar](40)   NULL,
	[StoreAddress] [varchar](40)   NULL,
	[City]         [varchar](20)   NULL,
	[State]        [char](2)       NULL,
	[ZipCode]      [char](5)       NULL,
	[DiscountType] [varchar](40)   NULL,
	[LowQty]       [smallint]      NULL,
	[HighQty]      [smallint]      NULL,
	[Discount]     [decimal](4, 2) NULL
);
GO

CREATE NONCLUSTERED INDEX [IX_DimStore_StoreID]
    ON [dbo].[DimStore]([StoreID] ASC);
GO

/****** Objeto: Tables/dbo/DimTitle.sql ******/
-- Dimension Titulo (libro). Origen: pubs.dbo.titles + pubs.dbo.publishers.
-- La editorial se "absorbe" como atributos del titulo (desnormalizacion),
-- evitando un JOIN adicional al momento de consultar.
CREATE TABLE [dbo].[DimTitle]
(
	[TitleSK]          [int] IDENTITY(1,1) NOT NULL CONSTRAINT [PK_DimTitle] PRIMARY KEY,
	[TitleID]          [varchar](6)   NOT NULL,
	[Title]            [varchar](80)  NOT NULL,
	[TitleType]        [varchar](12)  NOT NULL,
	[PublisherID]      [char](4)      NULL,
	[PublisherName]    [varchar](40)  NULL,
	[PublisherCity]    [varchar](20)  NULL,
	[PublisherState]   [char](2)      NULL,
	[PublisherCountry] [varchar](30)  NULL,
	[Price]            [money]        NULL,
	[Advance]          [money]        NULL,
	[Royalty]          [int]          NULL,
	[YtdSales]         [int]          NULL,
	[Notes]            [varchar](200) NULL,
	[PublishedDate]    [date]         NOT NULL
);
GO

CREATE NONCLUSTERED INDEX [IX_DimTitle_TitleID]
    ON [dbo].[DimTitle]([TitleID] ASC);
GO

/****** Objeto: Tables/dbo/DimAuthor.sql ******/
-- Dimension Autor. Origen: pubs.dbo.authors.
CREATE TABLE [dbo].[DimAuthor]
(
	[AuthorSK]  [int] IDENTITY(1,1) NOT NULL CONSTRAINT [PK_DimAuthor] PRIMARY KEY,
	[AuthorID]  [varchar](11) NOT NULL,
	[FirstName] [varchar](20) NOT NULL,
	[LastName]  [varchar](40) NOT NULL,
	[Phone]     [char](12)    NOT NULL,
	[Address]   [varchar](40) NULL,
	[City]      [varchar](20) NULL,
	[State]     [char](2)     NULL,
	[ZipCode]   [char](5)     NULL,
	[Contract]  [bit]         NOT NULL
);
GO

CREATE NONCLUSTERED INDEX [IX_DimAuthor_AuthorID]
    ON [dbo].[DimAuthor]([AuthorID] ASC);
GO

/****** Objeto: Tables/dbo/BridgeTitleAuthor.sql ******/
-- Tabla puente (bridge) Titulo-Autor. Origen: pubs.dbo.titleauthor.
-- Un titulo puede tener varios autores (relacion muchos a muchos), por lo que
-- el autor no puede ir directamente en la tabla de hechos. RoyaltyPercentage
-- funciona como factor de ponderacion para repartir las ventas entre autores.
CREATE TABLE [dbo].[BridgeTitleAuthor]
(
	[TitleSK]           [int]     NOT NULL,
	[AuthorSK]          [int]     NOT NULL,
	[AuthorOrder]       [tinyint] NULL,
	[RoyaltyPercentage] [int]     NULL,
	CONSTRAINT [PK_BridgeTitleAuthor] PRIMARY KEY ([TitleSK], [AuthorSK]),
	CONSTRAINT [FK_BridgeTitleAuthor_DimTitle]  FOREIGN KEY ([TitleSK])  REFERENCES [dbo].[DimTitle] ([TitleSK]),
	CONSTRAINT [FK_BridgeTitleAuthor_DimAuthor] FOREIGN KEY ([AuthorSK]) REFERENCES [dbo].[DimAuthor] ([AuthorSK])
);
GO

/****** Objeto: Tables/dbo/FactSales.sql ******/
-- Tabla de hechos de Ventas. Origen: pubs.dbo.sales (+ precio de pubs.dbo.titles).
-- Granularidad: una fila por tienda + numero de orden + titulo vendido.
-- StoreID, OrderNumber y TitleID son dimensiones degeneradas (llave natural
-- del OLTP) que permiten identificar el hecho para actualizarlo (merge).
-- Medidas: Quantity, UnitPrice, SalesAmount.
CREATE TABLE [dbo].[FactSales]
(
	[StoreID]      [char](4)     NOT NULL,
	[OrderNumber]  [varchar](20) NOT NULL,
	[TitleID]      [varchar](6)  NOT NULL,
	[OrderDateKey] [int]         NOT NULL,
	[StoreSK]      [int]         NULL,
	[TitleSK]      [int]         NULL,
	[Quantity]     [int]         NOT NULL,
	[UnitPrice]    [money]       NULL,
	[SalesAmount]  [money]       NULL,
	[PayTerms]     [varchar](12) NOT NULL,
	[OrderDate]    [date]        NOT NULL
);
GO

ALTER TABLE [dbo].[FactSales] ADD CONSTRAINT [PK_FactSales] PRIMARY KEY ([StoreID], [OrderNumber], [TitleID]);
GO

ALTER TABLE [dbo].[FactSales] ADD CONSTRAINT [FK_FactSales_DimDate_OrderDate] FOREIGN KEY ([OrderDateKey]) REFERENCES [dbo].[DimDate] ([DateKey]);
GO

ALTER TABLE [dbo].[FactSales] ADD CONSTRAINT [FK_FactSales_DimStore] FOREIGN KEY ([StoreSK]) REFERENCES [dbo].[DimStore] ([StoreSK]);
GO

ALTER TABLE [dbo].[FactSales] ADD CONSTRAINT [FK_FactSales_DimTitle] FOREIGN KEY ([TitleSK]) REFERENCES [dbo].[DimTitle] ([TitleSK]);
GO

CREATE NONCLUSTERED INDEX [IX_FactSales_OrderDateKey]
    ON [dbo].[FactSales]([OrderDateKey] ASC);
GO

/****** Objeto: Tables/dbo/PackageConfig.sql ******/
-- Configuracion de los paquetes ETL: guarda, por tabla, la ultima posicion
-- de RowVersion (DBTS) que fue cargada al warehouse (carga incremental).
CREATE TABLE [dbo].[PackageConfig]
(
	[PackageID]      [int] IDENTITY(1,1) NOT NULL CONSTRAINT [PK_PackageConfig] PRIMARY KEY,
	[TableName]      [varchar](50) NOT NULL,
	[LastRowVersion] [bigint]      NULL
);
GO

/****** Objeto: Tables/staging/staging.store.sql ******/
CREATE TABLE [staging].[store]
(
	[StoreSK]      [int]           NOT NULL,
	[StoreName]    [varchar](40)   NULL,
	[StoreAddress] [varchar](40)   NULL,
	[City]         [varchar](20)   NULL,
	[State]        [char](2)       NULL,
	[ZipCode]      [char](5)       NULL,
	[DiscountType] [varchar](40)   NULL,
	[LowQty]       [smallint]      NULL,
	[HighQty]      [smallint]      NULL,
	[Discount]     [decimal](4, 2) NULL
);
GO

/****** Objeto: Tables/staging/staging.title.sql ******/
CREATE TABLE [staging].[title]
(
	[TitleSK]          [int]          NOT NULL,
	[Title]            [varchar](80)  NOT NULL,
	[TitleType]        [varchar](12)  NOT NULL,
	[PublisherID]      [char](4)      NULL,
	[PublisherName]    [varchar](40)  NULL,
	[PublisherCity]    [varchar](20)  NULL,
	[PublisherState]   [char](2)      NULL,
	[PublisherCountry] [varchar](30)  NULL,
	[Price]            [money]        NULL,
	[Advance]          [money]        NULL,
	[Royalty]          [int]          NULL,
	[YtdSales]         [int]          NULL,
	[Notes]            [varchar](200) NULL,
	[PublishedDate]    [date]         NOT NULL
);
GO

/****** Objeto: Tables/staging/staging.author.sql ******/
CREATE TABLE [staging].[author]
(
	[AuthorSK]  [int]         NOT NULL,
	[FirstName] [varchar](20) NOT NULL,
	[LastName]  [varchar](40) NOT NULL,
	[Phone]     [char](12)    NOT NULL,
	[Address]   [varchar](40) NULL,
	[City]      [varchar](20) NULL,
	[State]     [char](2)     NULL,
	[ZipCode]   [char](5)     NULL,
	[Contract]  [bit]         NOT NULL
);
GO

/****** Objeto: Tables/staging/staging.titleauthor.sql ******/
CREATE TABLE [staging].[titleauthor]
(
	[TitleSK]           [int]     NOT NULL,
	[AuthorSK]          [int]     NOT NULL,
	[AuthorOrder]       [tinyint] NULL,
	[RoyaltyPercentage] [int]     NULL
);
GO

/****** Objeto: Tables/staging/staging.sales.sql ******/
CREATE TABLE [staging].[sales]
(
	[StoreID]      [char](4)     NOT NULL,
	[OrderNumber]  [varchar](20) NOT NULL,
	[TitleID]      [varchar](6)  NOT NULL,
	[OrderDateKey] [int]         NOT NULL,
	[StoreSK]      [int]         NULL,
	[TitleSK]      [int]         NULL,
	[Quantity]     [int]         NOT NULL,
	[UnitPrice]    [money]       NULL,
	[SalesAmount]  [money]       NULL,
	[PayTerms]     [varchar](12) NOT NULL,
	[OrderDate]    [date]        NOT NULL
);
GO

/****** Objeto: Programmability/Stored Procedures/GetLastPackageRowVersion.sql ******/
-- Devuelve la ultima RowVersion cargada para la tabla indicada (inicio del rango).
CREATE PROCEDURE [dbo].[GetLastPackageRowVersion]
(
	@tableName VARCHAR(50)
)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT [LastRowVersion]
	FROM [dbo].[PackageConfig]
	WHERE [TableName] = @tableName;
END
GO

/****** Objeto: Programmability/Stored Procedures/UpdateLastPackageRowVersion.sql ******/
-- Actualiza la ultima RowVersion cargada (DBTS) al finalizar el paquete ETL.
CREATE PROCEDURE [dbo].[UpdateLastPackageRowVersion]
(
	 @tableName      VARCHAR(50)
	,@lastRowVersion BIGINT
)
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE [dbo].[PackageConfig]
	SET [LastRowVersion] = @lastRowVersion
	WHERE [TableName] = @tableName;
END
GO

/****** Objeto: Programmability/Stored Procedures/DW_MergeDimStore.sql ******/
-- Sincroniza los cambios del area de staging hacia DimStore.
CREATE PROCEDURE [dbo].[DW_MergeDimStore]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE ds
	SET [StoreName]    = ss.[StoreName]
	   ,[StoreAddress] = ss.[StoreAddress]
	   ,[City]         = ss.[City]
	   ,[State]        = ss.[State]
	   ,[ZipCode]      = ss.[ZipCode]
	   ,[DiscountType] = ss.[DiscountType]
	   ,[LowQty]       = ss.[LowQty]
	   ,[HighQty]      = ss.[HighQty]
	   ,[Discount]     = ss.[Discount]
	FROM [dbo].[DimStore]        ds
	INNER JOIN [staging].[store] ss ON (ds.[StoreSK] = ss.[StoreSK]);
END
GO

/****** Objeto: Programmability/Stored Procedures/DW_MergeDimTitle.sql ******/
-- Sincroniza los cambios del area de staging hacia DimTitle.
CREATE PROCEDURE [dbo].[DW_MergeDimTitle]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE dt
	SET [Title]            = st.[Title]
	   ,[TitleType]        = st.[TitleType]
	   ,[PublisherID]      = st.[PublisherID]
	   ,[PublisherName]    = st.[PublisherName]
	   ,[PublisherCity]    = st.[PublisherCity]
	   ,[PublisherState]   = st.[PublisherState]
	   ,[PublisherCountry] = st.[PublisherCountry]
	   ,[Price]            = st.[Price]
	   ,[Advance]          = st.[Advance]
	   ,[Royalty]          = st.[Royalty]
	   ,[YtdSales]         = st.[YtdSales]
	   ,[Notes]            = st.[Notes]
	   ,[PublishedDate]    = st.[PublishedDate]
	FROM [dbo].[DimTitle]        dt
	INNER JOIN [staging].[title] st ON (dt.[TitleSK] = st.[TitleSK]);
END
GO

/****** Objeto: Programmability/Stored Procedures/DW_MergeDimAuthor.sql ******/
-- Sincroniza los cambios del area de staging hacia DimAuthor.
CREATE PROCEDURE [dbo].[DW_MergeDimAuthor]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE da
	SET [FirstName] = sa.[FirstName]
	   ,[LastName]  = sa.[LastName]
	   ,[Phone]     = sa.[Phone]
	   ,[Address]   = sa.[Address]
	   ,[City]      = sa.[City]
	   ,[State]     = sa.[State]
	   ,[ZipCode]   = sa.[ZipCode]
	   ,[Contract]  = sa.[Contract]
	FROM [dbo].[DimAuthor]        da
	INNER JOIN [staging].[author] sa ON (da.[AuthorSK] = sa.[AuthorSK]);
END
GO

/****** Objeto: Programmability/Stored Procedures/DW_MergeBridgeTitleAuthor.sql ******/
-- Sincroniza los cambios del area de staging hacia BridgeTitleAuthor.
CREATE PROCEDURE [dbo].[DW_MergeBridgeTitleAuthor]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE bt
	SET [AuthorOrder]       = st.[AuthorOrder]
	   ,[RoyaltyPercentage] = st.[RoyaltyPercentage]
	FROM [dbo].[BridgeTitleAuthor]     bt
	INNER JOIN [staging].[titleauthor] st ON (bt.[TitleSK]  = st.[TitleSK]
	                                      AND bt.[AuthorSK] = st.[AuthorSK]);
END
GO

/****** Objeto: Programmability/Stored Procedures/DW_MergeFactSales.sql ******/
-- Sincroniza los cambios del area de staging hacia FactSales.
CREATE PROCEDURE [dbo].[DW_MergeFactSales]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE fs
	SET [OrderDateKey] = ss.[OrderDateKey]
	   ,[StoreSK]      = ss.[StoreSK]
	   ,[TitleSK]      = ss.[TitleSK]
	   ,[Quantity]     = ss.[Quantity]
	   ,[UnitPrice]    = ss.[UnitPrice]
	   ,[SalesAmount]  = ss.[SalesAmount]
	   ,[PayTerms]     = ss.[PayTerms]
	   ,[OrderDate]    = ss.[OrderDate]
	FROM [dbo].[FactSales]       fs
	INNER JOIN [staging].[sales] ss ON (fs.[StoreID]     = ss.[StoreID]
	                                AND fs.[OrderNumber] = ss.[OrderNumber]
	                                AND fs.[TitleID]     = ss.[TitleID]);
END
GO
