# Atelier 3 — Récupération avec le modèle complet

## Objectif

Mettre en œuvre une chaîne de restauration simple sous SQL Server 2022 :

1. sauvegarde complète de la base ;
2. sauvegarde du journal après l'ajout de données ;
3. suppression accidentelle des données ;
4. restauration de la sauvegarde complète et du journal.

> Les opérations d'administration sont réalisées dans SSMS. La création de la table et les manipulations de données sont réalisées en T-SQL.

## Prérequis

- SQL Server 2022 et SQL Server Management Studio ;
- droits permettant de créer, sauvegarder et restaurer une base ;
- dossier de sauvegarde accessible au compte de service SQL Server.

## 1. Créer la base en modèle de récupération complet

1. Dans l'Explorateur d'objets, cliquez avec le bouton droit sur **Databases** puis sur **New Database**.
2. Nommez la base `FullRecoveryLabDB`.
3. Dans la page **Options**, sélectionnez le modèle de récupération **Full**.
4. Validez avec **OK**.

## 2. Créer les données initiales

Ouvrez une nouvelle requête et exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE FullRecoveryLabDB;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA Lab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.Region
(
    RegionId  int IDENTITY(1,1) NOT NULL,
    NomRegion nvarchar(50) NOT NULL,
    Pays      nvarchar(50) NOT NULL,
    CONSTRAINT PK_Lab_Region
        PRIMARY KEY CLUSTERED (RegionId)
);
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT INTO Lab.Region (NomRegion, Pays)
VALUES
    (N'Paris',    N'France'),
    (N'Lyon',     N'France'),
    (N'New York', N'États-Unis'),
    (N'Berlin',   N'Allemagne'),
    (N'Milan',    N'Italie'),
    (N'Alger',    N'Algérie');
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT RegionId, NomRegion, Pays
FROM Lab.Region
ORDER BY RegionId;
GO
```

Résultat attendu : **6 lignes**.

![Données initiales](captures/01_donnees_initiales.png)

## 3. Effectuer la sauvegarde complète

1. Cliquez avec le bouton droit sur `FullRecoveryLabDB` puis sélectionnez **Tasks > Back Up**.
2. Sélectionnez le type **Full** et le composant **Database**.
3. Choisissez la destination disque :

   `FullRecoveryLabDB_Full.bak`

4. Dans **Media Options**, sélectionnez **Overwrite all existing backup sets** si le fichier existe déjà.
5. Activez **Perform checksum before writing to media** et **Verify backup when finished**.
6. Dans **Backup Options**, activez la compression puis lancez la sauvegarde.

> Cette sauvegarde complète est indispensable avant la première sauvegarde du journal.

## 4. Ajouter les données à protéger

```sql
-- Place l'exécution dans la base de données indiquée.
USE FullRecoveryLabDB;
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT INTO Lab.Region (NomRegion, Pays)
VALUES
    (N'Madrid',   N'Espagne'),
    (N'Lisbonne', N'Portugal');
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT RegionId, NomRegion, Pays
FROM Lab.Region
ORDER BY RegionId;
GO
```

Résultat attendu : **8 lignes**.

![Données avant la sauvegarde du journal](captures/02_donnees_avant_sauvegarde_journal.png)

## 5. Sauvegarder le journal des transactions

1. Cliquez avec le bouton droit sur la base puis sélectionnez **Tasks > Back Up**.

![Accès à la sauvegarde](captures/03_acces_sauvegarde_journal.png)

2. Dans **Backup type**, choisissez **Transaction Log**.
3. Supprimez la destination proposée, cliquez sur **Add** et créez :

   `FullRecoveryLabDB_Log_Demo.trn`

![Fichier de sauvegarde du journal](captures/04_fichier_sauvegarde_journal.png)

4. Activez le contrôle par somme de contrôle, la vérification après sauvegarde et la compression.
5. Lancez la sauvegarde.

À cet instant, les huit lignes sont protégées par la chaîne suivante :

`FullRecoveryLabDB_Full.bak` → `FullRecoveryLabDB_Log_Demo.trn`

## 6. Simuler une suppression accidentelle

```sql
-- Place l'exécution dans la base de données indiquée.
USE FullRecoveryLabDB;
GO

-- Retire les données de test afin de préparer ou nettoyer le scénario.
DELETE FROM Lab.Region;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT RegionId, NomRegion, Pays
FROM Lab.Region;
GO
```

Résultat attendu : **8 lignes supprimées**, puis un résultat vide.

![Suppression des données](captures/05_suppression_donnees.png)

## 7. Restaurer la base jusqu'à la dernière sauvegarde du journal

1. Cliquez avec le bouton droit sur `FullRecoveryLabDB` puis sélectionnez **Tasks > Restore > Database**.
2. Conservez la source **Database**.
3. Dans **Timeline**, conservez **Last backup taken**.
4. Vérifiez que le plan contient exactement :
   - une sauvegarde de type **Full** ;
   - une sauvegarde de type **Transaction Log**.

![Plan de restauration](captures/06_plan_restauration.png)

5. Dans la page **Options** :
   - cochez **Overwrite the existing database (WITH REPLACE)** ;
   - décochez **Take tail-log backup before restore** ;
   - cochez **Close existing connections to destination database** ;
   - conservez **RESTORE WITH RECOVERY**.

![Options de restauration](captures/07_options_restauration.png)

> `WITH REPLACE` est utilisé ici volontairement : la suppression non sauvegardée doit être abandonnée afin de revenir au dernier journal sauvegardé. Cette option ne doit pas être banalisée en production.

6. Cliquez sur **OK** et attendez la confirmation de la restauration.

![Restauration réussie](captures/08_restauration_reussie.png)

## 8. Vérifier les données restaurées

```sql
-- Place l'exécution dans la base de données indiquée.
USE FullRecoveryLabDB;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT RegionId, NomRegion, Pays
FROM Lab.Region
ORDER BY RegionId;
GO
```

Résultat attendu : les **8 lignes**, dont Madrid et Lisbonne, sont de nouveau disponibles.

![Données restaurées](captures/09_donnees_restaurees.png)

## Résultat de l'atelier

- La sauvegarde complète fournit la base de la restauration.
- La sauvegarde du journal conserve les modifications réalisées après cette sauvegarde complète.
- La restauration **Full + Log** récupère les données jusqu'à la dernière sauvegarde du journal.
- Les opérations réalisées après ce journal et non sauvegardées sont perdues.

## Nettoyage facultatif

1. Fermez les fenêtres de requête utilisant `FullRecoveryLabDB`.
2. Dans SSMS, cliquez avec le bouton droit sur la base puis sélectionnez **Delete**.
3. Cochez **Close existing connections**, puis validez.
4. Supprimez du dossier de sauvegarde :
   - `FullRecoveryLabDB_Full.bak` ;
   - `FullRecoveryLabDB_Log_Demo.trn`.
