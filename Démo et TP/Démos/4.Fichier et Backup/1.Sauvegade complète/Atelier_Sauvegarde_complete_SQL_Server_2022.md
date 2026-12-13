# Atelier — Réaliser une sauvegarde complète avec SSMS

> **État :** sauvegarde et contrôles validés sur SQL Server 2022. Le nettoyage final et sa capture restent à réaliser.

## Contexte

Une sauvegarde complète contient toutes les données de la base ainsi que la partie du journal nécessaire pour rendre cette sauvegarde cohérente. Elle constitue généralement le point de départ d'une stratégie comprenant ensuite des sauvegardes différentielles et, lorsque le modèle de récupération l'autorise, des sauvegardes du journal.

Dans cet atelier, la base et ses données sont préparées en T-SQL. La sauvegarde est réalisée avec l'interface graphique de SQL Server Management Studio.

## Objectifs

- Préparer une base de laboratoire en T-SQL.
- Réaliser une sauvegarde complète avec SSMS.
- Choisir un fichier de destination dédié.
- Activer la compression et les sommes de contrôle.
- Demander la vérification de la sauvegarde après sa création.
- Contrôler le résultat dans l'historique `msdb`.
- Nettoyer complètement la base et le fichier produits.

## Environnement

| Élément | Valeur |
|---|---|
| Instance | `DESKTOP-463V422\FIRST` |
| Version cible | SQL Server 2022 |
| Base | `FullBackupLabDB` |
| Table | `[Lab].[Commande]` |
| Type de sauvegarde | Complète |
| Destination | Répertoire de sauvegarde par défaut |
| Fichier | `FullBackupLabDB_Full.bak` |

## Permissions et sécurité

Pour le laboratoire, utiliser un compte membre du rôle serveur `sysadmin`.

En environnement réel, `BACKUP DATABASE` est notamment disponible pour les membres de `sysadmin`, `db_owner` et `db_backupoperator`. Le compte de service SQL Server doit disposer des droits d'écriture sur la destination. Les fichiers de sauvegarde doivent être protégés par des ACL restrictives.

L'atelier utilise le répertoire de sauvegarde par défaut de l'instance, déjà accessible au service SQL Server.

---

## 1. Préparer la base en T-SQL

Ouvrir **New Query**, sélectionner `master`, puis exécuter chaque bloc dans l'ordre.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
IF DB_ID(N'FullBackupLabDB') IS NOT NULL
BEGIN
    THROW 51000,
          N'La base FullBackupLabDB existe déjà. Arrêtez l''atelier ou effectuez le nettoyage.',
          1;
END;
```

Si aucun message d'erreur n'est retourné, exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
CREATE DATABASE FullBackupLabDB;
GO

-- Place l'exécution dans la base de données indiquée.
USE FullBackupLabDB;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA Lab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.Commande
(
    CommandeId   int IDENTITY(1,1) NOT NULL,
    Reference    nvarchar(30) NOT NULL,
    Montant      decimal(12,2) NOT NULL,
    DateCreation datetime2(0) NOT NULL
        CONSTRAINT DF_Lab_Commande_DateCreation
        DEFAULT SYSDATETIME(),

    CONSTRAINT PK_Lab_Commande
        PRIMARY KEY CLUSTERED (CommandeId)
);
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT INTO Lab.Commande (Reference, Montant)
VALUES
    (N'CMD-001', 125.50),
    (N'CMD-002', 480.00),
    (N'CMD-003', 79.90),
    (N'CMD-004', 315.25);
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT CommandeId, Reference, Montant, DateCreation
FROM Lab.Commande
ORDER BY CommandeId;
GO
```

### Résultat attendu

La base `FullBackupLabDB`, le schéma `Lab`, la table `Commande` et quatre lignes fictives sont créés sans erreur.

## 2. Ouvrir l'assistant de sauvegarde

Dans l'Explorateur d'objets :

1. Actualiser le dossier **Databases**.
2. Cliquer avec le bouton droit sur `FullBackupLabDB`.
3. Sélectionner **Tasks**.
4. Sélectionner **Back Up…**.

![Accès à la commande Back Up](captures/01_acces_sauvegarde.png)

