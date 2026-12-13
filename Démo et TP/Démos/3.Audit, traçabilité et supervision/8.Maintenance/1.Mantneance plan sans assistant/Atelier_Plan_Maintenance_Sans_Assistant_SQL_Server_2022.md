# Atelier — Créer un plan de maintenance sans Assistant

## Objectifs

- créer manuellement un plan et son sous-plan dans le concepteur SSMS ;
- ajouter et configurer les tâches depuis la boîte à outils ;
- créer manuellement une contrainte de précédence sur succès ;
- exécuter, vérifier puis supprimer tous les éléments du labo.

## Éléments créés

| Élément | Nom ou emplacement |
|---|---|
| Plan | `PlanMaintenanceManuel_AW2022` |
| Sous-plan | `ControleEtSauvegarde_AW2022` |
| Base | `AdventureWorks2022` |
| Sauvegarde | `C:\SQLBackups\MaintenanceLabManuel\AdventureWorks2022_Manuel.bak` |
| Rapports | `C:\SQLBackups\MaintenanceLabManuel\Reports` |

> Le sous-plan reste sans planification : il est exécuté à la demande pendant l’atelier.

---

## Étape 1 — Vérifier l’état initial

> **Explication brève :** Cette étape permet de vérifier l’état initial avant de poursuivre l'atelier.

```sql
-- Vérifie l'identité, la version ou les propriétés de l'instance SQL Server.
SELECT
    SERVERPROPERTY('ProductVersion') AS VersionProduit,
    d.name,
    d.state_desc,
    d.compatibility_level
FROM sys.databases AS d
WHERE d.name = N'AdventureWorks2022';

SELECT
    servicename,
    status_desc,
    service_account
FROM sys.dm_server_services
WHERE servicename LIKE N'SQL Server Agent%';
GO

-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT name
FROM dbo.sysssispackages
WHERE name = N'PlanMaintenanceManuel_AW2022';

SELECT name
FROM dbo.sysjobs
WHERE name LIKE N'PlanMaintenanceManuel_AW2022%';
GO
```

Résultat attendu : base `ONLINE`, Agent `Running`, aucun ancien plan ni travail portant ce nom.

---

## Étape 2 — Préparer le dossier

> **Explication brève :** Cette étape permet de préparer le dossier pour les manipulations suivantes.

Créer :

```text
C:\SQLBackups\MaintenanceLabManuel
C:\SQLBackups\MaintenanceLabManuel\Reports
```

Dans les propriétés de sécurité de `MaintenanceLabManuel`, accorder **Modification** à :

```text
NT SERVICE\MSSQL$FIRST
```

Appliquer le droit au dossier, aux sous-dossiers et aux fichiers.

---

## Étape 3 — Créer le plan sans Assistant

> **Explication brève :** Cette étape permet de créer le plan sans Assistant afin de disposer de l'objet nécessaire au laboratoire.

Dans l’Explorateur d’objets :

1. développer **Management > Maintenance Plans** ;
2. faire un clic droit sur **Maintenance Plans** ;
3. sélectionner **New Maintenance Plan...** et non **Maintenance Plan Wizard** ;
4. saisir `PlanMaintenanceManuel_AW2022` ;
5. valider avec **OK**.

Le concepteur s’ouvre avec un premier sous-plan vide.

**Capture à prendre :** menu **New Maintenance Plan...** et plan vide.

---

## Étape 4 — Configurer le sous-plan

> **Explication brève :** Cette étape permet de configurer le sous-plan avec les paramètres nécessaires au laboratoire.

Dans la grille supérieure, double-cliquer sur `Subplan_1`, puis renseigner :

- **Name** : `ControleEtSauvegarde_AW2022` ;
- **Description** : `Contrôle complet puis sauvegarde vérifiée de AdventureWorks2022` ;
- **Schedule** : `Not scheduled (On Demand)` ;
- **Run as** : `SQL Server Agent service account`.

Valider avec **OK**.

**Capture à prendre :** propriétés du sous-plan.

---

## Étape 5 — Afficher la boîte à outils

> **Explication brève :** Cette étape permet d'afficher la boîte à outils afin de vérifier le résultat obtenu.

Si la boîte à outils n’est pas visible :

1. ouvrir le menu **View** ;
2. sélectionner **Toolbox** ;
3. développer **Maintenance Plan Tasks**.

