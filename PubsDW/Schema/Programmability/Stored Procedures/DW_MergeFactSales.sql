-- Sincroniza los cambios del area de staging hacia FactSales.
CREATE PROCEDURE [dbo].[DW_MergeFactSales]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE fs
	SET [OrderDateKey] = ss.[OrderDateKey]
	   ,[StoreSK]      = ss.[StoreSK]
	   ,[TitleSK]      = ss.[TitleSK]
	   ,[Quantity]     = ss.[Quantity]
	   ,[UnitPrice]    = ss.[UnitPrice]
	   ,[SalesAmount]  = ss.[SalesAmount]
	   ,[PayTerms]     = ss.[PayTerms]
	   ,[OrderDate]    = ss.[OrderDate]
	FROM [dbo].[FactSales]       fs
	INNER JOIN [staging].[sales] ss ON (fs.[StoreID]     = ss.[StoreID]
	                                AND fs.[OrderNumber] = ss.[OrderNumber]
	                                AND fs.[TitleID]     = ss.[TitleID]);
END
GO
