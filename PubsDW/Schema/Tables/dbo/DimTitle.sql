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
