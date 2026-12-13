USE master;
GO

IF DB_ID(N'PolicyLabDB') IS NULL
    CREATE DATABASE PolicyLabDB;
GO

USE PolicyLabDB;
GO

IF SCHEMA_ID(N'Lab') IS NULL
    EXEC(N'CREATE SCHEMA Lab AUTHORIZATION dbo;');
GO

IF OBJECT_ID(N'Lab.TBL_Client', N'U') IS NULL
BEGIN
    CREATE TABLE Lab.TBL_Client
    (
        ClientId int IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_TBL_Client PRIMARY KEY,
        Nom nvarchar(100) NOT NULL
    );
END;
GO

IF OBJECT_ID(N'Lab.Commande', N'U') IS NULL
BEGIN
    CREATE TABLE Lab.Commande
    (
        CommandeId int IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Commande PRIMARY KEY,
        DateCommande date NOT NULL
    );
END;
GO

SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS TableName
FROM sys.tables
WHERE schema_id = SCHEMA_ID(N'Lab')
ORDER BY name;
GO
