/*
    Tests des permissions du schéma LabVentes.
    Chaque EXECUTE AS est obligatoirement suivi de REVERT.
*/

USE AdventureWorks2022;
GO

/* Test 1 : le GRANT sur le schéma couvre les deux tables existantes. */
EXECUTE AS USER = N'UserLectureLabVentes';

SELECT USER_NAME() AS UserActuel;
SELECT * FROM LabVentes.ProduitSchemaLab ORDER BY ProduitID;
SELECT * FROM LabVentes.CommandeSchemaLab ORDER BY CommandeID;

REVERT;
GO

/* Test 2 : créer un nouvel objet après le GRANT. */
CREATE TABLE LabVentes.NouveauteSchemaLab
(
    NouveauteID int NOT NULL
        CONSTRAINT PK_NouveauteSchemaLab PRIMARY KEY,
    Libelle nvarchar(80) NOT NULL
);

INSERT LabVentes.NouveauteSchemaLab (NouveauteID, Libelle)
VALUES (1, N'Objet créé après le GRANT sur le schéma');
GO

EXECUTE AS USER = N'UserLectureLabVentes';

SELECT *
FROM LabVentes.NouveauteSchemaLab;

REVERT;
GO

/* Test 3 : créer une exception sur une seule table. */
DENY SELECT ON OBJECT::LabVentes.CommandeSchemaLab
TO UserLectureLabVentes;
GO

EXECUTE AS USER = N'UserLectureLabVentes';

SELECT TOP (1) *
FROM LabVentes.ProduitSchemaLab;

BEGIN TRY
    SELECT TOP (1) *
    FROM LabVentes.CommandeSchemaLab;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS AccesCommandesRefuse;
END CATCH;

REVERT;
GO

/* Test 4 : REVOKE retire le DENY explicite. Le GRANT du rôle redevient effectif. */
REVOKE SELECT ON OBJECT::LabVentes.CommandeSchemaLab
FROM UserLectureLabVentes;
GO

EXECUTE AS USER = N'UserLectureLabVentes';

SELECT TOP (2) *
FROM LabVentes.CommandeSchemaLab
ORDER BY CommandeID;

SELECT
    HAS_PERMS_BY_NAME(
        N'LabVentes', N'SCHEMA', N'SELECT'
    ) AS PeutLireSchema,
    HAS_PERMS_BY_NAME(
        N'LabVentes.CommandeSchemaLab', N'OBJECT', N'SELECT'
    ) AS PeutLireCommandes,
    HAS_PERMS_BY_NAME(
        N'LabVentes.CommandeSchemaLab', N'OBJECT', N'UPDATE'
    ) AS PeutModifierCommandes;

REVERT;
GO

/* Test 5 : afficher la permission restante au niveau du schéma. */
SELECT
    USER_NAME(grantee_principal_id) AS Principal,
    class_desc,
    permission_name,
    state_desc,
    SCHEMA_NAME(major_id) AS SchemaNom
FROM sys.database_permissions
WHERE
    grantee_principal_id =
        DATABASE_PRINCIPAL_ID(N'RoleLectureLabVentes')
    OR grantee_principal_id =
        DATABASE_PRINCIPAL_ID(N'UserLectureLabVentes')
ORDER BY Principal, class_desc, permission_name;
GO
