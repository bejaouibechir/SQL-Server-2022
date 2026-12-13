/*
    Atelier : diagnostiquer et résoudre un conflit de permissions
    Base     : AdventureWorks2022

    Le script crée uniquement des objets préfixés ou suffixés ConflitLab.
*/

USE AdventureWorks2022;
GO

IF SCHEMA_ID(N'ConflitLab') IS NOT NULL
   OR DATABASE_PRINCIPAL_ID(N'UserApplicationVentes') IS NOT NULL
   OR DATABASE_PRINCIPAL_ID(N'RoleMetierLecture') IS NOT NULL
   OR DATABASE_PRINCIPAL_ID(N'RoleRestrictionCommandes') IS NOT NULL
BEGIN
    THROW 50001,
          'Des objets de l''atelier existent déjà. Exécutez 04_Nettoyer_Atelier.sql.',
          1;
END;
GO

CREATE SCHEMA ConflitLab AUTHORIZATION dbo;
GO

CREATE TABLE ConflitLab.Clients
(
    ClientID int NOT NULL
        CONSTRAINT PK_Clients_ConflitLab PRIMARY KEY,
    Nom nvarchar(80) NOT NULL,
    Statut nvarchar(20) NOT NULL
);

CREATE TABLE ConflitLab.Commandes
(
    CommandeID int NOT NULL
        CONSTRAINT PK_Commandes_ConflitLab PRIMARY KEY,
    ClientID int NOT NULL,
    Montant decimal(12, 2) NOT NULL,
    DateCommande date NOT NULL
);
GO

INSERT ConflitLab.Clients (ClientID, Nom, Statut)
VALUES
    (1, N'Entreprise Atlas', N'Actif'),
    (2, N'Société Horizon', N'Actif');

INSERT ConflitLab.Commandes
    (CommandeID, ClientID, Montant, DateCommande)
VALUES
    (1001, 1, 1250.00, '2026-12-09'),
    (1002, 2, 780.50,  '2026-12-09');
GO

CREATE USER UserApplicationVentes WITHOUT LOGIN;
CREATE ROLE RoleMetierLecture AUTHORIZATION dbo;
CREATE ROLE RoleRestrictionCommandes AUTHORIZATION dbo;
GO

ALTER ROLE RoleMetierLecture
ADD MEMBER UserApplicationVentes;

/* Cette appartenance est l'erreur de configuration à diagnostiquer. */
ALTER ROLE RoleRestrictionCommandes
ADD MEMBER UserApplicationVentes;
GO

/* Le rôle métier autorise la lecture de tout le schéma. */
GRANT SELECT ON SCHEMA::ConflitLab
TO RoleMetierLecture;

/* Le rôle de restriction interdit la lecture des commandes. */
DENY SELECT ON OBJECT::ConflitLab.Commandes
TO RoleRestrictionCommandes;
GO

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
GO
