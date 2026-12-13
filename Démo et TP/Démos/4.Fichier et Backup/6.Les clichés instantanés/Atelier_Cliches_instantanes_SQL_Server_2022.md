# Atelier 6 — Utiliser un cliché instantané de base de données

## Objectif

Créer un snapshot de base, modifier la base source, comparer les deux états puis revenir rapidement à l'état conservé dans le snapshot.

> Un snapshot est une vue statique en lecture seule, stockée sur la même instance que sa base source. Il ne remplace pas une sauvegarde.

## Prérequis

- SQL Server 2022 et SQL Server Management Studio ;
- droits permettant de créer et restaurer une base ;
- système de fichiers NTFS pour le fichier sparse du snapshot.

## 1. Créer la base

Dans SSMS, créez une base nommée `SnapshotLabDB` avec un seul fichier de données.

## 2. Créer les données initiales

```sql
-- Place l'exécution dans la base de données indiquée.
USE SnapshotLabDB;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA Lab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.Produit
(
    ProduitId  int IDENTITY(1,1) NOT NULL,
    NomProduit nvarchar(100) NOT NULL,
    Prix       decimal(10,2) NOT NULL,

    CONSTRAINT PK_Lab_Produit
        PRIMARY KEY CLUSTERED (ProduitId)
);
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT INTO Lab.Produit (NomProduit, Prix)
VALUES
    (N'Clavier', 35.00),
    (N'Souris',  20.00),
    (N'Écran',  220.00);
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT ProduitId, NomProduit, Prix
FROM Lab.Produit
ORDER BY ProduitId;
GO
```

Résultat attendu : **3 produits**.

## 3. Vérifier le nom logique du fichier de données

```sql
-- Place l'exécution dans la base de données indiquée.
USE SnapshotLabDB;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, physical_name
FROM sys.database_files
WHERE type_desc = N'ROWS';
GO
```

Le nom logique attendu est `SnapshotLabDB`.

![Nom logique du fichier de données](captures/01_nom_logique_fichier.png)

## 4. Créer le snapshot

La création d'un snapshot n'est pas disponible graphiquement dans SSMS. Elle s'effectue en T-SQL.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
CREATE DATABASE SnapshotLabDB_Snap
ON
(
    NAME = SnapshotLabDB,
    FILENAME =
    N'C:\Program Files\Microsoft SQL Server\MSSQL16.FIRST\MSSQL\DATA\SnapshotLabDB_Snap.ss'
)
AS SNAPSHOT OF SnapshotLabDB;
GO
```

> Le chemin doit correspondre au dossier `DATA` de l'instance. L'extension `.ss` permet d'identifier facilement le fichier sparse.

![Création du snapshot](captures/02_creation_snapshot.png)

Actualisez ensuite le dossier **Database Snapshots**. Le snapshot doit apparaître en lecture seule.

![Snapshot visible en lecture seule](captures/03_snapshot_lecture_seule.png)

## 5. Vérifier la relation entre la source et le snapshot

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, source_database_id, state_desc
FROM sys.databases
WHERE name IN
(
    N'SnapshotLabDB',
    N'SnapshotLabDB_Snap'
);
GO
```

La base source possède une valeur `NULL`. Le snapshot possède le `database_id` de la source dans `source_database_id`.

![Relation entre la source et le snapshot](captures/04_relation_source_snapshot.png)

## 6. Modifier la base source

```sql
-- Place l'exécution dans la base de données indiquée.
USE SnapshotLabDB;
GO

-- Insère les données de test nécessaires à la démonstration.
UPDATE Lab.Produit
SET Prix = 45.00
WHERE ProduitId = 1;

DELETE FROM Lab.Produit
WHERE ProduitId = 2;

INSERT INTO Lab.Produit (NomProduit, Prix)
VALUES (N'Imprimante', 180.00);
GO
```

![Modification de la base source](captures/05_modification_source.png)

## 7. Comparer les deux états

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT N'Source modifiée' AS Origine, *
FROM SnapshotLabDB.Lab.Produit
ORDER BY ProduitId;

SELECT N'Snapshot initial' AS Origine, *
FROM SnapshotLabDB_Snap.Lab.Produit
ORDER BY ProduitId;
GO
```

La source contient les modifications, tandis que le snapshot conserve les trois produits initiaux.

![Comparaison de la source et du snapshot](captures/06_comparaison_source_snapshot.png)

## 8. Revenir au snapshot

Exécutez le lot suivant depuis `master`. Les trois opérations doivent être lancées ensemble afin que la base soit immédiatement remise en mode multi-utilisateur.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Restaure ou inspecte la sauvegarde selon les options précisées.
ALTER DATABASE SnapshotLabDB
SET SINGLE_USER
WITH ROLLBACK IMMEDIATE;

RESTORE DATABASE SnapshotLabDB
FROM DATABASE_SNAPSHOT = N'SnapshotLabDB_Snap';

ALTER DATABASE SnapshotLabDB
SET MULTI_USER;
GO
```

![Retour au snapshot réussi](captures/07_retour_snapshot_reussi.png)

> Toutes les modifications réalisées après la création du snapshot sont abandonnées.

## 9. Vérifier les données rétablies

```sql
-- Place l'exécution dans la base de données indiquée.
USE SnapshotLabDB;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT ProduitId, NomProduit, Prix
FROM Lab.Produit
ORDER BY ProduitId;
GO
```

Résultat attendu :

- Clavier : `35.00` ;
- Souris : `20.00` ;
- Écran : `220.00` ;
- Imprimante absente.

![Données initiales rétablies](captures/08_donnees_initiales_retablies.png)

## Points essentiels

- Le snapshot fonctionne par copie avant écriture et utilise un fichier sparse.
- Il reste sur la même instance et dépend entièrement de la base source.
- Il ne protège pas contre la perte du stockage ou la corruption de la source.
- Un retour au snapshot reconstruit le journal et rompt la chaîne des sauvegardes du journal ; une nouvelle sauvegarde complète est ensuite nécessaire.
- Un seul snapshot de la source doit subsister au moment du retour.

> Les **T-SQL snapshot backups**, introduits dans SQL Server 2022, constituent une fonctionnalité différente des **database snapshots** utilisés dans cet atelier.

Références : [Database snapshots](https://learn.microsoft.com/en-us/sql/relational-databases/databases/database-snapshots-sql-server?view=sql-server-ver17) et [Revert a database to a snapshot](https://learn.microsoft.com/en-us/sql/relational-databases/databases/revert-a-database-to-a-database-snapshot?view=sql-server-ver17).

## Nettoyage facultatif

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE SnapshotLabDB_Snap;
GO
```

Supprimez ensuite `SnapshotLabDB` avec SSMS.
