# Atelier 9 — Change Tracking avec une base autonome

## Objectifs

À la fin de cet atelier, le participant saura :

- créer une base réservée au laboratoire ;
- activer Change Tracking au niveau de la base et des tables ;
- mémoriser un point de synchronisation ;
- détecter les insertions, modifications et suppressions ;
- retrouver les valeurs actuelles et les colonnes modifiées ;
- contrôler la validité d'une version de synchronisation ;
- supprimer complètement l'environnement de test.

> Change Tracking est un mécanisme léger de synchronisation. Il ne conserve ni l'identité de l'auteur ni les anciennes valeurs. Il ne remplace donc ni SQL Server Audit ni les tables temporelles.

**Base du laboratoire :** `ChangeTrackingLabDB`  
**Durée indicative :** 35 à 45 minutes

---

## Étape 1 — Créer la base du laboratoire

> **Explication brève :** Cette étape permet de créer la base du laboratoire afin de disposer de l'objet nécessaire au laboratoire.

Ce contrôle empêche de remplacer une base existante portant le même nom.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
IF DB_ID(N'ChangeTrackingLabDB') IS NOT NULL
BEGIN
    THROW 50001,
        N'ChangeTrackingLabDB existe déjà. Exécutez le nettoyage final ou choisissez un autre nom.',
        1;
END;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
CREATE DATABASE ChangeTrackingLabDB;
GO

-- Configure le modèle de récupération requis pour les sauvegardes et restaurations.
ALTER DATABASE ChangeTrackingLabDB
    SET RECOVERY SIMPLE;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    state_desc,
    recovery_model_desc,
    compatibility_level,
    containment_desc
FROM sys.databases
WHERE name = N'ChangeTrackingLabDB';
GO
```

**Résultat attendu :** base `ONLINE`, récupération `SIMPLE`, confinement `NONE` et compatibilité `160`.

> **Capture 1** — Création et propriétés de la nouvelle base.

---

## Étape 2 — Activer Change Tracking sur la base

> **Explication brève :** Cette étape permet d'activer Change Tracking sur la base afin de rendre la fonctionnalité opérationnelle.

```sql
-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
ALTER DATABASE ChangeTrackingLabDB
SET CHANGE_TRACKING = ON
(
    CHANGE_RETENTION = 2 DAYS,
    AUTO_CLEANUP = ON
);
GO

-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
SELECT
    DB_NAME(database_id) AS BaseDonnees,
    retention_period,
    retention_period_units_desc,
    is_auto_cleanup_on
FROM sys.change_tracking_databases
WHERE database_id = DB_ID(N'ChangeTrackingLabDB');
GO
```

La rétention doit être supérieure à l'intervalle maximal entre deux synchronisations d'une application.

**Résultat attendu :** rétention `2 DAYS` et nettoyage automatique à `1`.

> **Capture 2** — Configuration de Change Tracking au niveau de la base.

---

## Étape 3 — Créer les tables et les données initiales

> **Explication brève :** Cette étape permet de créer les tables et les données initiales afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Place l'exécution dans la base de données indiquée.
USE ChangeTrackingLabDB;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA Lab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.Client
(
    ClientID int NOT NULL,
    NomClient nvarchar(100) NOT NULL,
    Ville nvarchar(100) NOT NULL,
    Statut nvarchar(20) NOT NULL,
    CONSTRAINT PK_Lab_Client PRIMARY KEY (ClientID)
);
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.Commande
(
    CommandeID int NOT NULL,
    ClientID int NOT NULL,
    DateCommande date NOT NULL,
    Montant decimal(12,2) NOT NULL,
    Statut nvarchar(20) NOT NULL,
    CONSTRAINT PK_Lab_Commande PRIMARY KEY (CommandeID),
    CONSTRAINT FK_Lab_Commande_Client
        FOREIGN KEY (ClientID) REFERENCES Lab.Client(ClientID)
);
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT INTO Lab.Client
    (ClientID, NomClient, Ville, Statut)
VALUES
    (1, N'Alpha Conseil', N'Paris', N'Actif'),
    (2, N'Beta Industrie', N'Lyon', N'Actif'),
    (3, N'Gamma Services', N'Toulouse', N'Actif');

INSERT INTO Lab.Commande
    (CommandeID, ClientID, DateCommande, Montant, Statut)
VALUES
    (1001, 1, '20261201', 1250.00, N'Créée'),
    (1002, 2, '20261202',  780.00, N'Créée'),
    (1003, 3, '20261203', 2100.00, N'Validée');
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT * FROM Lab.Client ORDER BY ClientID;
SELECT * FROM Lab.Commande ORDER BY CommandeID;
GO
```

