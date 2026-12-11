/*
Post-Deployment Script
--------------------------------------------------------------------------------------
 Inicializa datos de referencia/estructurales del warehouse (NO datos de negocio):
   1. PackageConfig: una fila por tabla cargada por el ETL, con LastRowVersion = 0
   2. DimDate: calendario 1990-01-01 a 2030-12-31
   3. DimDate: fila "desconocida" (DateKey = 0)
 Todos los scripts son idempotentes (se pueden ejecutar en cada publicacion).
--------------------------------------------------------------------------------------
*/

:r .\PackageConfig.data.sql
:r .\DimDate.data.sql
:r .\PatchDimDate.data.sql
