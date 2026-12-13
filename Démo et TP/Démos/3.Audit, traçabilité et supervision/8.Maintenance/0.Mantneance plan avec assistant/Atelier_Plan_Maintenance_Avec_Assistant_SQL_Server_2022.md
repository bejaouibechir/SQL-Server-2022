# Atelier — Créer et tester un plan de maintenance avec l’Assistant

## Objectifs

À la fin de cet atelier, le participant saura :

- vérifier les prérequis d’un plan de maintenance ;
- créer un plan avec l’Assistant de SQL Server Management Studio ;
- contrôler l’intégrité de `AdventureWorks2022` avant sa sauvegarde ;
- produire une sauvegarde complète compressée, contrôlée et vérifiée ;
- exécuter le plan à la demande et lire son historique ;
- remettre l’environnement dans son état initial.

> Un plan de maintenance est un mécanisme d’administration. Il s’appuie sur SQL Server Agent et est enregistré dans `msdb`. Dans cet atelier, aucune planification récurrente n’est créée.

## Environnement

- SQL Server 2022 Developer Edition ;
- SQL Server Management Studio ;
- base `AdventureWorks2022` ;
- compte membre du rôle serveur fixe `sysadmin` ;
- dossier de travail : `C:\SQLBackups\MaintenanceLab`.

## Éléments créés

| Élément | Nom ou emplacement |
|---|---|
| Plan de maintenance | `PlanMaintenance_AW2022` |
| Sous-plan et travail SQL Server Agent | générés par l’Assistant |
| Sauvegarde | `C:\SQLBackups\MaintenanceLab\*.bak` |
| Rapport texte | `C:\SQLBackups\MaintenanceLab\Reports` |

---

## Étape 1 — Vérifier SQL Server et la base

> **Explication brève :** Cette étape permet de vérifier SQL Server et la base avant de poursuivre l'atelier.

Dans une nouvelle fenêtre de requête SSMS, exécuter :

```sql
-- Vérifie l'identité, la version ou les propriétés de l'instance SQL Server.
SELECT
    SERVERPROPERTY('ServerName')     AS InstanceSQL,
    SERVERPROPERTY('ProductVersion') AS VersionProduit,
    SERVERPROPERTY('ProductLevel')   AS NiveauMiseAJour,
    SERVERPROPERTY('Edition')        AS Edition;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    state_desc,
    recovery_model_desc,
    compatibility_level
FROM sys.databases
WHERE name = N'AdventureWorks2022';
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    servicename,
    status_desc,
    startup_type_desc,
    service_account
FROM sys.dm_server_services
WHERE servicename LIKE N'SQL Server Agent%';
GO
```

Résultat attendu :

- version majeure `16.x` ;
- base `AdventureWorks2022` dans l’état `ONLINE` ;
- service SQL Server Agent disponible.

> Si SQL Server Agent est arrêté, dans l’Explorateur d’objets, faire un clic droit sur **SQL Server Agent**, puis sélectionner **Start**. Actualiser ensuite l’Explorateur d’objets.

**Capture à prendre :** version, état de la base et état du service SQL Server Agent.

![Environnement SQL Server 2022 et Agent arrêté](captures/01_environnement_agent_arrete.png)

![SQL Server Agent démarré](captures/02_agent_running.png)

---

## Étape 2 — Vérifier qu’aucun ancien atelier ne subsiste

> **Explication brève :** Cette étape permet de vérifier qu’aucun ancien atelier ne subsiste avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT name
FROM dbo.sysssispackages
WHERE name = N'PlanMaintenance_AW2022';