> **Capture 3** — Les deux tables et leurs données initiales.

---

## Étape 4 — Activer le suivi des tables

> **Explication brève :** Cette étape permet d'activer le suivi des tables afin de rendre la fonctionnalité opérationnelle.

Une table suivie doit posséder une clé primaire. Le suivi des colonnes ajoute un masque permettant d'identifier les colonnes touchées par une mise à jour.

```sql
-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
ALTER TABLE Lab.Client
ENABLE CHANGE_TRACKING
WITH (TRACK_COLUMNS_UPDATED = ON);
GO

-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
ALTER TABLE Lab.Commande
ENABLE CHANGE_TRACKING
WITH (TRACK_COLUMNS_UPDATED = ON);
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.PointSynchronisation
(
    NomApplication sysname NOT NULL,
    DerniereVersion bigint NOT NULL,
    CONSTRAINT PK_Lab_PointSynchronisation
        PRIMARY KEY (NomApplication)
);
GO

-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
INSERT INTO Lab.PointSynchronisation
    (NomApplication, DerniereVersion)
SELECT
    N'ApplicationDemo',
    CHANGE_TRACKING_CURRENT_VERSION();
GO

-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
SELECT
    s.name AS SchemaObjet,
    t.name AS TableObjet,
    ctt.is_track_columns_updated_on,
    ps.DerniereVersion
FROM sys.change_tracking_tables AS ctt
JOIN sys.tables AS t
    ON t.object_id = ctt.object_id
JOIN sys.schemas AS s
    ON s.schema_id = t.schema_id
CROSS JOIN Lab.PointSynchronisation AS ps
ORDER BY t.name;
GO
```

**Résultat attendu :** `Client` et `Commande` sont suivies, avec le suivi des colonnes à `1`.

> **Capture 4** — Tables suivies et version initiale.

---

## Étape 5 — Produire plusieurs changements

> **Explication brève :** Cette étape permet de produire plusieurs changements afin d'observer son effet dans SQL Server.

```sql
-- Génère plusieurs modifications afin d'observer leur traitement par SQL Server.
INSERT INTO Lab.Client
    (ClientID, NomClient, Ville, Statut)
VALUES
    (4, N'Delta Numérique', N'Nantes', N'Actif');

UPDATE Lab.Client
SET Ville = N'Lille',
    Statut = N'VIP'
WHERE ClientID = 1;

INSERT INTO Lab.Commande
    (CommandeID, ClientID, DateCommande, Montant, Statut)
VALUES
    (1004, 4, '20261210', 950.00, N'Créée');

UPDATE Lab.Commande
SET Montant = 1375.00,
    Statut = N'Validée'
WHERE CommandeID = 1001;

DELETE FROM Lab.Commande
WHERE CommandeID = 1002;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT * FROM Lab.Client ORDER BY ClientID;
SELECT * FROM Lab.Commande ORDER BY CommandeID;
GO
```

**Résultat attendu :** insertion et modification dans `Client`, puis insertion, modification et suppression dans `Commande`.

> **Capture 5** — État courant après les opérations.

---

## Étape 6 — Lire les changements avec CHANGETABLE

> **Explication brève :** Cette étape permet de lire les changements avec CHANGETABLE afin de vérifier le résultat obtenu.

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
DECLARE @DerniereVersion bigint =
(
    SELECT DerniereVersion
    FROM Lab.PointSynchronisation
    WHERE NomApplication = N'ApplicationDemo'
);

SELECT
    N'Client' AS TableSource,
    CT.ClientID AS ClePrimaire,
    CT.SYS_CHANGE_OPERATION AS Operation,
    CT.SYS_CHANGE_VERSION AS VersionChangement,
    CT.SYS_CHANGE_CREATION_VERSION AS VersionCreation
FROM CHANGETABLE(CHANGES Lab.Client, @DerniereVersion) AS CT
ORDER BY CT.SYS_CHANGE_VERSION, CT.ClientID;

SELECT
    N'Commande' AS TableSource,
    CT.CommandeID AS ClePrimaire,
    CT.SYS_CHANGE_OPERATION AS Operation,
    CT.SYS_CHANGE_VERSION AS VersionChangement,
    CT.SYS_CHANGE_CREATION_VERSION AS VersionCreation
