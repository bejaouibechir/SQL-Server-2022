/*
    Atelier : créer et sécuriser un schéma
    Base     : AdventureWorks2022

    Ce script crée uniquement des objets portant le suffixe SchemaLab.
*/

USE AdventureWorks2022;
GO

IF SCHEMA_ID(N'LabVentes') IS NOT NULL
   OR DATABASE_PRINCIPAL_ID(N'RoleLectureLabVentes') IS NOT NULL
   OR DATABASE_PRINCIPAL_ID(N'UserLectureLabVentes') IS NOT NULL
   OR OBJECT_ID(N'dbo.ProduitSchemaLab', N'U') IS NOT NULL
   OR OBJECT_ID(N'LabVentes.ProduitSchemaLab', N'U') IS NOT NULL
   OR OBJECT_ID(N'LabVentes.CommandeSchemaLab', N'U') IS NOT NULL
BEGIN
    THROW 50001,
          'Des objets de l''atelier existent déjà. Exécutez le nettoyage.',
          1;
END;
GO

/* 1. Créer le schéma. */
CREATE SCHEMA LabVentes AUTHORIZATION dbo;
GO

/* 2. Créer une table dans dbo avant de la transférer. */
CREATE TABLE dbo.ProduitSchemaLab
(
    ProduitID int NOT NULL
        CONSTRAINT PK_ProduitSchemaLab PRIMARY KEY,
    Nom nvarchar(80) NOT NULL,
    Prix decimal(10, 2) NOT NULL
);
GO

INSERT dbo.ProduitSchemaLab (ProduitID, Nom, Prix)
VALUES
    (1, N'Clavier', 49.90),
    (2, N'Écran', 249.00),
    (3, N'Souris', 29.50);
GO

/* 3. Transférer la table dans LabVentes. */
ALTER SCHEMA LabVentes
TRANSFER dbo.ProduitSchemaLab;
GO

/* 4. Créer directement une deuxième table dans le schéma. */
CREATE TABLE LabVentes.CommandeSchemaLab
(
    CommandeID int NOT NULL
        CONSTRAINT PK_CommandeSchemaLab PRIMARY KEY,
    ProduitID int NOT NULL,
    Quantite int NOT NULL,
    DateCommande date NOT NULL
);
GO

INSERT LabVentes.CommandeSchemaLab
    (CommandeID, ProduitID, Quantite, DateCommande)
VALUES
    (101, 1, 2, '2026-12-09'),
    (102, 2, 1, '2026-12-09');
GO

/* 5. Créer un user de test et un rôle de base. */
CREATE USER UserLectureLabVentes WITHOUT LOGIN;
CREATE ROLE RoleLectureLabVentes AUTHORIZATION dbo;
GO

ALTER ROLE RoleLectureLabVentes
ADD MEMBER UserLectureLabVentes;
GO

/* 6. Une seule permission couvre tout le schéma. */
GRANT SELECT ON SCHEMA::LabVentes
TO RoleLectureLabVentes;
GO

/* 7. Vérifier les objets, le membre et la permission. */
SELECT
    s.name AS SchemaNom,
    USER_NAME(s.principal_id) AS Proprietaire
FROM sys.schemas AS s
WHERE s.name = N'LabVentes';

SELECT
    SCHEMA_NAME(o.schema_id) AS SchemaNom,
    o.name AS Objet,
    o.type_desc
FROM sys.objects AS o
WHERE o.schema_id = SCHEMA_ID(N'LabVentes')
  AND o.type = 'U'
ORDER BY o.name;

SELECT
    r.name AS RoleBase,
    u.name AS Membre
FROM sys.database_role_members AS drm
JOIN sys.database_principals AS r
    ON r.principal_id = drm.role_principal_id
JOIN sys.database_principals AS u
    ON u.principal_id = drm.member_principal_id
WHERE r.name = N'RoleLectureLabVentes';

SELECT
    USER_NAME(grantee_principal_id) AS Principal,
    permission_name,
    state_desc,
    SCHEMA_NAME(major_id) AS SchemaNom
FROM sys.database_permissions
WHERE class_desc = N'SCHEMA'
  AND major_id = SCHEMA_ID(N'LabVentes');
GO
