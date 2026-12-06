/*
 ==========================================================================
  PubsETL - Job de SQL Server Agent (orquestador del ETL)
  Ejecuta los 5 paquetes desplegados en el catalogo SSISDB, en orden de
  dependencia (primero dimensiones, al final la tabla de hechos), cada minuto.

  Requisitos:
   1. Catalogo SSISDB creado (Integration Services Catalogs > Create Catalog)
   2. Proyecto PubsETL desplegado en  \SSISDB\Pubs\PubsETL
   3. SQL Server Agent iniciado
 ==========================================================================
*/
USE [msdb]
GO

IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'PubsETL-Job')
	EXEC msdb.dbo.sp_delete_job @job_name = N'PubsETL-Job', @delete_unused_schedule = 1;
GO

BEGIN TRANSACTION
DECLARE @ReturnCode INT = 0;

IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name = N'[Uncategorized (Local)]' AND category_class = 1)
BEGIN
	EXEC @ReturnCode = msdb.dbo.sp_add_category @class = N'JOB', @type = N'LOCAL', @name = N'[Uncategorized (Local)]';
	IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback;
END

DECLARE @jobId BINARY(16);
EXEC @ReturnCode = msdb.dbo.sp_add_job
		@job_name         = N'PubsETL-Job',
		@enabled          = 1,
		@description      = N'Carga incremental (RowVersion) de pubs hacia PubsDW: DimStore, DimTitle, DimAuthor, BridgeTitleAuthor y FactSales.',
		@category_name    = N'[Uncategorized (Local)]',
		@owner_login_name = N'sa',
		@job_id           = @jobId OUTPUT;
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback;

-- Pasos: (nombre, paquete). Si un paso falla, el job termina reportando fallo.
-- on_success_action: 3 = ir al siguiente paso, 1 = terminar con exito (ultimo paso)
DECLARE @steps TABLE (step_id INT, step_name SYSNAME, package SYSNAME);
INSERT @steps VALUES (1, N'Load DimStore',          N'DimStore.dtsx'),
                     (2, N'Load DimTitle',          N'DimTitle.dtsx'),
                     (3, N'Load DimAuthor',         N'DimAuthor.dtsx'),
                     (4, N'Load BridgeTitleAuthor', N'BridgeTitleAuthor.dtsx'),
                     (5, N'Load FactSales',         N'FactSales.dtsx');

DECLARE @id INT = 1, @name SYSNAME, @pkg SYSNAME, @cmd NVARCHAR(MAX), @onSuccess TINYINT;
WHILE @id <= 5
BEGIN
	SELECT @name = step_name, @pkg = package FROM @steps WHERE step_id = @id;
	SET @onSuccess = CASE WHEN @id = 5 THEN 1 ELSE 3 END;
	SET @cmd = N'/ISSERVER "\"\SSISDB\Pubs\PubsETL\' + @pkg + N'\"" /SERVER localhost '
	         + N'/Par "\"$ServerOption::LOGGING_LEVEL(Int16)\"";1 '
	         + N'/Par "\"$ServerOption::SYNCHRONIZED(Boolean)\"";True /CALLERINFO SQLAGENT /REPORTING E';

	EXEC @ReturnCode = msdb.dbo.sp_add_jobstep
			@job_id            = @jobId,
			@step_name         = @name,
			@step_id           = @id,
			@on_success_action = @onSuccess,
			@on_fail_action    = 2,
			@subsystem         = N'SSIS',
			@command           = @cmd,
			@database_name     = N'master';
	IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback;
	SET @id += 1;
END

EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1;
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback;

-- Programacion: todos los dias, cada 1 minuto (modelo "pull"). Ajustar segun la necesidad del negocio.
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule
		@job_id               = @jobId,
		@name                 = N'Cada 1 minuto',
		@enabled              = 1,
		@freq_type            = 4,
		@freq_interval        = 1,
		@freq_subday_type     = 4,
		@freq_subday_interval = 1,
		@active_start_time    = 0,
		@active_end_time      = 235959;
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback;

EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)';
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback;

COMMIT TRANSACTION;
GOTO EndSave;

QuitWithRollback:
	IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION;
EndSave:
GO