Faire glisser sur la surface de conception :

1. **Check Database Integrity Task** ;
2. **Back Up Database Task**.

Placer la tâche d’intégrité au-dessus de la sauvegarde.

**Capture à prendre :** les deux tâches non encore reliées.

---

## Étape 6 — Configurer le contrôle d’intégrité

> **Explication brève :** Cette étape permet de configurer le contrôle d’intégrité avec les paramètres nécessaires au laboratoire.

Double-cliquer sur **Check Database Integrity Task** :

- **Connection** : `Local server connection` ;
- **Database(s)** : `Specific databases > AdventureWorks2022` ;
- **Include indexes** : coché ;
- **Physical Only** : décoché ;
- **Tablock** : décoché ;
- **Max Degree of Parallelism** : décoché.

Valider avec **OK**.

**Capture à prendre :** configuration finale du contrôle complet.

---

## Étape 7 — Configurer la sauvegarde

> **Explication brève :** Cette étape permet de configurer la sauvegarde avec les paramètres nécessaires au laboratoire.

Double-cliquer sur **Back Up Database Task**.

### Onglet General

- **Backup type** : `Full` ;
- **Database(s)** : `Specific databases > AdventureWorks2022` ;
- **Backup component** : `Database` ;
- **Back up to** : `Disk`.

### Onglet Destination

1. sélectionner **Back up databases across one or more files** ;
2. cliquer sur **Add** ;
3. sélectionner **File name** ;
4. saisir :

```text
C:\SQLBackups\MaintenanceLabManuel\AdventureWorks2022_Manuel.bak
```

> Saisir explicitement le nom **avec l’extension `.bak`**. Avec l’option **Back up databases across one or more files**, SSMS considère la valeur saisie comme le nom complet et n’ajoute pas automatiquement l’extension.

5. choisir **Overwrite** dans **If backup files exist**.

### Onglet Options

- **Set backup compression** : `Compress backup` ;
- **Backup set will expire** : décoché ;
- **Perform checksum** : coché ;
- **Verify backup integrity** : coché ;
- **Continue on error** : décoché ;
- **Copy-only backup** et chiffrement : décochés.

Valider avec **OK**.

**Captures à prendre :** destination et options de sauvegarde.

---

## Étape 8 — Créer manuellement la contrainte de précédence

> **Explication brève :** Cette étape permet de créer manuellement la contrainte de précédence afin de disposer de l'objet nécessaire au laboratoire.

1. sélectionner la tâche **Check Database Integrity** ;
2. faire glisser sa flèche verte vers **Back Up Database (Full)** ;
3. double-cliquer sur la flèche obtenue ;
4. vérifier **Evaluation operation = Constraint** et **Value = Success** ;
5. valider avec **OK**.

La flèche verte signifie que la sauvegarde démarre uniquement si le contrôle d’intégrité réussit.

**Capture à prendre :** les deux tâches reliées par la contrainte verte.

---

## Étape 9 — Configurer rapports et journalisation

> **Explication brève :** Cette étape permet de configurer rapports et journalisation avec les paramètres nécessaires au laboratoire.

Dans la barre d’outils du concepteur, cliquer sur **Reporting and Logging**, puis configurer :

- **Generate a text file report** : coché ;
- **Create a new file** : sélectionné ;
- **Folder** : `C:\SQLBackups\MaintenanceLabManuel\Reports` ;
- **Log extended information** : coché ;
- rapport par courrier et journalisation distante : décochés.

Valider avec **OK**, puis enregistrer le plan avec `Ctrl+S`.

**Capture à prendre :** fenêtre Reporting and Logging et plan enregistré.

---

## Étape 10 — Vérifier les objets créés

> **Explication brève :** Cette étape permet de vérifier les objets créés avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT name, createdate
FROM dbo.sysssispackages
WHERE name = N'PlanMaintenanceManuel_AW2022';

SELECT
    j.name AS TravailAgent,
    j.enabled,
    s.step_id,
    s.step_name,
    s.subsystem
FROM dbo.sysjobs AS j
LEFT JOIN dbo.sysjobsteps AS s
    ON s.job_id = j.job_id