SELECT name, enabled
FROM dbo.sysjobs
WHERE name LIKE N'PlanMaintenance_AW2022%';
GO
```

Résultat attendu : aucune ligne.

![Absence d’un ancien plan et d’un ancien travail](captures/03_preexistence_vide.png)

Si un résultat apparaît, supprimer l’ancien plan depuis **Management > Maintenance Plans** avant de continuer.

---

## Étape 3 — Préparer le dossier de sauvegarde

> **Explication brève :** Cette étape permet de préparer le dossier de sauvegarde pour les manipulations suivantes.

Dans l’Explorateur de fichiers, créer :

```text
C:\SQLBackups\MaintenanceLab
C:\SQLBackups\MaintenanceLab\Reports
```

Sur votre instance nommée `FIRST`, accorder le droit **Modify** au compte suivant :

```text
NT SERVICE\MSSQL$FIRST
```

Il s’agit du compte du **moteur SQL Server**, qui crée et écrit le fichier `.bak`. Ne pas utiliser `NT SERVICE\SQLAgent$FIRST` pour cette autorisation : SQL Server Agent lance le plan, mais l’opération de sauvegarde est exécutée par le moteur.

Dans l’Explorateur de fichiers :

1. clic droit sur `C:\SQLBackups\MaintenanceLab`, puis **Propriétés** ;
2. ouvrir l’onglet **Sécurité**, puis cliquer sur **Modifier** et **Ajouter** ;
3. saisir `NT SERVICE\MSSQL$FIRST` ;
4. cliquer sur **Vérifier les noms**, puis sur **OK** ;
5. autoriser **Modification**, **Lecture et exécution**, **Affichage du contenu du dossier**, **Lecture** et **Écriture** ;
6. appliquer les modifications à ce dossier, aux sous-dossiers et aux fichiers.

Pour connaître ce compte :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT servicename, service_account
FROM sys.dm_server_services
WHERE servicename LIKE N'SQL Server (%';
GO
```

> Le droit d’écriture doit être accordé à `NT SERVICE\MSSQL$FIRST`, pas seulement au compte Windows qui exécute SSMS.

**Capture à prendre :** dossier vide et compte de service identifié.

![Compte de service du moteur SQL Server](captures/04_compte_moteur.png)

![Autorisation Modification accordée au compte MSSQL FIRST](captures/05_acl_moteur_modify.png)

---

## Étape 4 — Ouvrir l’Assistant Plan de maintenance

> **Explication brève :** Cette étape permet d'ouvrir l’Assistant Plan de maintenance et précise le rôle de cette action dans le laboratoire.

Dans l’Explorateur d’objets :

1. Développer **Management**.
2. Faire un clic droit sur **Maintenance Plans**.
3. Sélectionner **Maintenance Plan Wizard**.
4. Cliquer sur **Next**.

**Capture à prendre :** menu contextuel avec **Maintenance Plan Wizard**.

![Ouverture de Maintenance Plan Wizard](captures/06_menu_wizard.png)

![Page d’accueil de l’Assistant](captures/07_wizard_accueil.png)

---

## Étape 5 — Nommer le plan et conserver une exécution à la demande

> **Explication brève :** Cette étape permet de nommer le plan et conserver une exécution à la demande et précise le rôle de cette action dans le laboratoire.

Renseigner :

- **Name** : `PlanMaintenance_AW2022` ;
- **Description** : `Contrôle d’intégrité et sauvegarde complète de AdventureWorks2022` ;
- **Run as** : `SQL Server Agent Service Account` ;
- option : **Single schedule for the entire plan or no schedule** ;
- planification : **Not scheduled (On Demand)**.

Cliquer sur **Next**.

> L’absence de planification évite qu’un travail pédagogique continue à s’exécuter après l’atelier.

**Capture à prendre :** nom, description et absence de planification.

![Propriétés du plan exécuté à la demande](captures/08_proprietes_plan.png)

---

## Étape 6 — Choisir uniquement les tâches nécessaires

> **Explication brève :** Cette étape permet de choisir uniquement les tâches nécessaires et précise le rôle de cette action dans le laboratoire.

Cocher :

1. **Check Database Integrity** ;
2. **Back Up Database (Full)**.

Ne pas sélectionner :

- **Shrink Database** : le rétrécissement périodique favorise la fragmentation et la croissance répétée des fichiers ;
- les tâches d’index et de statistiques dans ce premier atelier : elles doivent être décidées à partir de mesures, et non appliquées systématiquement à toutes les bases.

Cliquer sur **Next**.

**Capture à prendre :** les deux tâches sélectionnées.

![Sélection des tâches d’intégrité et de sauvegarde](captures/09_taches_selectionnees.png)

---

## Étape 7 — Définir l’ordre d’exécution

> **Explication brève :** Cette étape permet de définir l’ordre d’exécution afin de disposer de l'objet nécessaire au laboratoire.