FROM CHANGETABLE(CHANGES Lab.Commande, @DerniereVersion) AS CT
ORDER BY CT.SYS_CHANGE_VERSION, CT.CommandeID;
GO
```

- `I` : insertion ;
- `U` : mise à jour ;
- `D` : suppression.

> **Capture 6** — Les opérations détectées dans les deux tables.

---

## Étape 7 — Récupérer les valeurs actuelles

> **Explication brève :** Cette étape permet de récupérer les valeurs actuelles et précise le rôle de cette action dans le laboratoire.

Une jointure externe est nécessaire, car une ligne supprimée n'existe plus dans la table source.

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
DECLARE @DerniereVersion bigint =
(
    SELECT DerniereVersion
    FROM Lab.PointSynchronisation
    WHERE NomApplication = N'ApplicationDemo'
);

SELECT
    CT.CommandeID,
    CT.SYS_CHANGE_OPERATION AS Operation,
    C.ClientID,
    C.DateCommande,
    C.Montant,
    C.Statut
FROM CHANGETABLE(CHANGES Lab.Commande, @DerniereVersion) AS CT
LEFT JOIN Lab.Commande AS C
    ON C.CommandeID = CT.CommandeID
ORDER BY CT.CommandeID;
GO
```

**Observation :** les valeurs de la commande supprimée `1002` sont `NULL`.

> **Capture 7** — Valeurs actuelles et ligne supprimée.

---

## Étape 8 — Identifier les colonnes modifiées

> **Explication brève :** Cette étape permet d'identifier les colonnes modifiées et précise le rôle de cette action dans le laboratoire.

```sql
-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
DECLARE @DerniereVersion bigint =
(
    SELECT DerniereVersion
    FROM Lab.PointSynchronisation
    WHERE NomApplication = N'ApplicationDemo'
);

SELECT
    CT.ClientID,
    CHANGE_TRACKING_IS_COLUMN_IN_MASK
    (
        COLUMNPROPERTY(OBJECT_ID(N'Lab.Client'), N'NomClient', 'ColumnId'),
        CT.SYS_CHANGE_COLUMNS
    ) AS NomClientModifie,
    CHANGE_TRACKING_IS_COLUMN_IN_MASK
    (
        COLUMNPROPERTY(OBJECT_ID(N'Lab.Client'), N'Ville', 'ColumnId'),
        CT.SYS_CHANGE_COLUMNS
    ) AS VilleModifiee,
    CHANGE_TRACKING_IS_COLUMN_IN_MASK
    (
        COLUMNPROPERTY(OBJECT_ID(N'Lab.Client'), N'Statut', 'ColumnId'),
        CT.SYS_CHANGE_COLUMNS
    ) AS StatutModifie
FROM CHANGETABLE(CHANGES Lab.Client, @DerniereVersion) AS CT
WHERE CT.SYS_CHANGE_OPERATION = N'U';
GO

-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
DECLARE @DerniereVersion bigint =
(
    SELECT DerniereVersion
    FROM Lab.PointSynchronisation
    WHERE NomApplication = N'ApplicationDemo'
);

SELECT
    CT.CommandeID,
    CHANGE_TRACKING_IS_COLUMN_IN_MASK
    (
        COLUMNPROPERTY(OBJECT_ID(N'Lab.Commande'), N'Montant', 'ColumnId'),
        CT.SYS_CHANGE_COLUMNS
    ) AS MontantModifie,
    CHANGE_TRACKING_IS_COLUMN_IN_MASK
    (
        COLUMNPROPERTY(OBJECT_ID(N'Lab.Commande'), N'Statut', 'ColumnId'),
        CT.SYS_CHANGE_COLUMNS
    ) AS StatutModifie
FROM CHANGETABLE(CHANGES Lab.Commande, @DerniereVersion) AS CT
WHERE CT.SYS_CHANGE_OPERATION = N'U';
GO
```

**Résultats attendus :** `Ville` et `Statut` pour le client 1 ; `Montant` et `Statut` pour la commande 1001.

> **Capture 8** — Masques des colonnes modifiées.

---

## Étape 9 — Vérifier la validité de la version

> **Explication brève :** Cette étape permet de vérifier la validité de la version avant de poursuivre l'atelier.

