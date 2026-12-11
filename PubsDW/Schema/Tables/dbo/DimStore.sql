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
