/*
    Atelier : rôle d'application et application Python/Tkinter
    Base     : AdventureWorks2022

    IMPORTANT
    Les deux mots de passe ci-dessous sont réservés au laboratoire.
    Ne jamais réutiliser ces valeurs en production.
*/

USE master;
GO

IF DB_ID(N'AdventureWorks2022') IS NULL
BEGIN
    THROW 50000, 'La base AdventureWorks2022 est absente.', 1;
END;
GO

IF SUSER_ID(N'LoginAtelierAppRole') IS NOT NULL
BEGIN
    THROW 50001,
          'LoginAtelierAppRole existe déjà. Exécutez le nettoyage.',
          1;
END;
GO

CREATE LOGIN LoginAtelierAppRole
WITH PASSWORD = N'Lab-Sql#2026-AppRole!74',
     DEFAULT_DATABASE = AdventureWorks2022,
     CHECK_POLICY = ON,
     CHECK_EXPIRATION = OFF;
GO

USE AdventureWorks2022;
GO

IF DATABASE_PRINCIPAL_ID(N'UserAtelierAppRole') IS NOT NULL
   OR DATABASE_PRINCIPAL_ID(N'RoleApplicationVentes') IS NOT NULL
BEGIN
    THROW 50002,
          'Un principal de l''atelier existe déjà. Exécutez le nettoyage.',
          1;
END;
GO

CREATE USER UserAtelierAppRole
FOR LOGIN LoginAtelierAppRole
WITH DEFAULT_SCHEMA = dbo;
GO

CREATE APPLICATION ROLE RoleApplicationVentes
WITH PASSWORD = N'Lab-AppRole#2026-Ventes!93',
     DEFAULT_SCHEMA = Sales;
GO

GRANT SELECT ON OBJECT::Sales.Customer
TO RoleApplicationVentes;

GRANT SELECT ON OBJECT::Sales.SalesOrderHeader
TO RoleApplicationVentes;
GO

SELECT
    name,
    type_desc,
    default_schema_name
FROM sys.database_principals
WHERE name IN
(
    N'UserAtelierAppRole',
    N'RoleApplicationVentes'
)
ORDER BY name;

SELECT
    USER_NAME(grantee_principal_id) AS Principal,
    OBJECT_SCHEMA_NAME(major_id) AS SchemaObjet,
    OBJECT_NAME(major_id) AS Objet,
    permission_name,
    state_desc
FROM sys.database_permissions
WHERE grantee_principal_id =
      DATABASE_PRINCIPAL_ID(N'RoleApplicationVentes')
ORDER BY Objet;
GO