```sql
-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
SELECT
    N'Client' AS TableSuivie,
    ps.DerniereVersion AS VersionApplication,
    CHANGE_TRACKING_MIN_VALID_VERSION
    (
        OBJECT_ID(N'Lab.Client')
    ) AS VersionMinimaleValide,
    CHANGE_TRACKING_CURRENT_VERSION() AS VersionCourante
FROM Lab.PointSynchronisation AS ps
WHERE ps.NomApplication = N'ApplicationDemo'

UNION ALL

SELECT
    N'Commande',
    ps.DerniereVersion,
    CHANGE_TRACKING_MIN_VALID_VERSION
    (
        OBJECT_ID(N'Lab.Commande')
    ),
    CHANGE_TRACKING_CURRENT_VERSION()
FROM Lab.PointSynchronisation AS ps
WHERE ps.NomApplication = N'ApplicationDemo';
GO
```

La version de l'application doit être supérieure ou égale à la version minimale valide. Sinon, une synchronisation complète est nécessaire.

> **Capture 9** — Versions de synchronisation des deux tables.

---

## Étape 10 — Valider la synchronisation

> **Explication brève :** Cette étape permet de valider la synchronisation avant de poursuivre l'atelier.

La nouvelle version est enregistrée uniquement après le traitement réussi des changements.

```sql
-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
UPDATE Lab.PointSynchronisation
SET DerniereVersion = CHANGE_TRACKING_CURRENT_VERSION()
WHERE NomApplication = N'ApplicationDemo';
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
DECLARE @DerniereVersion bigint =
(
    SELECT DerniereVersion
    FROM Lab.PointSynchronisation
    WHERE NomApplication = N'ApplicationDemo'
);

SELECT COUNT_BIG(*) AS NouveauxChangementsClient
FROM CHANGETABLE(CHANGES Lab.Client, @DerniereVersion) AS CT;

SELECT COUNT_BIG(*) AS NouveauxChangementsCommande
FROM CHANGETABLE(CHANGES Lab.Commande, @DerniereVersion) AS CT;
GO
```

**Résultat attendu :** `0` pour les deux tables.

> **Capture 10** — Aucun changement après validation.

---

## Étape 11 — Limites à retenir

> **Explication brève :** Cette étape présente « limites à retenir » et explique son utilité dans le laboratoire.

Change Tracking indique la clé, l'opération, la version et éventuellement les colonnes touchées. Il ne conserve ni l'utilisateur, ni l'ancienne valeur, ni l'historique complet.

- utilisez **SQL Server Audit** pour connaître les actions et leurs auteurs ;
- utilisez les **tables temporelles** pour conserver l'historique des valeurs.

---

## Étape 12 — Remise à zéro complète

> **Explication brève :** Cette étape présente « remise à zéro complète » et explique son utilité dans le laboratoire.

À exécuter uniquement après toutes les captures :

```sql
-- Place l'exécution dans la base de données indiquée.
USE ChangeTrackingLabDB;
GO

-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
IF EXISTS
(
    SELECT 1 FROM sys.change_tracking_tables
    WHERE object_id = OBJECT_ID(N'Lab.Commande')
)
BEGIN
    ALTER TABLE Lab.Commande DISABLE CHANGE_TRACKING;
END;

IF EXISTS
(
    SELECT 1 FROM sys.change_tracking_tables
    WHERE object_id = OBJECT_ID(N'Lab.Client')
)
BEGIN
    ALTER TABLE Lab.Client DISABLE CHANGE_TRACKING;
END;
GO

-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Configure ou interroge Change Tracking pour suivre les lignes modifiées.
ALTER DATABASE ChangeTrackingLabDB SET CHANGE_TRACKING = OFF;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
ALTER DATABASE ChangeTrackingLabDB
    SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE ChangeTrackingLabDB;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    DB_ID(N'ChangeTrackingLabDB') AS BaseLaboratoire;
GO
```

**Résultat attendu :** `BaseLaboratoire = NULL`.

> **Capture 11** — Preuve de la suppression complète du laboratoire.

## Références Microsoft

- [Activer et désactiver Change Tracking](https://learn.microsoft.com/fr-fr/sql/relational-databases/track-changes/enable-and-disable-change-tracking-sql-server?view=sql-server-ver16)
- [Utiliser Change Tracking](https://learn.microsoft.com/fr-fr/sql/relational-databases/track-changes/work-with-change-tracking-sql-server?view=sql-server-ver16)
- [CHANGETABLE](https://learn.microsoft.com/fr-fr/sql/relational-databases/system-functions/changetable-transact-sql?view=sql-server-ver16)
