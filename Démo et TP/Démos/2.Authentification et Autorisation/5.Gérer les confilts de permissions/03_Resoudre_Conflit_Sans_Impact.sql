/*
    Correction ciblée : retirer uniquement l'appartenance fautive.
    Le DENY du rôle partagé n'est pas modifié.

    La correction et les tests sont regroupés dans une transaction :
    toute erreur provoque un ROLLBACK.
*/

USE AdventureWorks2022;
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    ALTER ROLE RoleRestrictionCommandes
    DROP MEMBER UserApplicationVentes;

    EXECUTE AS USER = N'UserApplicationVentes';

    /* Validation du parcours métier critique. */
    SELECT TOP (2) *
    FROM ConflitLab.Clients
    ORDER BY ClientID;

    SELECT TOP (2) *
    FROM ConflitLab.Commandes
    ORDER BY CommandeID;

    /* Le moindre privilège reste respecté. */
    SELECT
        HAS_PERMS_BY_NAME(
            N'ConflitLab.Clients', N'OBJECT', N'SELECT'
        ) AS PeutLireClients,
        HAS_PERMS_BY_NAME(
            N'ConflitLab.Commandes', N'OBJECT', N'SELECT'
        ) AS PeutLireCommandes,
        HAS_PERMS_BY_NAME(
            N'ConflitLab.Commandes', N'OBJECT', N'UPDATE'
        ) AS PeutModifierCommandes;

    REVERT;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    /* REVERT échoue sans conséquence si le contexte est déjà restauré. */
    BEGIN TRY
        REVERT;
    END TRY
    BEGIN CATCH
    END CATCH;

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

/* Contrôle final : le user ne doit plus appartenir au rôle restrictif. */
SELECT
    r.name AS RoleBase,
    u.name AS Membre
FROM sys.database_role_members AS drm
JOIN sys.database_principals AS r
    ON r.principal_id = drm.role_principal_id
JOIN sys.database_principals AS u
    ON u.principal_id = drm.member_principal_id
WHERE u.name = N'UserApplicationVentes'
ORDER BY r.name;

/* Le DENY partagé reste présent pour les autres membres éventuels. */
SELECT
    USER_NAME(grantee_principal_id) AS Principal,
    state_desc,
    permission_name,
    QUOTENAME(OBJECT_SCHEMA_NAME(major_id))
        + N'.' + QUOTENAME(OBJECT_NAME(major_id)) AS Objet
FROM sys.database_permissions
WHERE grantee_principal_id =
      DATABASE_PRINCIPAL_ID(N'RoleRestrictionCommandes');
GO