WHERE j.name LIKE N'PlanMaintenanceManuel_AW2022%'
ORDER BY j.name, s.step_id;
GO
```

Résultat attendu : un package de maintenance et un travail SQL Server Agent.

---

## Étape 11 — Exécuter le plan

> **Explication brève :** Cette étape permet d'exécuter le plan afin d'observer son effet dans SQL Server.

1. enregistrer et fermer le concepteur ;
2. dans **Management > Maintenance Plans**, faire un clic droit sur `PlanMaintenanceManuel_AW2022` ;
3. sélectionner **Execute** ;
4. attendre l’état **Success**.

Consulter ensuite **View History** et développer l’exécution pour vérifier les deux tâches.

**Captures à prendre :** exécution réussie et historique détaillé.

---

## Étape 12 — Vérifier la sauvegarde

> **Explication brève :** Cette étape permet de vérifier la sauvegarde avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT TOP (1)
    bs.database_name,
    bs.backup_start_date,
    bs.backup_finish_date,
    CAST(bs.backup_size / 1048576.0 AS decimal(18,2)) AS TailleSourceMo,
    CAST(bs.compressed_backup_size / 1048576.0 AS decimal(18,2)) AS TailleCompresseeMo,
    bs.has_backup_checksums,
    bmf.physical_device_name
FROM dbo.backupset AS bs
JOIN dbo.backupmediafamily AS bmf
    ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = N'AdventureWorks2022'
  AND bs.type = N'D'
  AND bmf.physical_device_name
      LIKE N'C:\SQLBackups\MaintenanceLabManuel\%'
ORDER BY bs.backup_finish_date DESC;
GO
```

Résultat attendu : sauvegarde récente, taille compressée réduite, `has_backup_checksums = 1` et chemin physique du fichier produit. Le filtre porte volontairement sur le dossier afin de révéler une éventuelle erreur de nom ou d’extension.

---

## Étape 13 — Exécuter RESTORE VERIFYONLY

> **Explication brève :** Cette étape permet d'exécuter RESTORE VERIFYONLY afin d'observer son effet dans SQL Server.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
DECLARE @Fichier nvarchar(4000);

SELECT TOP (1)
    @Fichier = bmf.physical_device_name
FROM msdb.dbo.backupset AS bs
JOIN msdb.dbo.backupmediafamily AS bmf
    ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = N'AdventureWorks2022'
  AND bs.type = N'D'
  AND bmf.physical_device_name
      LIKE N'C:\SQLBackups\MaintenanceLabManuel\%'
ORDER BY bs.backup_finish_date DESC;

SELECT @Fichier AS FichierVerifie;

IF @Fichier IS NULL
    THROW 50001, N'Aucun fichier du laboratoire trouvé.', 1;

DECLARE @Commande nvarchar(max) =
    N'RESTORE VERIFYONLY FROM DISK = N'''
    + REPLACE(@Fichier, N'''', N'''''')
    + N''' WITH CHECKSUM;';

EXEC sys.sp_executesql @Commande;
GO
```

Résultat attendu :

```text
The backup set on file 1 is valid.
```

> Cette vérification ne remplace pas un véritable test de restauration sur une instance isolée.

---

## Étape 14 — Nettoyage obligatoire

> **Explication brève :** Cette étape présente « nettoyage obligatoire » et explique son utilité dans le laboratoire.

### Supprimer le plan et son travail

Dans **Management > Maintenance Plans** :

1. clic droit sur `PlanMaintenanceManuel_AW2022` ;
2. sélectionner **Delete** et confirmer ;
3. actualiser **Maintenance Plans** et **SQL Server Agent > Jobs**.

### Vérifier la suppression

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT name
FROM dbo.sysssispackages
WHERE name = N'PlanMaintenanceManuel_AW2022';

SELECT name
FROM dbo.sysjobs
WHERE name LIKE N'PlanMaintenanceManuel_AW2022%';
GO
```

Résultat attendu : aucune ligne.

### Supprimer les fichiers du labo

Vérifier le chemin exact, puis supprimer uniquement :

```text
C:\SQLBackups\MaintenanceLabManuel
```

Conserver SQL Server Agent démarré et vérifier que `AdventureWorks2022` reste `ONLINE`.

---

## Conclusion

La création manuelle offre davantage de contrôle que l’Assistant : choix précis des tâches, configuration de chaque composant et définition explicite des dépendances. Elle demande en contrepartie une validation plus rigoureuse du flux et de chaque option.
