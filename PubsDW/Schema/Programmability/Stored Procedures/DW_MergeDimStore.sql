-- Sincroniza los cambios del area de staging hacia DimStore.
CREATE PROCEDURE [dbo].[DW_MergeDimStore]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE ds
	SET [StoreName]    = ss.[StoreName]
	   ,[StoreAddress] = ss.[StoreAddress]
	   ,[City]         = ss.[City]
	   ,[State]        = ss.[State]
	   ,[ZipCode]      = ss.[ZipCode]
	   ,[DiscountType] = ss.[DiscountType]
	   ,[LowQty]       = ss.[LowQty]
	   ,[HighQty]      = ss.[HighQty]
	   ,[Discount]     = ss.[Discount]
	FROM [dbo].[DimStore]        ds
	INNER JOIN [staging].[store] ss ON (ds.[StoreSK] = ss.[StoreSK]);
END
GO
