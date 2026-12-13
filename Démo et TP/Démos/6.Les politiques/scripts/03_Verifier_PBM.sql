USE master;
GO

SELECT
    name,
    is_auto_close_on
FROM sys.databases
WHERE name = N'PolicyLabDB';
GO

USE msdb;
GO

SELECT
    name AS NomCondition,
    facet AS Facette
FROM dbo.syspolicy_conditions
WHERE name LIKE N'COND - %'
ORDER BY name;
GO

SELECT
    name AS NomPolitique,
    is_enabled AS EstActive,
    execution_mode AS ModeEvaluation
FROM dbo.syspolicy_policies
WHERE name LIKE N'POL - %'
ORDER BY name;
GO
