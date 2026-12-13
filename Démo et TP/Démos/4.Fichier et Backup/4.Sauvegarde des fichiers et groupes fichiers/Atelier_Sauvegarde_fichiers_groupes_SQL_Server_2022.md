# Atelier 4 — Sauvegarde d'un groupe de fichiers

## Objectif

Créer un groupe de fichiers secondaire, y placer une table, sauvegarder uniquement ce groupe avec SSMS et vérifier que le support obtenu est valide.

> Les opérations d'administration sont réalisées avec SSMS. La création de la table et les contrôles sont réalisés en T-SQL.

## Prérequis

- SQL Server 2022 et SQL Server Management Studio ;
- droits permettant de créer et sauvegarder une base ;
- accès au dossier de sauvegarde de l'instance SQL Server.

## 1. Créer la base

1. Dans l'Explorateur d'objets, cliquez avec le bouton droit sur **Databases**, puis sur **New Database**.
2. Nommez la base `FileBackupLabDB`.
3. Validez avec **OK**.

## 2. Ajouter le groupe et son fichier

Pour éviter une configuration incomplète, enregistrez les deux modifications séparément.

### 2.1 Ajouter le groupe de fichiers

1. Cliquez avec le bouton droit sur `FileBackupLabDB`, puis sur **Properties**.
2. Ouvrez la page **Filegroups**.
3. Cliquez sur **Add Filegroup** et saisissez `FG_ARCHIVE`.
4. Cliquez sur **OK** pour enregistrer le groupe.

### 2.2 Ajouter le fichier de données

1. Rouvrez **Properties**, puis la page **Files**.
2. Cliquez sur **Add** et configurez :

| Paramètre | Valeur |
|---|---|
| Logical Name | `FileBackupLabDB_Archive` |
| File Type | `ROWS Data` |
| Filegroup | `FG_ARCHIVE` |
| Initial Size | `64 MB` |
| Autogrowth | `64 MB` |
| Maximum Size | `1024 MB` |
| File Name | `FileBackupLabDB_Archive.ndf` |

3. Cliquez sur **OK**.

![Configuration du fichier d'archive](captures/01_configuration_fichier_archive.png)

### 2.3 Vérifier la configuration

```sql
-- Place l'exécution dans la base de données indiquée.
USE FileBackupLabDB;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, type_desc, is_read_only
FROM sys.filegroups;
GO
```

Résultat attendu : `PRIMARY` et `FG_ARCHIVE`, tous deux en lecture/écriture.

![Vérification des groupes de fichiers](captures/02_verification_groupes_fichiers.png)

## 3. Créer la table d'archive

```sql
-- Place l'exécution dans la base de données indiquée.
USE FileBackupLabDB;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA Lab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.DocumentArchive
(
    DocumentId    int IDENTITY(1,1) NOT NULL,
    NomDocument   nvarchar(100) NOT NULL,
    DateArchivage date NOT NULL,

    CONSTRAINT PK_Lab_DocumentArchive
        PRIMARY KEY CLUSTERED (DocumentId)
) ON FG_ARCHIVE;
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT INTO Lab.DocumentArchive (NomDocument, DateArchivage)
VALUES
    (N'Contrat-2024',  '2024-12-31'),
    (N'Factures-2025', '2025-12-31'),
    (N'Rapport-2026',  '2026-12-10');
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT DocumentId, NomDocument, DateArchivage
FROM Lab.DocumentArchive
ORDER BY DocumentId;
GO
```

Résultat attendu : **3 lignes**.

![Création de la table d'archive](captures/03_creation_table_archive.png)

## 4. Vérifier le modèle de récupération

1. Ouvrez **Properties > Options**.
2. Vérifiez que **Recovery model** est défini sur **Full**.
3. Cliquez sur **OK**.

![Modèle de récupération complet](captures/04_modele_recuperation_full.png)

> `FG_ARCHIVE` reste en lecture/écriture. Le passage en lecture seule n'est pas nécessaire pour cette démonstration et exigerait un accès exclusif à la base.

## 5. Sauvegarder uniquement `FG_ARCHIVE`

1. Cliquez avec le bouton droit sur `FileBackupLabDB`, puis sélectionnez **Tasks > Back Up**.
2. Dans la page **General** :
   - conservez **Backup type: Full** ;
   - sélectionnez **Files and filegroups** ;
   - cliquez sur `…` ;
   - sélectionnez uniquement `FG_ARCHIVE` et son fichier.

![Sélection du groupe FG_ARCHIVE](captures/05_selection_fg_archive.png)

3. Supprimez la destination proposée si nécessaire, puis ajoutez :

   `FileBackupLabDB_FG_ARCHIVE.bak`

![Destination de la sauvegarde](captures/06_destination_sauvegarde.png)

4. Dans **Media Options** :
   - sélectionnez **Back up to the existing media set** ;
   - sélectionnez **Overwrite all existing backup sets** ;
   - cochez **Verify backup when finished** ;
   - cochez **Perform checksum before writing to media** ;
   - laissez **Continue on error** décoché.

![Options de fiabilité](captures/07_options_checksum_verification.png)

5. Dans **Backup Options**, sélectionnez **Do not compress backup**.
6. Cliquez sur **OK**.

![Sauvegarde réussie](captures/08_sauvegarde_reussie.png)

## 6. Vérifier le support de sauvegarde

`RESTORE VERIFYONLY` vérifie que SQL Server peut lire le support et que sa structure est valide. Il ne restaure pas la base.

```sql
-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
RESTORE VERIFYONLY
FROM DISK =
N'C:\Program Files\Microsoft SQL Server\MSSQL16.FIRST\MSSQL\Backup\FileBackupLabDB_FG_ARCHIVE.bak'
WITH CHECKSUM;
GO
```

Résultat attendu : `The backup set on file 1 is valid.`

![Vérification du support](captures/09_verifyonly_valide.png)

## 7. Contrôler l'historique dans `msdb`

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT TOP (1)
    bs.database_name,
    bs.name AS NomSauvegarde,
    bs.type AS CodeType,
    bs.backup_start_date,
    bs.backup_finish_date,
    bs.has_backup_checksums,
    bmf.physical_device_name
FROM dbo.backupset AS bs
JOIN dbo.backupmediafamily AS bmf
    ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = N'FileBackupLabDB'
  AND bs.type = 'F'
ORDER BY bs.backup_finish_date DESC;
GO
```

Résultat attendu :

- `CodeType = F` : sauvegarde de fichier ou de groupe de fichiers ;
- `has_backup_checksums = 1` : sauvegarde créée avec une somme de contrôle.

![Contrôle de la sauvegarde dans msdb](captures/10_controle_msdb_type_f.png)

## Résultat de l'atelier

- La table `Lab.DocumentArchive` est stockée dans `FG_ARCHIVE`.
- Seul ce groupe de fichiers a été sauvegardé.
- Le support est lisible et contient des informations de checksum.
- Une restauration réelle d'un groupe de fichiers en lecture/écriture sous le modèle FULL nécessiterait également une chaîne cohérente de sauvegardes du journal ; elle n'est pas réalisée dans cet atelier centré sur la sauvegarde.

## Nettoyage facultatif

1. Fermez les fenêtres de requête utilisant `FileBackupLabDB`.
2. Dans SSMS, supprimez la base en activant **Close existing connections**.
3. Supprimez `FileBackupLabDB_FG_ARCHIVE.bak` du dossier de sauvegarde.
