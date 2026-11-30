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
