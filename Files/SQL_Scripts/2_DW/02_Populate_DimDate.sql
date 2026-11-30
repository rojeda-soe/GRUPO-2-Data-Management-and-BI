USE [PubsDW]
GO

-- Poblado de la dimension de tiempo (se ejecuta una sola vez).
-- Rango: 1990-01-01 a 2030-12-31. Las ventas de pubs estan entre 1992 y 1994,
-- se deja margen hacia adelante para las nuevas transacciones del OLTP.
IF NOT EXISTS (SELECT TOP (1) 1 FROM [dbo].[DimDate] WHERE [DateKey] <> 0)
BEGIN
	DECLARE @startDate DATE = '1990-01-01'
	       ,@endDate   DATE = '2030-12-31';

	WITH n AS
	(
		SELECT TOP (DATEDIFF(DAY, @startDate, @endDate) + 1)
		       rn = ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1
		FROM sys.all_objects a
		CROSS JOIN sys.all_objects b
	)
	, d AS
	(
		SELECT FullDate = DATEADD(DAY, n.rn, @startDate)
		FROM n
	)
	INSERT INTO [dbo].[DimDate]
	      ([DateKey]
	      ,[FullDate]
	      ,[DayNumberOfWeek]
	      ,[DayNameOfWeek]
	      ,[DayNumberOfMonth]
	      ,[DayNumberOfYear]
	      ,[WeekNumberOfYear]
	      ,[MonthName]
	      ,[MonthNumberOfYear]
	      ,[CalendarQuarter]
	      ,[CalendarYear]
	      ,[CalendarSemester])
	SELECT [DateKey]           = CONVERT(INT, CONVERT(CHAR(8), d.FullDate, 112))
	      ,[FullDate]          = d.FullDate
	      ,[DayNumberOfWeek]   = DATEPART(WEEKDAY, d.FullDate)
	      ,[DayNameOfWeek]     = DATENAME(WEEKDAY, d.FullDate)
	      ,[DayNumberOfMonth]  = DATEPART(DAY, d.FullDate)
	      ,[DayNumberOfYear]   = DATEPART(DAYOFYEAR, d.FullDate)
	      ,[WeekNumberOfYear]  = DATEPART(WEEK, d.FullDate)
	      ,[MonthName]         = DATENAME(MONTH, d.FullDate)
	      ,[MonthNumberOfYear] = MONTH(d.FullDate)
	      ,[CalendarQuarter]   = DATEPART(QUARTER, d.FullDate)
	      ,[CalendarYear]      = YEAR(d.FullDate)
	      ,[CalendarSemester]  = CASE WHEN MONTH(d.FullDate) <= 6 THEN 1 ELSE 2 END
	FROM d
	WHERE NOT EXISTS (SELECT 1 FROM [dbo].[DimDate] dd WHERE dd.[FullDate] = d.FullDate);
END
GO
