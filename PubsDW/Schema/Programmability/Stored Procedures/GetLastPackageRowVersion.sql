-- Devuelve la ultima RowVersion cargada para la tabla indicada (inicio del rango).
CREATE PROCEDURE [dbo].[GetLastPackageRowVersion]
(
	@tableName VARCHAR(50)
)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT [LastRowVersion]
	FROM [dbo].[PackageConfig]
	WHERE [TableName] = @tableName;
END
GO
