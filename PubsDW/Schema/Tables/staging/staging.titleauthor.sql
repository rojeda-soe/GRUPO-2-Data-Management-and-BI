CREATE TABLE [staging].[titleauthor]
(
	[TitleSK]           [int]     NOT NULL,
	[AuthorSK]          [int]     NOT NULL,
	[AuthorOrder]       [tinyint] NULL,
	[RoyaltyPercentage] [int]     NULL
);
GO
