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
