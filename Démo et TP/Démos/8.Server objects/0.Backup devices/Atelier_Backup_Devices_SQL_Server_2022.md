# Atelier - Créer et utiliser un Backup Device dans SQL Server 2022

## Fiche de l'atelier

| Élément | Description |
|---|---|
| Durée indicative | 20 à 30 minutes |
| Niveau | Initiation |
| Instance | `DESKTOP-463V422\FIRST` |
| Base de démonstration | `BackupDevice_Lab` |
| Backup Device | `Device_BackupDevice_Lab` |
| Outil | SQL Server Management Studio |

## Objectif

Cet atelier montre comment créer un périphérique logique de sauvegarde dans SSMS, l'utiliser pour sauvegarder une base, puis vérifier la sauvegarde.

## Explication brève

Un Backup Device associe un nom logique à un fichier de sauvegarde physique. Les commandes de sauvegarde peuvent ensuite utiliser ce nom au lieu du chemin complet.

## Étape 1 - Préparer la base de démonstration

Dans une nouvelle requête SSMS, exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
IF DB_ID(N'BackupDevice_Lab') IS NULL
    CREATE DATABASE BackupDevice_Lab;
GO

-- Place l'exécution dans la base de données indiquée.
USE BackupDevice_Lab;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
IF OBJECT_ID(N'dbo.Demo', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Demo
    (
        Id      int           NOT NULL PRIMARY KEY,
        Libelle nvarchar(100) NOT NULL
    );

    INSERT dbo.Demo (Id, Libelle)
    VALUES
        (1, N'Première ligne'),
        (2, N'Deuxième ligne'),
        (3, N'Troisième ligne');
END;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT *
FROM dbo.Demo;
GO
```

### Résultat attendu

La table contient trois lignes.

> Capture à intégrer : contenu de la table `dbo.Demo`.

## Étape 2 - Identifier le dossier de sauvegarde

Exécutez :

```sql
-- Vérifie l'identité, la version ou les propriétés de l'instance SQL Server.
SELECT SERVERPROPERTY(N'InstanceDefaultBackupPath') AS dossier_sauvegarde;
GO
```

Copiez le chemin retourné. Il correspond au dossier de sauvegarde par défaut de l'instance SQL Server.

### Explication brève

L'utilisation du dossier par défaut évite les problèmes d'autorisation du service SQL Server sur un dossier non préparé.

> Capture à intégrer : chemin de sauvegarde retourné par SQL Server.

## Étape 3 - Créer le Backup Device avec SSMS

Dans l'Explorateur d'objets :

1. développez **Server Objects** ;
2. cliquez avec le bouton droit sur **Backup Devices** ;
3. sélectionnez **New Backup Device** ;
4. saisissez le nom suivant :

```text
Device_BackupDevice_Lab
```

5. sélectionnez le type **File** ;
6. dans **Destination**, utilisez le dossier obtenu à l'étape précédente et ajoutez :

```text
BackupDevice_Lab.bak
```

Exemple :

```text
C:\...\MSSQL\Backup\BackupDevice_Lab.bak
```

7. cliquez sur **OK** ;
8. actualisez **Backup Devices**.

### Résultat attendu

`Device_BackupDevice_Lab` apparaît sous **Server Objects > Backup Devices**.

> Capture à intégrer : création puis affichage du Backup Device dans SSMS.

## Étape 4 - Vérifier le périphérique logique

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    type_desc,
    physical_name
FROM sys.backup_devices
WHERE name = N'Device_BackupDevice_Lab';
GO
```

### Résultat attendu

La requête affiche le nom logique, le type `DISK` et le chemin du fichier physique.

## Étape 5 - Sauvegarder la base avec le Backup Device

Exécutez :

```sql
-- Effectue une sauvegarde de la base vers la destination indiquée.
BACKUP DATABASE BackupDevice_Lab
TO Device_BackupDevice_Lab
WITH
    INIT,
    CHECKSUM,
    STATS = 10;
GO
```

### Explication brève

La commande utilise le nom logique `Device_BackupDevice_Lab`. SQL Server écrit la sauvegarde dans le fichier physique associé.

### Résultat attendu

L'onglet **Messages** indique que la sauvegarde s'est terminée correctement.

> Capture à intégrer : message de réussite de la sauvegarde.

## Étape 6 - Vérifier la sauvegarde

Exécutez :

```sql
-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
RESTORE VERIFYONLY
FROM Device_BackupDevice_Lab
WITH CHECKSUM;
GO
```

### Explication brève

`RESTORE VERIFYONLY` vérifie que la sauvegarde est lisible sans restaurer la base.

### Résultat attendu

```text
The backup set on file 1 is valid.
```

> Capture à intégrer : résultat de `RESTORE VERIFYONLY`.

## Validation de l'atelier

| Contrôle | Résultat attendu | Validé |
|---|---|---|
| Base de démonstration | `BackupDevice_Lab` visible | ☐ |
| Backup Device | `Device_BackupDevice_Lab` visible | ☐ |
| Fichier physique | Chemin affiché dans `sys.backup_devices` | ☐ |
| Sauvegarde | Commande terminée sans erreur | ☐ |
| Vérification | Backup set valide | ☐ |

## Nettoyage

Fermez les fenêtres utilisant `BackupDevice_Lab`, puis exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE IF EXISTS BackupDevice_Lab;
GO

-- Exécute la procédure système ou applicative nécessaire à cette étape.
EXEC master.dbo.sp_dropdevice
    @logicalname = N'Device_BackupDevice_Lab',
    @delfile = N'delfile';
GO
```

### Explication brève

Le nettoyage supprime la base, le périphérique logique et le fichier de sauvegarde créé par l'atelier.

## Points à retenir

- un Backup Device est un nom logique associé à un fichier physique ;
- le fichier est créé lors de la première sauvegarde ;
- le même périphérique peut être réutilisé par plusieurs commandes ;
- une sauvegarde doit être vérifiée après sa création.

## Références

- Microsoft Learn, [Backup Devices](https://learn.microsoft.com/en-us/sql/relational-databases/backup-restore/backup-devices-sql-server)
- Microsoft Learn, [Définir un périphérique logique de sauvegarde sur disque](https://learn.microsoft.com/en-us/sql/relational-databases/backup-restore/define-a-logical-backup-device-for-a-disk-file-sql-server)
