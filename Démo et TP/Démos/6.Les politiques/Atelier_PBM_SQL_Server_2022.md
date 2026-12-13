# Atelier — Gestion basée sur des stratégies (PBM) avec SQL Server 2022

> Statut : atelier en cours de validation dans SSMS. Les captures sont ajoutées après chaque résultat validé.

## Objectifs

À la fin de l’atelier, le participant saura :

- identifier les facettes, conditions, stratégies et cibles PBM ;
- créer et évaluer une stratégie sur demande ;
- utiliser les modes `On demand` et `On schedule` disponibles dans le laboratoire ;
- distinguer les quatre modes PBM et comprendre que leur disponibilité dépend de la facette et des cibles ;
- consulter les résultats d’évaluation ;
- classer une stratégie dans une catégorie ;
- exporter et importer une stratégie ;
- importer et évaluer une stratégie sur une seconde instance SQL Server.

## Environnement

```text
Instance principale : DESKTOP-463V422\FIRST
Instance secondaire : DESKTOP-463V422\SECOND
Base de laboratoire : PolicyLabDB
Version SQL Server   : SQL Server 2022
Outil                : SQL Server Management Studio
```

Le compte utilisé doit être membre de `sysadmin` pour réaliser tout l’atelier. SQL Server Agent doit être démarré sur `FIRST` pour l’évaluation planifiée.

---

## 1. Préparer les cibles du laboratoire

Sur `FIRST`, exécuter le script suivant :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
IF DB_ID(N'PolicyLabDB') IS NULL
    CREATE DATABASE PolicyLabDB;
GO

-- Place l'exécution dans la base de données indiquée.
USE PolicyLabDB;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
IF SCHEMA_ID(N'Lab') IS NULL
    EXEC(N'CREATE SCHEMA Lab AUTHORIZATION dbo;');
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
IF OBJECT_ID(N'Lab.TBL_Client', N'U') IS NULL
BEGIN
    CREATE TABLE Lab.TBL_Client
    (
        ClientId int IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_TBL_Client PRIMARY KEY,
        Nom nvarchar(100) NOT NULL
    );
END;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
IF OBJECT_ID(N'Lab.Commande', N'U') IS NULL
BEGIN
    CREATE TABLE Lab.Commande
    (
        CommandeId int IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Commande PRIMARY KEY,
        DateCommande date NOT NULL
    );
END;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS TableName
FROM sys.tables
WHERE schema_id = SCHEMA_ID(N'Lab')
ORDER BY name;
GO
```

Résultat attendu :

- `Lab.TBL_Client` est conforme à la future règle de nommage ;
- `Lab.Commande` est volontairement non conforme.

![Préparation des cibles de l’atelier](captures/01-preparation-cibles.png)

---

## 2. Examiner la facette Table

Dans l’Explorateur d’objets de `FIRST` :

1. Développer **Management > Policy Management > Facets**.
2. Ouvrir la facette **Table**.
3. Repérer notamment les propriétés `@Name`, `@Schema` et `@IsSystemObject`.
4. Fermer la fenêtre sans modification.

Cette facette expose les propriétés utilisables pour construire une condition appliquée aux tables.

Capture à enregistrer :

```text
captures/02-facette-table.png
```

---

## 2 bis. Créer la condition limitant la base cible

Sous **Management > Policy Management > Conditions**, choisir **New Condition** :

- **Name** : `COND - Base PolicyLabDB`
- **Facet** : `Database`
- **Field** : `@Name`
- **Operator** : `=`
- **Value** : `'PolicyLabDB'`

Les apostrophes sont obligatoires pour une valeur de type texte.

Capture à enregistrer :

```text
captures/03-condition-base-cible.png
```

---

## 3. Créer la condition de nommage

Sous **Management > Policy Management > Conditions**, choisir **New Condition**.

Renseigner :

- **Name** : `COND - Tables préfixées TBL_`
- **Facet** : `Table`
- **Field** : `@Name`
- **Operator** : `LIKE`
- **Value** : `'TBL_%'`

Valider avec **OK**.

La condition signifie que le nom d’une table doit commencer par `TBL_`.

Capture à enregistrer :

```text
captures/03-condition-nommage.png
```

---

## 4. Créer une stratégie évaluée sur demande

Sous **Management > Policy Management > Policies**, choisir **New Policy**.

Dans **General**, renseigner :

- **Name** : `POL - Nommage des tables TBL_`
- **Check condition** : `COND - Tables préfixées TBL_`
- **Against targets** : toutes les tables utilisateur de toutes les bases ;
- **Evaluation mode** : `On demand`
- **Enabled** : sans effet pour une stratégie uniquement évaluée sur demande.

Dans l’expression de ciblage, conserver l’exclusion des objets système. Si SSMS permet de préciser la base, limiter la cible à `PolicyLabDB` pour la démonstration.

Valider avec **OK**.

Capture à enregistrer :

```text
captures/04-politique-sur-demande.png
```

---

## 5. Évaluer la stratégie

1. Faire un clic droit sur `POL - Nommage des tables TBL_`.
2. Choisir **Evaluate**.
3. Développer les résultats de `PolicyLabDB`.

Résultat attendu :

- `Lab.TBL_Client` : conforme ;
- `Lab.Commande` : non conforme.

Le bouton **Apply** n’est normalement pas proposé pour corriger un nom de table : PBM détecte la non-conformité, mais ne renomme pas automatiquement l’objet.

Captures à enregistrer :

```text
captures/05-evaluation-sur-demande.png
captures/06-detail-non-conforme.png
captures/07-detail-conforme.png
```

Vérifier les objets avec :

```sql
-- Place l'exécution dans la base de données indiquée.
USE PolicyLabDB;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS TableName
FROM sys.tables
WHERE schema_id = SCHEMA_ID(N'Lab')
ORDER BY name;
GO
```

---

## 6. Modes d’évaluation retenus dans le laboratoire

PBM définit quatre modes d’évaluation, mais les modes disponibles dépendent de la facette, de la condition et de l’ensemble de cibles. Avec les conditions utilisées dans cet atelier, SSMS propose uniquement :

- `On demand` ;
- `On schedule`.

Les modes `On change: log only` et `On change: prevent` sont donc présentés dans le cours, mais ne sont pas manipulés dans ce laboratoire.

---

## 7. Mode planifié avec SQL Server Agent

Vérifier que SQL Server Agent est démarré sur `FIRST`.

Créer une stratégie :

- **Name** : `POL - Nommage des tables planifié`
- **Check condition** : `COND - Tables préfixées TBL_`
- **Against targets** : toutes les tables dans `COND - Base PolicyLabDB1`
- **Evaluation mode** : `On schedule`
- **Enabled** : coché
- **Schedule** : créer `SCH - PBM chaque minute`, toutes les minutes.

La table `Lab.Commande`, déjà non conforme, permettra de vérifier l’évaluation planifiée sans modifier la base.

Captures à enregistrer :

```text
captures/15-politique-planifiee.png
captures/16-historique-planifie.png
```

Attendre au moins une minute, consulter **View History**, puis désactiver la stratégie planifiée.

---

## 8. Créer et utiliser une catégorie

1. Faire un clic droit sur **Management > Policy Management**.
2. Ouvrir **Manage Categories**.
3. Créer la catégorie `CAT - Standards de nommage`.
4. Ne pas imposer automatiquement l’abonnement à toutes les bases pour ce laboratoire.
5. Ouvrir les propriétés de `POL - Nommage des tables TBL_`.
6. Affecter la stratégie à `CAT - Standards de nommage`.
7. Valider.

Captures à enregistrer :

```text
captures/17-categorie-pbm.png
captures/18-politique-categorie.png
```

Une stratégie appartient à une seule catégorie. La catégorie par défaut s’applique implicitement à toutes les bases.

---

## 9. Vérifier les objets PBM stockés dans msdb

Sur `FIRST`, exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    name AS NomCondition,
    facet AS Facette
FROM dbo.syspolicy_conditions
WHERE name LIKE N'COND - %'
ORDER BY name;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    name AS NomPolitique,
    is_enabled AS EstActive,
    execution_mode AS ModeEvaluation
FROM dbo.syspolicy_policies
WHERE name LIKE N'POL - %'
ORDER BY name;
GO
```

