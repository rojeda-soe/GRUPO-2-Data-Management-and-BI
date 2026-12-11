USE [PubsDW]
GO

-- Fila "desconocida" de la dimension de tiempo (DateKey = 0), usada cuando
-- una fecha del origen llega nula o fuera de rango.
IF NOT EXISTS (SELECT TOP (1) 1 FROM [dbo].[DimDate] WHERE [DateKey] = 0)
BEGIN
	INSERT INTO [dbo].[DimDate]
	      ([DateKey], [FullDate], [DayNumberOfWeek], [DayNameOfWeek], [DayNumberOfMonth]
	      ,[DayNumberOfYear], [WeekNumberOfYear], [MonthName], [MonthNumberOfYear]
	      ,[CalendarQuarter], [CalendarYear], [CalendarSemester])
	VALUES (0, '1900-01-01', 0, N'Unknown', 0, 0, 0, N'Unknown', 0, 0, 0, 0);
END
GO