## 3. Configurer la sauvegarde complète

Dans la page **General**, vérifier :

| Propriété | Valeur |
|---|---|
| Database | `FullBackupLabDB` |
| Recovery model | `FULL` dans l'environnement illustré |
| Backup type | `Full` |
| Copy-only backup | Non sélectionné |
| Backup component | `Database` |
| Back up to | `Disk` |

Une sauvegarde complète fonctionne aussi avec les modèles de récupération Simple et Journalisé en bloc. Le modèle de récupération influence surtout la gestion et les sauvegardes du journal.

### Pourquoi ne pas sélectionner Copy-only ?

Une sauvegarde complète `COPY_ONLY` ne devient pas la nouvelle base différentielle. Elle est adaptée à une sauvegarde exceptionnelle qui ne doit pas modifier la stratégie normale. Ici, une sauvegarde complète normale est attendue.

![Configuration générale de la sauvegarde](captures/02_sauvegarde_complete_destination.png)

## 4. Définir le fichier de destination

Dans la section **Destination** :

1. Sélectionner une éventuelle destination incorrecte, puis cliquer sur **Remove**.
2. Cliquer sur **Add…**.
3. Conserver le répertoire de sauvegarde par défaut de l'instance.
4. Saisir le nom :

```text
FullBackupLabDB_Full.bak
```

5. Valider avec **OK**.
6. Vérifier qu'une seule destination est présente.

![Choix du fichier FullBackupLabDB_Full.bak](captures/03_nom_fichier_sauvegarde.png)

## 5. Configurer la fiabilité du média

Ouvrir la page **Media Options**.

Pour le fichier exclusivement réservé à ce laboratoire :

1. Sélectionner **Back up to the existing media set**.
2. Sélectionner **Overwrite all existing backup sets**.

> Cette option écrase les jeux présents dans le fichier sélectionné. Vérifier que la destination est exactement `FullBackupLabDB_Full.bak` et qu'elle ne contient aucune sauvegarde utile.

Dans la section **Reliability** :

- sélectionner **Verify backup when finished** ;
- sélectionner **Perform checksum before writing to media** ;
- laisser **Continue on error** non sélectionné.

![Options de fiabilité de la sauvegarde](captures/04_options_fiabilite.png)

### Explication

- **Perform checksum before writing to media** vérifie les sommes de contrôle disponibles sur les pages et ajoute une somme de contrôle à la sauvegarde.
- **Verify backup when finished** contrôle la structure et la lisibilité logique du fichier après sa création.
- **Continue on error** autorise la poursuite malgré certaines erreurs. Cette option n'est pas appropriée pour une sauvegarde normale.

## 6. Configurer la compression

Ouvrir la page **Backup Options** et renseigner :

| Propriété | Valeur |
|---|---|
| Name | `FullBackupLabDB-Full Database Backup` |
| Description | `Sauvegarde complète du laboratoire SQL Server 2022` |
| Expiration | `0` jour pour le laboratoire |
| Compression | `Compress backup` |
| Encryption | Non utilisée dans cet atelier |

![Nom, description et compression](captures/05_options_compression.png)

La compression réduit généralement le volume écrit et les entrées-sorties, mais elle peut consommer davantage de processeur. SQL Server 2022 propose également une accélération de la compression avec Intel QAT lorsqu'un environnement compatible est disponible ; cette fonctionnalité n'est pas requise ici.

Le chiffrement est volontairement exclu de ce laboratoire : il nécessite un certificat ou une clé asymétrique et une procédure de sauvegarde séparée du certificat.

## 7. Exécuter la sauvegarde

1. Vérifier une dernière fois la base, le type `Full` et le fichier de destination.
2. Cliquer sur **OK**.
3. Attendre la fin de l'opération et de la vérification demandée.

### Résultat attendu

SSMS indique que la sauvegarde de `FullBackupLabDB` s'est terminée correctement.

En cas d'erreur d'accès au fichier, contrôler l'existence de la destination et les droits du compte de service SQL Server.

## 8. Contrôler l'historique dans msdb