Les conditions et stratégies créées pendant l’atelier doivent apparaître. Cette vérification montre pourquoi la base `msdb` doit être sauvegardée après toute modification importante de PBM.

Capture à enregistrer :

```text
captures/19-objets-pbm-msdb.png
```

---

## 10. Exporter une stratégie

1. Faire un clic droit sur `POL - Nommage des tables TBL_`.
2. Choisir **Export Policy**.
3. Enregistrer le fichier sous :

```text
exports/POL_Nommage_Tables_TBL.xml
```

Le fichier XML contient la définition de la stratégie et de sa condition. Il ne contient pas les tables évaluées.

Capture à enregistrer :

```text
captures/20-export-politique.png
```

---

## 11. Importer la stratégie sur SECOND

Sur l’instance `SECOND`, exécuter d’abord le script de préparation de la section 1 afin de créer `PolicyLabDB`, `Lab.TBL_Client` et `Lab.Commande`.

Puis :

1. Ouvrir **Management > Policy Management > Policies**.
2. Choisir **Import Policy**.
3. Sélectionner `POL_Nommage_Tables_TBL.xml`.
4. Préserver l’état d’origine de la stratégie.
5. Ne cocher le remplacement des doublons que si une stratégie portant déjà le même nom existe.
6. Valider l’importation.
7. Évaluer la stratégie sur `SECOND`.

Le résultat attendu est identique à `FIRST` : `TBL_Client` conforme et `Commande` non conforme.

Captures à enregistrer :

```text
captures/21-import-politique-second.png
captures/22-evaluation-second.png
```

---

## 12. Évaluer la stratégie depuis une base ou un objet

Sur `FIRST` :

1. Faire un clic droit sur `PolicyLabDB`.
2. Choisir **Policies > Evaluate**.
3. Sélectionner `POL - Nommage des tables TBL_`.
4. Lancer l’évaluation.

Répéter depuis le nœud **Tables** ou depuis une table lorsque le menu **Policies** est disponible.

Capture à enregistrer :

```text
captures/23-evaluation-depuis-base.png
```

---

## 13. Vérification finale

Sur `FIRST`, vérifier :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    state_desc
FROM sys.databases
WHERE name = N'PolicyLabDB';
GO

-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    name,
    is_enabled,
    execution_mode
FROM dbo.syspolicy_policies
WHERE name LIKE N'POL - %'
ORDER BY name;
GO
```

État final attendu :

- `PolicyLabDB` existe et son état est `ONLINE` ;
- la condition de nommage détecte une table conforme et une table non conforme ;
- les modes `On demand` et `On schedule` ont été observés ;
- la stratégie de nommage a été exportée, importée puis évaluée sur `SECOND`.

Capture à enregistrer :

```text
captures/24-verification-finale.png
```

## Conclusion

PBM sépare clairement :

```text
Facette → Condition → Stratégie → Ensemble de cibles → Mode d’évaluation
```

PBM sert à contrôler la conformité des instances et des objets SQL Server. L’évaluation peut être manuelle, planifiée, journalisée lors d’un changement ou utilisée pour empêcher une modification non conforme lorsque la facette le permet.
