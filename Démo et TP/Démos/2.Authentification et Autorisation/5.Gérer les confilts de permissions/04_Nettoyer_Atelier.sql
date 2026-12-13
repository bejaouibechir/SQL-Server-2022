/*
    Nettoyage complet et retour à l'état initial.
    Exécuter avec un compte administrateur.
*/

USE AdventureWorks2022;
GO

/* Restaurer le contexte si la session a été interrompue pendant un test. */
BEGIN TRY
    REVERT;
END TRY
BEGIN CATCH
END CATCH;
GO

IF EXISTS
(
    SELECT 1
    FROM sys.database_role_members
    WHERE role_principal_id =
          DATABASE_PRINCIPAL_ID(N'RoleRestrictionCommandes')
      AND member_principal_id =
          DATABASE_PRINCIPAL_ID(N'UserApplicationVentes')
)
BEGIN
    ALTER ROLE RoleRestrictionCommandes
    DROP MEMBER UserApplicationVentes;
END;

IF EXISTS
(
    SELECT 1
    FROM sys.database_role_members
    WHERE role_principal_id =
          DATABASE_PRINCIPAL_ID(N'RoleMetierLecture')
      AND member_principal_id =
          DATABASE_PRINCIPAL_ID(N'UserApplicationVentes')
)
BEGIN
    ALTER ROLE RoleMetierLecture
    DROP MEMBER UserApplicationVentes;
END;
GO

IF DATABASE_PRINCIPAL_ID(N'UserApplicationVentes') IS NOT NULL
    DROP USER UserApplicationVentes;

IF DATABASE_PRINCIPAL_ID(N'RoleRestrictionCommandes') IS NOT NULL
    DROP ROLE RoleRestrictionCommandes;

IF DATABASE_PRINCIPAL_ID(N'RoleMetierLecture') IS NOT NULL
    DROP ROLE RoleMetierLecture;
GO

IF OBJECT_ID(N'ConflitLab.Commandes', N'U') IS NOT NULL
    DROP TABLE ConflitLab.Commandes;

IF OBJECT_ID(N'ConflitLab.Clients', N'U') IS NOT NULL
    DROP TABLE ConflitLab.Clients;
GO

IF SCHEMA_ID(N'ConflitLab') IS NOT NULL
    DROP SCHEMA ConflitLab;
GO

/* Les trois requêtes doivent retourner zéro ligne. */
SELECT name, type_desc
FROM sys.database_principals
WHERE name IN
(
    N'UserApplicationVentes',
    N'RoleMetierLecture',
    N'RoleRestrictionCommandes'
);

SELECT name
FROM sys.schemas
WHERE name = N'ConflitLab';

SELECT
    SCHEMA_NAME(schema_id) AS SchemaNom,
    name AS Objet
FROM sys.objects
WHERE name IN (N'Clients', N'Commandes')
  AND schema_id = SCHEMA_ID(N'ConflitLab');
GO
