# Atelier 5 — Diagnostic et préparation d'une restauration de pages

## Objectif

Préparer une base pour la restauration de pages, contrôler son intégrité, consulter les pages suspectes et découvrir l'assistant **Restore Page** sans provoquer volontairement de corruption.

> SQL Server ne crée pas de « sauvegarde de pages » autonome. Une page endommagée est restaurée depuis une sauvegarde complète, de fichier ou de groupe de fichiers, puis remise à niveau avec les sauvegardes du journal.

## Prérequis

- SQL Server 2022 et SQL Server Management Studio ;
- droits permettant de créer, sauvegarder et restaurer une base ;
- utilisation exclusive d'une base de laboratoire.

## 1. Créer et configurer la base

1. Dans l'Explorateur d'objets, cliquez avec le bouton droit sur **Databases**, puis sur **New Database**.
2. Nommez la base `PageRestoreLabDB`.

![Création de la base](captures/01_creation_base.png)

3. Dans la page **Options**, configurez :
   - **Recovery model** : `Full` ;
   - **Page Verify** : `CHECKSUM` ;
   - **Compatibility level** : `SQL Server 2022 (160)`.
4. Cliquez sur **OK**.

![Options de récupération et de contrôle des pages](captures/02_options_full_checksum.png)

## 2. Créer des données réparties sur plusieurs pages

```sql
-- Place l'exécution dans la base de données indiquée.
USE PageRestoreLabDB;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA Lab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.PageTest
(
    Id     int IDENTITY(1,1) NOT NULL,
    Donnee char(4000) NOT NULL,

    CONSTRAINT PK_Lab_PageTest
        PRIMARY KEY CLUSTERED (Id)
);
GO

-- Insère les données de test nécessaires à la démonstration.
WITH N AS
(
    SELECT TOP (100)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS Numero
    FROM sys.all_objects
)
INSERT INTO Lab.PageTest (Donnee)
SELECT REPLICATE(CHAR(65 + ((Numero - 1) % 26)), 4000)
FROM N;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT COUNT(*) AS NombreLignes
FROM Lab.PageTest;
GO
```

Résultat attendu : **100 lignes**.

![Création des données de test](captures/03_creation_donnees_test.png)

## 3. Créer la chaîne de sauvegarde

La restauration d'une page sous le modèle FULL exige une sauvegarde contenant la page et une chaîne cohérente de journaux.

### 3.1 Sauvegarde complète

1. Cliquez avec le bouton droit sur `PageRestoreLabDB`, puis sélectionnez **Tasks > Back Up**.

![Accès à la sauvegarde](captures/04_acces_sauvegarde.png)

2. Dans **General**, configurez :
   - **Backup type** : `Full` ;
   - **Copy-only backup** : décoché ;
   - **Backup component** : `Database`.
3. Dans la liste **Destination**, supprimez toutes les destinations existantes.
4. Ajoutez une seule destination :

   `PageRestoreLabDB_Full.bak`

![Destination de la sauvegarde complète](captures/05_destination_sauvegarde_complete.png)

5. Dans **Media Options** :
   - sélectionnez **Overwrite all existing backup sets** ;
   - cochez **Verify backup when finished** ;
   - laissez **Continue on error** décoché.
6. Dans **Backup Options**, sélectionnez **Do not compress backup**.
7. Cliquez sur **OK** et attendez le message de réussite.

### 3.2 Sauvegarde du journal

1. Rouvrez **Tasks > Back Up**.
2. Sélectionnez **Backup type: Transaction Log**.
3. Supprimez la destination `.bak` de la liste.
4. Ajoutez une seule destination :

   `PageRestoreLabDB_Log1.trn`

5. Conservez les mêmes options de support, puis lancez la sauvegarde.

![Sauvegarde réussie](captures/06_sauvegarde_reussie.png)

> La sauvegarde complète doit réussir avant la première sauvegarde du journal. Chaque opération utilise une seule destination.

## 4. Contrôler l'intégrité physique

```sql
-- Contrôle l'intégrité des objets ou de la base de données.
DBCC CHECKDB (N'PageRestoreLabDB')
WITH PHYSICAL_ONLY, NO_INFOMSGS;
GO
```

Résultat attendu : `Commands completed successfully.`

![Contrôle DBCC CHECKDB réussi](captures/07_checkdb_reussi.png)

L'option `NO_INFOMSGS` masque les messages informatifs. En l'absence d'erreur, SQL Server affiche uniquement la réussite de la commande.

## 5. Consulter les pages suspectes

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    database_id,
    file_id,
    page_id,
    event_type,
    error_count,
    last_update_date
FROM msdb.dbo.suspect_pages
WHERE database_id = DB_ID(N'PageRestoreLabDB');
GO
```

Résultat attendu : aucune ligne, puisque la base est saine.

![Aucune page suspecte](captures/08_suspect_pages_vide.png)

La table `msdb.dbo.suspect_pages` contient uniquement les pages ayant rencontré une erreur d'E/S ou de cohérence, notamment les erreurs 823 ou 824.

## 6. Examiner l'assistant de restauration de pages

1. Cliquez avec le bouton droit sur `PageRestoreLabDB`.
2. Sélectionnez **Tasks > Restore > Page**.
3. Cliquez sur **Check Database Pages**.
4. Vérifiez que la grille **File ID / Page ID** reste vide.

![Assistant de restauration sans page endommagée](captures/09_assistant_pages_aucune_corruption.png)

Le message **No page selected to be restored** est normal. Le bouton **OK** reste désactivé puisqu'aucune page endommagée n'a été détectée.

Cliquez sur **Cancel**. Ne cliquez pas sur **Add** pour inventer un numéro de page.

## Comportement en situation réelle

Lorsqu'une page est réellement endommagée :

1. SQL Server enregistre généralement son `file_id` et son `page_id` dans `msdb.dbo.suspect_pages` ;
2. l'assistant propose la page détectée ;
3. SQL Server utilise la sauvegarde complète et les journaux nécessaires ;
4. une sauvegarde de fin de journal peut être créée avant la restauration ;
5. la page restaurée est remise dans un état cohérent avec la base.

La restauration de pages s'applique aux bases utilisant le modèle FULL ou BULK_LOGGED et uniquement aux groupes de fichiers en lecture/écriture.

Référence : [Restore Pages — Microsoft Learn](https://learn.microsoft.com/en-us/sql/relational-databases/backup-restore/restore-pages-sql-server?view=sql-server-ver16).

## Résultat de l'atelier

- La base utilise le modèle FULL et le contrôle de pages CHECKSUM.
- Une sauvegarde complète et une sauvegarde du journal sont disponibles.
- `DBCC CHECKDB` ne détecte aucune corruption physique.
- `suspect_pages` et l'assistant de restauration ne signalent aucune page endommagée.
- Aucune corruption volontaire ni restauration inutile n'est réalisée.

## Nettoyage facultatif

1. Fermez les fenêtres utilisant `PageRestoreLabDB`.
2. Supprimez la base avec SSMS en activant **Close existing connections**.
3. Supprimez du dossier de sauvegarde :
   - `PageRestoreLabDB_Full.bak` ;
   - `PageRestoreLabDB_Log1.trn`.