Exécuter :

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
    bs.is_copy_only,
    bs.backup_size,
    bs.compressed_backup_size,
    bmf.physical_device_name
FROM dbo.backupset AS bs
JOIN dbo.backupmediafamily AS bmf
    ON bmf.media_set_id = bs.media_set_id
WHERE
    bs.database_name = N'FullBackupLabDB'
    AND bs.type = N'D'
ORDER BY bs.backup_finish_date DESC;
GO
```

![Contrôle de la sauvegarde dans msdb](captures/06_controle_historique_msdb.png)

### Résultat obtenu

- `database_name = FullBackupLabDB` ;
- `type = D`, correspondant à une sauvegarde complète de base ;
- `has_backup_checksums = 1` ;
- `is_copy_only = 0` ;
- le périphérique physique correspond à `FullBackupLabDB_Full.bak`.

La taille compressée peut être proche de la taille logique pour une très petite base. Le bénéfice de la compression devient plus visible avec davantage de données.

## 9. Limites et bonnes pratiques

- Une sauvegarde réussie n'est pas automatiquement une stratégie de restauration validée.
- Activer les checksums et tester régulièrement de vraies restaurations.
- Ne pas utiliser **Continue on error** pendant une sauvegarde normale.
- Protéger les fichiers de sauvegarde avec des ACL restrictives.
- Conserver des copies hors de l'instance et, idéalement, hors site.
- Définir la fréquence des sauvegardes selon les objectifs RPO et RTO.
- Ne pas stocker l'unique copie de sauvegarde sur le même volume que les fichiers de données.
- Chiffrer les sauvegardes contenant des données sensibles et protéger le certificat associé.

## 10. À retenir

- Une sauvegarde complète peut servir de base aux sauvegardes différentielles.
- `COPY_ONLY` est réservé aux sauvegardes ponctuelles qui ne doivent pas modifier la base différentielle.
- La compression réduit généralement le volume écrit.
- Le checksum aide à détecter certaines corruptions.
- La vérification demandée dans SSMS ne remplace pas un véritable test de restauration.
- Le compte de service SQL Server doit pouvoir écrire dans le dossier cible.

## 11. Nettoyage final

À effectuer uniquement après validation des captures.

### Supprimer la base avec SSMS

1. Fermer les fenêtres utilisant `FullBackupLabDB`.
2. Dans les fenêtres de requête restantes, sélectionner `master`.
3. Cliquer avec le bouton droit sur `FullBackupLabDB`.
4. Sélectionner **Delete**.
5. Cocher **Close existing connections**.
6. Vérifier que l'objet ciblé est exactement `FullBackupLabDB`.
7. Cliquer sur **OK** et actualiser **Databases**.

### Supprimer le fichier de laboratoire

1. Relever le chemin exact dans le résultat `msdb`.
2. Ouvrir le répertoire avec l'Explorateur Windows.
3. Vérifier que le fichier ciblé est exactement `FullBackupLabDB_Full.bak`.
4. Supprimer uniquement ce fichier.

### Contrôle final attendu

- `FullBackupLabDB` n'apparaît plus dans l'Explorateur d'objets.
- `FullBackupLabDB_Full.bak` n'existe plus dans le répertoire de sauvegarde.
- Les autres bases et fichiers de sauvegarde sont inchangés.

> **Capture à ajouter — Nettoyage terminé :** dossier **Databases** actualisé sans `FullBackupLabDB`.

## Références Microsoft Learn

- [Créer une sauvegarde complète](https://learn.microsoft.com/fr-fr/sql/relational-databases/backup-restore/create-a-full-database-backup-sql-server?view=sql-server-ver16)
- [Activer les sommes de contrôle](https://learn.microsoft.com/fr-fr/sql/relational-databases/backup-restore/enable-or-disable-backup-checksums-during-backup-or-restore-sql-server)
- [Compression des sauvegardes](https://learn.microsoft.com/fr-fr/sql/relational-databases/backup-restore/backup-compression-sql-server?view=sql-server-ver16)
- [Chiffrement des sauvegardes](https://learn.microsoft.com/fr-fr/sql/relational-databases/backup-restore/backup-encryption?view=sql-server-ver16)