Placer les tâches dans cet ordre :

1. **Check Database Integrity** ;
2. **Back Up Database (Full)**.

L’objectif est de ne pas fabriquer volontairement une nouvelle sauvegarde après la détection d’une incohérence non traitée.

Cliquer sur **Next**.

**Capture à prendre :** ordre des deux tâches.

---

## Étape 8 — Configurer le contrôle d’intégrité

> **Explication brève :** Cette étape permet de configurer le contrôle d’intégrité avec les paramètres nécessaires au laboratoire.

Dans **Define Check Database Integrity Task** :

1. ouvrir la liste **Databases** ;
2. sélectionner **These databases** ;
3. cocher uniquement `AdventureWorks2022` ;
4. laisser **Include indexes** coché ;
5. décocher **Physical Only** afin d’effectuer le contrôle logique et physique complet dans ce labo ;
6. laisser **Tablock** et **Max Degree of Parallelism** décochés ;
7. cliquer sur **Next**.

Le plan exécutera l’équivalent fonctionnel d’un contrôle `DBCC CHECKDB` sur la base sélectionnée.

**Capture à prendre :** `AdventureWorks2022` comme seule base ciblée.

![Sélection de la base pour le contrôle d’intégrité](captures/10_base_integrite.png)

![Options finales du contrôle d’intégrité complet](captures/12_integrite_complete.png)

---

## Étape 9 — Configurer la sauvegarde complète

> **Explication brève :** Cette étape permet de configurer la sauvegarde complète avec les paramètres nécessaires au laboratoire.

Dans **Define Back Up Database (Full) Task** :

1. onglet **General** : sélectionner uniquement `AdventureWorks2022` ;
2. conserver **Database** comme composant et **Disk** comme destination ;
3. onglet **Destination** : conserver **Back up databases across one or more files** ;
4. cliquer sur **Add**, sélectionner **File name**, puis saisir le chemin complet `C:\SQLBackups\MaintenanceLab\AdventureWorks2022.bak` ;
5. dans **If backup files exist**, choisir **Overwrite** afin qu’une nouvelle exécution du labo ne concatène pas plusieurs jeux de sauvegarde dans le même fichier ;
6. valider la destination avec **OK**.

Dans la page ou l’onglet **Backup Options** :

- choisir **Compress backup** ;
- décocher **Backup set will expire** : la rétention du fichier est gérée manuellement à la fin de ce labo ;
- cocher **Perform checksum** ;
- cocher **Verify backup integrity** ;
- laisser **Continue on error** décoché, si cette option est proposée ;
- ne pas activer le chiffrement dans cet atelier : il nécessite un certificat de sauvegarde préparé et sauvegardé séparément.

Cliquer sur **Next**.

> La vérification confirme que le fichier est lisible et structurellement cohérent. Elle ne remplace pas un test périodique de restauration sur une instance isolée.

**Captures à prendre :** base et destination, puis options compression/checksum/vérification.

![Sélection de la base à sauvegarder](captures/11_base_sauvegarde.png)

![Destination complète du fichier de sauvegarde](captures/13_destination_sauvegarde.png)

![Compression, checksum et vérification de la sauvegarde](captures/14_options_sauvegarde.png)

---

## Étape 10 — Configurer le rapport du plan

> **Explication brève :** Cette étape permet de configurer le rapport du plan avec les paramètres nécessaires au laboratoire.

Cocher **Write a report to a text file**, puis indiquer :

```text
C:\SQLBackups\MaintenanceLab\Reports
```

Ne pas sélectionner l’envoi par courrier électronique dans ce labo.

Si l’Assistant a déjà été terminé avec le chemin par défaut :

1. ouvrir le plan avec **Modify** ;
2. dans la barre d’outils du concepteur, cliquer sur **Reporting and Logging**, immédiatement à droite de **Manage Connections** ;
3. cocher **Generate a text file report** et **Create a new file** ;
4. saisir `C:\SQLBackups\MaintenanceLab\Reports` dans **Folder** ;
5. cocher **Log extended information**, puis valider avec **OK** ;
6. enregistrer le plan avec `Ctrl+S`.

Cliquer sur **Next**.

**Capture à prendre :** destination du rapport.

