/*
    Permisos para procesar el modelo tabular PubsOLAP.

    El origen de datos del modelo usa "Impersonate Service Account": al procesar
    (Process / Deploy), Analysis Services se conecta a PubsDW con SU cuenta de
    servicio. Esa cuenta necesita un login en el motor relacional y permiso de
    lectura sobre PubsDW.

    - Instancia por defecto de Analysis Services: NT Service\MSSQLServerOLAPService
    - Instancia con nombre (p.ej. TABULAR):      NT Service\MSOLAP$TABULAR
    Ejecutar en el motor relacional (localhost) con un usuario sysadmin.
*/
USE [master];
GO
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'NT Service\MSSQLServerOLAPService')
    CREATE LOGIN [NT Service\MSSQLServerOLAPService] FROM WINDOWS WITH DEFAULT_DATABASE = [PubsDW];
GO
USE [PubsDW];
GO
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'NT Service\MSSQLServerOLAPService')
    CREATE USER [NT Service\MSSQLServerOLAPService] FOR LOGIN [NT Service\MSSQLServerOLAPService];
GO
ALTER ROLE [db_datareader] ADD MEMBER [NT Service\MSSQLServerOLAPService];
GO
