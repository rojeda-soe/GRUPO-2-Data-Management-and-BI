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