![Configuration des rapports et de la journalisation](captures/15_reporting_logging.png)

---

## Étape 11 — Créer le plan

> **Explication brève :** Cette étape permet de créer le plan afin de disposer de l'objet nécessaire au laboratoire.

Dans la page de synthèse :

1. vérifier le nom du plan ;
2. vérifier les deux tâches et leur ordre ;
3. vérifier l’absence de planification ;
4. cliquer sur **Finish** ;
5. contrôler que toutes les opérations affichent **Success** ;
6. cliquer sur **Close**.

Actualiser **Management > Maintenance Plans**.

**Capture à prendre :** synthèse finale avec tous les états à **Success**.

![Synthèse de l’Assistant avant création](captures/16_complete_wizard.png)

![Plan enregistré dans le concepteur](captures/17_plan_enregistre.png)

---

## Étape 12 — Vérifier le plan et son travail SQL Server Agent

> **Explication brève :** Cette étape permet de vérifier le plan et son travail SQL Server Agent avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    name,
    createdate
FROM dbo.sysssispackages
WHERE name = N'PlanMaintenance_AW2022';

SELECT
    j.name AS TravailAgent,
    j.enabled,
    s.step_id,
    s.step_name,
    s.subsystem
FROM dbo.sysjobs AS j
LEFT JOIN dbo.sysjobsteps AS s
    ON s.job_id = j.job_id
WHERE j.name LIKE N'PlanMaintenance_AW2022%'
ORDER BY j.name, s.step_id;
GO
```

Résultat attendu : un package de maintenance et un travail SQL Server Agent associés au plan.

**Capture à prendre :** résultats des deux requêtes.

---

## Étape 13 — Exécuter le plan à la demande

> **Explication brève :** Cette étape permet d'exécuter le plan à la demande afin d'observer son effet dans SQL Server.

Dans **Management > Maintenance Plans** :

1. faire un clic droit sur `PlanMaintenance_AW2022` ;
2. sélectionner **Execute** ;
3. attendre la fin de l’exécution ;
4. vérifier que le contrôle d’intégrité et la sauvegarde réussissent.

En cas d’échec de sauvegarde, vérifier en priorité :

- que SQL Server Agent est démarré ;
- que le dossier existe ;
- que le compte de service SQL Server possède le droit **Modify** sur le dossier ;
- que l’espace disque est suffisant.

**Capture à prendre :** fenêtre d’exécution terminée avec succès.

![Commande Execute du plan](captures/18_execute_menu.png)

![Exécution du plan terminée avec succès](captures/19_execution_success.png)

---

## Étape 14 — Vérifier le fichier et l’historique de sauvegarde

> **Explication brève :** Cette étape permet de vérifier le fichier et l’historique de sauvegarde avant de poursuivre l'atelier.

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
  AND bmf.physical_device_name LIKE N'C:\SQLBackups\MaintenanceLab\%'
ORDER BY bs.backup_finish_date DESC;
GO
```

Résultat attendu : une sauvegarde complète récente, compressée, avec `has_backup_checksums = 1`.

Vérifier également que le fichier `.bak` existe dans le dossier de l’atelier.

**Capture à prendre :** historique et fichier `.bak` créé.

![Historique de la sauvegarde compressée avec checksum](captures/21_historique_sauvegarde.png)

---

## Étape 15 — Vérifier explicitement la sauvegarde

> **Explication brève :** Cette étape permet de vérifier explicitement la sauvegarde avant de poursuivre l'atelier.

Le script suivant retrouve le dernier fichier produit par l’atelier et exécute `RESTORE VERIFYONLY` :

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
  AND bmf.physical_device_name LIKE N'C:\SQLBackups\MaintenanceLab\%'
ORDER BY bs.backup_finish_date DESC;

IF @Fichier IS NULL
    THROW 50001, N'Aucune sauvegarde de l’atelier n’a été trouvée.', 1;

