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
