/*
    Nettoyage complet de l'atelier schéma.
    Exécuter dans une nouvelle fenêtre connectée avec un compte administrateur.
*/

USE AdventureWorks2022;
GO

/* Supprimer uniquement les objets créés par l'atelier. */
IF OBJECT_ID(N'LabVentes.NouveauteSchemaLab', N'U') IS NOT NULL
    DROP TABLE LabVentes.NouveauteSchemaLab;

IF OBJECT_ID(N'LabVentes.CommandeSchemaLab', N'U') IS NOT NULL
    DROP TABLE LabVentes.CommandeSchemaLab;

IF OBJECT_ID(N'LabVentes.ProduitSchemaLab', N'U') IS NOT NULL
    DROP TABLE LabVentes.ProduitSchemaLab;

IF OBJECT_ID(N'dbo.ProduitSchemaLab', N'U') IS NOT NULL
    DROP TABLE dbo.ProduitSchemaLab;
GO

IF EXISTS
(
    SELECT 1
    FROM sys.database_role_members AS drm
    WHERE drm.role_principal_id =
          DATABASE_PRINCIPAL_ID(N'RoleLectureLabVentes')
      AND drm.member_principal_id =
          DATABASE_PRINCIPAL_ID(N'UserLectureLabVentes')
)
BEGIN
    ALTER ROLE RoleLectureLabVentes
    DROP MEMBER UserLectureLabVentes;
END;
GO

IF DATABASE_PRINCIPAL_ID(N'UserLectureLabVentes') IS NOT NULL
    DROP USER UserLectureLabVentes;
GO

IF DATABASE_PRINCIPAL_ID(N'RoleLectureLabVentes') IS NOT NULL
    DROP ROLE RoleLectureLabVentes;
GO

IF SCHEMA_ID(N'LabVentes') IS NOT NULL
    DROP SCHEMA LabVentes;
GO

/* Les trois requêtes doivent retourner zéro ligne. */
SELECT name, type_desc
FROM sys.database_principals
WHERE name IN
(
    N'UserLectureLabVentes',
    N'RoleLectureLabVentes'
);

SELECT name
FROM sys.schemas
WHERE name = N'LabVentes';

SELECT
    SCHEMA_NAME(schema_id) AS SchemaNom,
    name AS Objet
FROM sys.objects
WHERE name IN
(
    N'ProduitSchemaLab',
    N'CommandeSchemaLab',
    N'NouveauteSchemaLab'
);
GO