DECLARE @Commande nvarchar(max) =
    N'RESTORE VERIFYONLY FROM DISK = N'''
    + REPLACE(@Fichier, N'''', N'''''')
    + N''' WITH CHECKSUM;';

EXEC sys.sp_executesql @Commande;
GO
```

Résultat attendu : le jeu de sauvegarde est valide.

> `RESTORE VERIFYONLY` ne restaure pas la base. Un véritable test de restauration reste indispensable dans une procédure d’exploitation.

**Capture à prendre :** message de validation de la sauvegarde.

![Validation RESTORE VERIFYONLY avec CHECKSUM](captures/22_restore_verifyonly.png)

---

## Étape 16 — Consulter l’historique d’exécution

> **Explication brève :** Cette étape permet de consulter l’historique d’exécution afin de vérifier le résultat obtenu.

Dans l’Explorateur d’objets :

1. développer **SQL Server Agent > Jobs** ;
2. repérer le travail commençant par `PlanMaintenance_AW2022` ;
3. faire un clic droit, puis **View History** ;
4. développer l’exécution ;
5. contrôler l’état et la durée de chaque étape.

Consulter aussi le rapport texte dans le dossier `Reports`.

**Capture à prendre :** historique du travail avec état réussi.

![Historique réussi des deux tâches](captures/20_historique_success.png)

---

## Étape 17 — Bonnes pratiques à retenir

> **Explication brève :** Cette étape présente « bonnes pratiques à retenir » et explique son utilité dans le laboratoire.

- Ne pas utiliser **Shrink Database** comme maintenance périodique.
- Ne pas reconstruire tous les index sans mesurer fragmentation, volume et fenêtre disponible.
- Séparer les plans critiques si leurs fréquences ou fenêtres diffèrent.
- Protéger les dossiers de sauvegarde par des ACL et superviser leur capacité.
- Activer compression, checksum et vérification lorsque le contexte le permet.
- Tester régulièrement une restauration complète, pas uniquement `VERIFYONLY`.
- Surveiller l’historique SQL Server Agent et alerter sur les échecs.
- Éviter le chevauchement avec les sauvegardes, ETL et traitements métier.

---

## Étape 18 — Remise à zéro obligatoire

> **Explication brève :** Cette étape présente « remise à zéro obligatoire » et explique son utilité dans le laboratoire.

### 18.1 Supprimer le plan et son travail

Dans **Management > Maintenance Plans** :

1. faire un clic droit sur `PlanMaintenance_AW2022` ;
2. sélectionner **Delete** ;
3. confirmer la suppression ;
4. actualiser **Maintenance Plans** et **SQL Server Agent > Jobs**.

![Commande de suppression du plan](captures/23_suppression_menu.png)

![Confirmation de suppression du plan](captures/24_confirmation_suppression.png)

![Dossier Maintenance Plans après suppression](captures/25_plan_supprime.png)

### 18.2 Vérifier la suppression dans `msdb`

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT name
FROM dbo.sysssispackages
WHERE name = N'PlanMaintenance_AW2022';

SELECT name
FROM dbo.sysjobs
WHERE name LIKE N'PlanMaintenance_AW2022%';
GO
```

Résultat attendu : aucune ligne dans les deux jeux de résultats.

![Vérification de la suppression du package et du travail](captures/26_verification_nettoyage.png)

> Si le travail subsiste après la suppression du plan, le supprimer manuellement depuis **SQL Server Agent > Jobs**, uniquement après avoir vérifié son nom exact.

### 18.3 Supprimer uniquement les fichiers du labo

Dans l’Explorateur de fichiers, vérifier que le chemin est exactement :

```text
C:\SQLBackups\MaintenanceLab
```

Supprimer ensuite les fichiers `.bak`, les rapports et le dossier `MaintenanceLab`. Ne supprimer aucun autre dossier de sauvegarde.

### 18.4 Contrôle final

- aucun plan `PlanMaintenance_AW2022` ;
- aucun travail SQL Server Agent portant ce nom ;
- aucun fichier du labo dans `C:\SQLBackups\MaintenanceLab` ;
- base `AdventureWorks2022` toujours `ONLINE` ;
- SQL Server Agent peut rester démarré pour les ateliers suivants.

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, state_desc
FROM sys.databases
WHERE name = N'AdventureWorks2022';
GO
```

---

## Conclusion

L’Assistant facilite la création d’un plan, mais il ne remplace ni le choix raisonné des tâches, ni la supervision, ni les tests de restauration. Un plan de maintenance doit être adapté au volume, aux objectifs de reprise et aux contraintes du processus métier.
