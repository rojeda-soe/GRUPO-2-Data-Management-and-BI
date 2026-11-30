-- Sincroniza los cambios del area de staging hacia DimTitle.
CREATE PROCEDURE [dbo].[DW_MergeDimTitle]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE dt
	SET [Title]            = st.[Title]
	   ,[TitleType]        = st.[TitleType]
	   ,[PublisherID]      = st.[PublisherID]
	   ,[PublisherName]    = st.[PublisherName]
	   ,[PublisherCity]    = st.[PublisherCity]
	   ,[PublisherState]   = st.[PublisherState]
	   ,[PublisherCountry] = st.[PublisherCountry]
	   ,[Price]            = st.[Price]
	   ,[Advance]          = st.[Advance]
	   ,[Royalty]          = st.[Royalty]
	   ,[YtdSales]         = st.[YtdSales]
	   ,[Notes]            = st.[Notes]
	   ,[PublishedDate]    = st.[PublishedDate]
	FROM [dbo].[DimTitle]        dt
	INNER JOIN [staging].[title] st ON (dt.[TitleSK] = st.[TitleSK]);
END
GO
