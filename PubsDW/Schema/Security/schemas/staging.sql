-- Area de ensayo (staging): tablas "cache" sin PK ni indices donde el ETL
-- deposita temporalmente los registros existentes que sufrieron cambios,
-- antes de sincronizarlos (merge) con las tablas finales del warehouse.
CREATE SCHEMA [staging]
    AUTHORIZATION [dbo];
GO
