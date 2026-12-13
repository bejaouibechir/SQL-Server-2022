/*
    Nettoyage de l'atelier rôle d'application.
    Fermer l'application Python avant d'exécuter ce script.
*/

USE master;
GO

IF EXISTS
(
    SELECT 1
    FROM sys.dm_exec_sessions
    WHERE login_name = N'LoginAtelierAppRole'
)
BEGIN
    THROW 50010,
          'Fermez l''application : LoginAtelierAppRole possède encore une session.',
          1;
END;
GO

USE AdventureWorks2022;
GO

IF DATABASE_PRINCIPAL_ID(N'RoleApplicationVentes') IS NOT NULL
BEGIN
    DROP APPLICATION ROLE RoleApplicationVentes;
END;
GO

IF DATABASE_PRINCIPAL_ID(N'UserAtelierAppRole') IS NOT NULL
BEGIN
    DROP USER UserAtelierAppRole;
END;
GO

USE master;
GO

IF SUSER_ID(N'LoginAtelierAppRole') IS NOT NULL
BEGIN
    DROP LOGIN LoginAtelierAppRole;
END;
GO

SELECT name, type_desc
FROM sys.server_principals
WHERE name = N'LoginAtelierAppRole';

USE AdventureWorks2022;

SELECT name, type_desc
FROM sys.database_principals
WHERE name IN
(
    N'UserAtelierAppRole',
    N'RoleApplicationVentes'
);
GO
