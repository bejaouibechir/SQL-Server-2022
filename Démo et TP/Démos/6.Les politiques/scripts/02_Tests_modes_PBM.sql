/* Vérification des cibles utilisées par les modes On demand et On schedule. */
USE PolicyLabDB;
GO

SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS TableName
FROM sys.tables
WHERE schema_id = SCHEMA_ID(N'Lab')
ORDER BY name;
GO
