/*
    Méthode de diagnostic :
    1. reproduire ;
    2. mesurer les droits effectifs ;
    3. inventorier les rôles ;
    4. retrouver la permission explicite responsable ;
    5. mesurer l'impact avant toute correction.
*/

USE AdventureWorks2022;
GO

/* 1. Reproduire le parcours métier sans utiliser un vrai login. */
EXECUTE AS USER = N'UserApplicationVentes';

SELECT USER_NAME() AS UserActuel;

/* La consultation des clients réussit. */
SELECT *
FROM ConflitLab.Clients
ORDER BY ClientID;

/* La consultation des commandes échoue : comportement attendu du conflit. */
BEGIN TRY
    SELECT *
    FROM ConflitLab.Commandes
    ORDER BY CommandeID;
END TRY
BEGIN CATCH
    SELECT
        ERROR_NUMBER() AS NumeroErreur,
        ERROR_MESSAGE() AS AccesCommandesRefuse;
END CATCH;

REVERT;
GO

/* 2. Mesurer les droits effectifs dans le contexte du user. */
EXECUTE AS USER = N'UserApplicationVentes';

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

SELECT permission_name
FROM sys.fn_my_permissions(
    N'ConflitLab.Commandes', N'OBJECT'
)
ORDER BY permission_name;

REVERT;
GO

/* 3. Afficher tous les rôles directs ou imbriqués du user. */
WITH RoleClosure AS
(
    SELECT
        p.principal_id,
        p.name,
        0 AS Niveau
    FROM sys.database_principals AS p
    WHERE p.name = N'UserApplicationVentes'

    UNION ALL

    SELECT
        r.principal_id,
        r.name,
        rc.Niveau + 1
    FROM RoleClosure AS rc
    JOIN sys.database_role_members AS drm
        ON drm.member_principal_id = rc.principal_id
    JOIN sys.database_principals AS r
        ON r.principal_id = drm.role_principal_id
)
SELECT DISTINCT
    rc.name AS PrincipalOuRole,
    p.type_desc,
    rc.Niveau
FROM RoleClosure AS rc
JOIN sys.database_principals AS p
    ON p.principal_id = rc.principal_id
ORDER BY Niveau, PrincipalOuRole
OPTION (MAXRECURSION 32);
GO

/* 4. Retrouver les GRANT et DENY du user et de tous ses rôles. */
WITH RoleClosure AS
(
    SELECT
        p.principal_id,
        p.name,
        0 AS Niveau
    FROM sys.database_principals AS p
    WHERE p.name = N'UserApplicationVentes'

    UNION ALL

    SELECT
        r.principal_id,
        r.name,
        rc.Niveau + 1
    FROM RoleClosure AS rc
    JOIN sys.database_role_members AS drm
        ON drm.member_principal_id = rc.principal_id
    JOIN sys.database_principals AS r
        ON r.principal_id = drm.role_principal_id
)
SELECT DISTINCT
    rc.name AS PrincipalOuRole,
    rc.Niveau,
    dp.state_desc,
    dp.permission_name,
    dp.class_desc,
    CASE dp.class
        WHEN 3 THEN SCHEMA_NAME(dp.major_id)
        WHEN 1 THEN
            QUOTENAME(OBJECT_SCHEMA_NAME(dp.major_id))
            + N'.' + QUOTENAME(OBJECT_NAME(dp.major_id))
        WHEN 0 THEN DB_NAME()
    END AS Securisable
FROM RoleClosure AS rc
JOIN sys.database_permissions AS dp
    ON dp.grantee_principal_id = rc.principal_id
WHERE dp.permission_name = N'SELECT'
ORDER BY rc.Niveau, rc.name, dp.state_desc;
GO

/* 5. Mesurer le rayon d'impact avant de modifier le rôle partagé. */
SELECT
    r.name AS RoleBase,
    u.name AS Membre
FROM sys.database_role_members AS drm
JOIN sys.database_principals AS r
    ON r.principal_id = drm.role_principal_id
JOIN sys.database_principals AS u
    ON u.principal_id = drm.member_principal_id
WHERE r.name = N'RoleRestrictionCommandes'
ORDER BY u.name;
GO
