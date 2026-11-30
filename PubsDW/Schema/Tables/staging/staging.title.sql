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
