-- Configuracion de los paquetes ETL: guarda, por tabla, la ultima posicion
-- de RowVersion (DBTS) que fue cargada al warehouse (carga incremental).
CREATE TABLE [dbo].[PackageConfig]
(
	[PackageID]      [int] IDENTITY(1,1) NOT NULL CONSTRAINT [PK_PackageConfig] PRIMARY KEY,
	[TableName]      [varchar](50) NOT NULL,
	[LastRowVersion] [bigint]      NULL
);
GO
