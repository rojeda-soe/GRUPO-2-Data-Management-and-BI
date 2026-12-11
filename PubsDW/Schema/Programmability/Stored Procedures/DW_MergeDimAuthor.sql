-- Sincroniza los cambios del area de staging hacia DimAuthor.
CREATE PROCEDURE [dbo].[DW_MergeDimAuthor]
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE da
	SET [FirstName] = sa.[FirstName]
	   ,[LastName]  = sa.[LastName]
	   ,[Phone]     = sa.[Phone]
	   ,[Address]   = sa.[Address]
	   ,[City]      = sa.[City]
	   ,[State]     = sa.[State]
	   ,[ZipCode]   = sa.[ZipCode]
	   ,[Contract]  = sa.[Contract]
	FROM [dbo].[DimAuthor]        da
	INNER JOIN [staging].[author] sa ON (da.[AuthorSK] = sa.[AuthorSK]);
END
GO
