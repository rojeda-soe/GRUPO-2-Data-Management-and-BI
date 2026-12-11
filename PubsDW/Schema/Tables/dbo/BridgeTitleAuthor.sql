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
