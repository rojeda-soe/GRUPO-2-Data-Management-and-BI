USE [PubsDW]
GO

-- Registra cada tabla cargada por el ETL con LastRowVersion = 0 (nunca ejecutado).
MERGE [dbo].[PackageConfig] AS tgt
USING (VALUES ('Store'), ('Title'), ('Author'), ('TitleAuthor'), ('Sales')) AS src ([TableName])
   ON (tgt.[TableName] = src.[TableName])
WHEN NOT MATCHED BY TARGET THEN
	INSERT ([TableName], [LastRowVersion]) VALUES (src.[TableName], 0);
GO
