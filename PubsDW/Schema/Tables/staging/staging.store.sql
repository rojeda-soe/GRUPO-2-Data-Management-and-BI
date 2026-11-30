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
