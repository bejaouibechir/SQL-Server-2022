/*
    Atelier : créer et tester un rôle de serveur personnalisé
    Instance : SQL Server 2022
    Exécuter avec un compte sysadmin.
*/

USE master;
GO

/* 1. Vérifier le login utilisé par l'atelier. */
IF SUSER_ID(N'DESKTOP-463V422\director') IS NULL
BEGIN
    THROW 50000,
          'Le login Windows DESKTOP-463V422\director est absent.',
          1;
END;
GO

/* 2. Empêcher l'écrasement d'un rôle existant. */
IF EXISTS
(
    SELECT 1
    FROM sys.server_principals
    WHERE name = N'RoleGestionSessions'
      AND type = 'R'
)
BEGIN
    THROW 50001,
          'RoleGestionSessions existe déjà. Exécutez le nettoyage.',
          1;
END;
GO

/* 3. Créer et configurer le rôle. */
CREATE SERVER ROLE RoleGestionSessions;
GO

GRANT VIEW SERVER STATE
TO RoleGestionSessions;

GRANT ALTER ANY CONNECTION
TO RoleGestionSessions;
GO

ALTER SERVER ROLE RoleGestionSessions
ADD MEMBER [DESKTOP-463V422\director];
GO

/* 4. Vérifier l'appartenance. */
SELECT
    r.name AS RoleServeur,
    m.name AS Membre,
    m.type_desc AS TypeMembre
FROM sys.server_role_members AS srm
JOIN sys.server_principals AS r
    ON r.principal_id = srm.role_principal_id
JOIN sys.server_principals AS m
    ON m.principal_id = srm.member_principal_id
WHERE r.name = N'RoleGestionSessions';
GO

/* 5. Vérifier les permissions accordées. */
SELECT
    r.name AS RoleServeur,
    p.permission_name,
    p.state_desc
FROM sys.server_permissions AS p
JOIN sys.server_principals AS r
    ON r.principal_id = p.grantee_principal_id
WHERE r.name = N'RoleGestionSessions'
ORDER BY p.permission_name;
GO

/* 6. Tester les permissions effectives du membre. */
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';
GO

SELECT
    ORIGINAL_LOGIN() AS ConnexionInitiale,
    SUSER_SNAME() AS LoginActuel;

SELECT
    HAS_PERMS_BY_NAME(
        NULL, NULL, 'VIEW SERVER STATE'
    ) AS PeutObserver,
    HAS_PERMS_BY_NAME(
        NULL, NULL, 'ALTER ANY CONNECTION'
    ) AS PeutTerminer,
    HAS_PERMS_BY_NAME(
        NULL, NULL, 'ALTER SETTINGS'
    ) AS PeutModifierConfiguration,
    HAS_PERMS_BY_NAME(
        NULL, NULL, 'CONTROL SERVER'
    ) AS ControleTotal;

SELECT TOP (10)
    session_id,
    login_name,
    host_name,
    program_name,
    status
FROM sys.dm_exec_sessions
WHERE is_user_process = 1
ORDER BY session_id;

REVERT;
GO

-- Démonstration facultative dans une deuxième fenêtre :
--
-- EXECUTE AS LOGIN = 'DESKTOP-463V422\director';
-- GO
-- KILL <session_id>;
-- GO
-- REVERT;
-- GO

/* 7. Nettoyage : conserver le login Windows préexistant. */
IF IS_SRVROLEMEMBER
(
    N'RoleGestionSessions',
    N'DESKTOP-463V422\director'
) = 1
BEGIN
    ALTER SERVER ROLE RoleGestionSessions
    DROP MEMBER [DESKTOP-463V422\director];
END;
GO

IF EXISTS
(
    SELECT 1
    FROM sys.server_principals
    WHERE name = N'RoleGestionSessions'
      AND type = 'R'
)
BEGIN
    DROP SERVER ROLE RoleGestionSessions;
END;
GO

/* 8. La requête ne doit retourner aucune ligne. */
SELECT name, type_desc
FROM sys.server_principals
WHERE name = N'RoleGestionSessions';
GO
