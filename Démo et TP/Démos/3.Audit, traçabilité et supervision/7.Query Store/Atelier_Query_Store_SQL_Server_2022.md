# Atelier — Exploiter Query Store dans SQL Server 2022

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 30 à 40 minutes |
| Niveau | Intermédiaire |
| Instance | `DESKTOP-463V422\FIRST` |
| Base | `AdventureWorks2022` |
| Compatibilité | 160 |
| Marqueur de la charge | `Atelier_QueryStore_2022` |
| Objet temporaire | `QueryStoreLab.usp_CommandesClient` |

## Positionnement

Query Store conserve l’historique des requêtes, des plans d’exécution, des statistiques d’exécution et des attentes. Ce n’est pas un mécanisme d’audit de sécurité : il sert au diagnostic et à la stabilisation des performances.

SQL Server 2022 apporte notamment :

- l’activation de Query Store par défaut pour les **nouvelles** bases ;
- les **Query Store Hints**, qui permettent d’appliquer un hint sans modifier le code de l’application ;
- son utilisation par plusieurs fonctions d’Intelligent Query Processing.

Une base restaurée, comme `AdventureWorks2022`, peut conserver son ancien état Query Store. Il faut donc toujours vérifier sa configuration réelle.

## Objectifs

À la fin de cet atelier, vous saurez :

- contrôler l’état et la configuration de Query Store ;
- activer temporairement une configuration adaptée au laboratoire ;
- générer une charge identifiable et retrouver son `query_id` ;
- lire les statistiques et ouvrir les rapports graphiques de SSMS ;
- appliquer et vérifier un Query Store Hint SQL Server 2022 ;
- supprimer le hint, les objets de laboratoire et restaurer la configuration initiale.

## Étape 1 — Vérifier l’environnement et l’état initial

> **Explication brève :** Cette étape permet de vérifier l’environnement et l’état initial avant de poursuivre l'atelier.

```sql
-- Vérifie l'identité, la version ou les propriétés de l'instance SQL Server.
SELECT
    SERVERPROPERTY('ProductVersion') AS VersionProduit,
    SERVERPROPERTY('ProductLevel')   AS NiveauMiseAJour,
    SERVERPROPERTY('Edition')        AS Edition;
GO

-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
SELECT
    DB_NAME() AS BaseActuelle,
    compatibility_level
FROM sys.databases
WHERE database_id = DB_ID();

SELECT
    actual_state_desc,
    desired_state_desc,
    query_capture_mode_desc,
    interval_length_minutes,
    flush_interval_seconds,
    max_storage_size_mb,
    current_storage_size_mb,
    readonly_reason,
    wait_stats_capture_mode_desc
FROM sys.database_query_store_options;
GO
```

![État initial de Query Store](captures/01-etat-initial-query-store.png)

## Étape 2 — Mémoriser l’état initial et préparer le laboratoire

> **Explication brève :** Cette étape permet de mémoriser l’état initial et préparer le laboratoire et précise le rôle de cette action dans le laboratoire.

Le script refuse d’écraser un ancien laboratoire inachevé.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
IF SCHEMA_ID(N'QueryStoreLab') IS NOT NULL
BEGIN
    THROW 50001,
          N'Le schéma QueryStoreLab existe déjà. Exécutez le nettoyage de l''atelier précédent.',
          1;
END;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA QueryStoreLab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE QueryStoreLab.EtatInitial
(
    desired_state_desc       nvarchar(60) NOT NULL,
    query_capture_mode_desc  nvarchar(60) NOT NULL,
    interval_length_minutes  bigint       NOT NULL,
    flush_interval_seconds   bigint       NOT NULL
);
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
INSERT QueryStoreLab.EtatInitial
(
    desired_state_desc,
    query_capture_mode_desc,
    interval_length_minutes,
    flush_interval_seconds
)
SELECT
    desired_state_desc,
    query_capture_mode_desc,
    interval_length_minutes,
    flush_interval_seconds
FROM sys.database_query_store_options;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT *
FROM QueryStoreLab.EtatInitial;
GO
```

![Mémorisation de la configuration initiale](captures/02-memorisation-etat-initial.png)

## Étape 3 — Activer Query Store pour le laboratoire

> **Explication brève :** Cette étape permet d'activer Query Store pour le laboratoire afin de rendre la fonctionnalité opérationnelle.

Le mode `ALL` garantit la capture de la petite charge pédagogique. Pour une exploitation normale, `AUTO` est généralement préférable.

```sql
-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
ALTER DATABASE AdventureWorks2022
SET QUERY_STORE = ON
(
    OPERATION_MODE = READ_WRITE,
    QUERY_CAPTURE_MODE = ALL,
    INTERVAL_LENGTH_MINUTES = 1,
    DATA_FLUSH_INTERVAL_SECONDS = 60,
    SIZE_BASED_CLEANUP_MODE = AUTO
);
GO

-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
SELECT
    actual_state_desc,
    desired_state_desc,
    query_capture_mode_desc,
    interval_length_minutes,
    flush_interval_seconds,
    size_based_cleanup_mode_desc,
    wait_stats_capture_mode_desc
FROM sys.database_query_store_options;
GO
```

Résultat attendu : `READ_WRITE`, capture `ALL` et intervalle d’une minute.

![Activation de Query Store](captures/03-activation-query-store.png)

## Étape 4 — Créer une procédure de test identifiable

> **Explication brève :** Cette étape permet de créer une procédure de test identifiable afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
CREATE OR ALTER PROCEDURE QueryStoreLab.usp_CommandesClient
    @CustomerID int
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (20)
        /* Atelier_QueryStore_2022 */
        SalesOrderID,
        OrderDate,
        CustomerID,
        TotalDue
    FROM Sales.SalesOrderHeader
    WHERE CustomerID = @CustomerID
    ORDER BY OrderDate DESC;
END;
GO
```

![Création de la procédure de laboratoire](captures/04-creation-procedure-test.png)

## Étape 5 — Générer une charge contrôlée

> **Explication brève :** Cette étape permet de générer une charge contrôlée afin d'observer son effet dans SQL Server.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Exécute la procédure système ou applicative nécessaire à cette étape.
DECLARE
    @i int = 1,
    @CustomerID int;

WHILE @i <= 30
BEGIN
    SET @CustomerID =
        CASE
            WHEN @i % 3 = 0 THEN 29825
            WHEN @i % 3 = 1 THEN 29672
            ELSE 29734
        END;

    EXEC QueryStoreLab.usp_CommandesClient
        @CustomerID = @CustomerID;

    SET @i += 1;
END;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
EXEC sys.sp_query_store_flush_db;
GO
```

![Exécution de la charge contrôlée](captures/05-charge-query-store.png)

## Étape 6 — Retrouver la requête et son plan

> **Explication brève :** Cette étape présente « retrouver la requête et son plan » et explique son utilité dans le laboratoire.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
DECLARE @Marqueur nvarchar(100) = N'Atelier_' + N'QueryStore_2022';

SELECT
    q.query_id,
    p.plan_id,
    OBJECT_SCHEMA_NAME(q.object_id) AS SchemaObjet,
    OBJECT_NAME(q.object_id) AS Objet,
    qt.query_sql_text,
    p.is_forced_plan,
    p.last_execution_time
FROM sys.query_store_query_text AS qt
JOIN sys.query_store_query AS q
    ON q.query_text_id = qt.query_text_id
JOIN sys.query_store_plan AS p
    ON p.query_id = q.query_id
WHERE qt.query_sql_text LIKE N'%' + @Marqueur + N'%'
ORDER BY p.last_execution_time DESC;
GO
```

Notez le `query_id` obtenu : il sera utilisé à l’étape suivante.

![Identification du query_id et du plan](captures/06-identification-query-plan.png)

## Étape 7 — Lire les statistiques d’exécution

> **Explication brève :** Cette étape permet de lire les statistiques d’exécution afin de vérifier le résultat obtenu.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
DECLARE @QueryId bigint;
DECLARE @Marqueur nvarchar(100) = N'Atelier_' + N'QueryStore_2022';

SELECT TOP (1)
    @QueryId = q.query_id
FROM sys.query_store_query_text AS qt
JOIN sys.query_store_query AS q
    ON q.query_text_id = qt.query_text_id
WHERE qt.query_sql_text LIKE N'%' + @Marqueur + N'%'
ORDER BY q.last_execution_time DESC;

SELECT
    @QueryId AS query_id,
    SUM(rs.count_executions) AS NombreExecutions,
    CAST(SUM(rs.avg_duration * rs.count_executions)
         / NULLIF(SUM(rs.count_executions), 0) / 1000.0 AS decimal(18,2)) AS DureeMoyenneMs,
    CAST(SUM(rs.avg_cpu_time * rs.count_executions)
         / NULLIF(SUM(rs.count_executions), 0) / 1000.0 AS decimal(18,2)) AS CpuMoyenMs,
    CAST(SUM(rs.avg_logical_io_reads * rs.count_executions)
         / NULLIF(SUM(rs.count_executions), 0) AS decimal(18,2)) AS LecturesLogiquesMoyennes,
    MIN(rsi.start_time) AS DebutObservation,
    MAX(rsi.end_time) AS FinObservation
FROM sys.query_store_plan AS p
JOIN sys.query_store_runtime_stats AS rs
    ON rs.plan_id = p.plan_id
JOIN sys.query_store_runtime_stats_interval AS rsi
    ON rsi.runtime_stats_interval_id = rs.runtime_stats_interval_id
WHERE p.query_id = @QueryId;
GO
```

![Statistiques d’exécution Query Store](captures/07-statistiques-execution.png)

## Étape 8 — Explorer le rapport SSMS

> **Explication brève :** Cette étape permet d'explorer le rapport SSMS et précise le rôle de cette action dans le laboratoire.

Dans l’Explorateur d’objets :

1. fermez d’abord la boîte **Database Properties** si elle est ouverte ;
2. faites un clic droit sur `AdventureWorks2022`, puis **Refresh** ;
3. cliquez sur le signe `+` placé à gauche de `AdventureWorks2022` pour développer son arborescence ;
4. développez le dossier **Query Store** situé dans cette arborescence — il ne se trouve pas dans la boîte de propriétés ;
5. faites un clic droit sur **Top Resource Consuming Queries** puis choisissez **View Top Resource Consuming Queries** ;
6. choisissez une période incluant les dernières minutes ;
7. sélectionnez la métrique **Duration** ou **CPU Time** et la statistique **Total** ;
8. repérez la procédure `QueryStoreLab.usp_CommandesClient` ou son texte marqué.

![Configuration de la période et des critères](captures/08-configuration-periode.png)

En survolant la barre de la requête, vérifiez notamment son identifiant, sa durée cumulée, son nombre d’exécutions et son nombre de plans.

![Détail de la requête 5](captures/08-detail-query-id5.png)

Pour éviter de rechercher une requête uniquement par survol, cliquez sur l’icône **vue tabulaire** située à gauche de l’icône histogramme. La grille permet de lire directement les `query_id`, les objets, les textes SQL, les consommations, le nombre d’exécutions et le nombre de plans. Cliquez sur un en-tête pour modifier le tri.

Dans cette démonstration :

- le triangle noir dans l’en-tête `total duration` indique un tri décroissant sur la durée cumulée ;
- `query_id = 5` apparaît à la neuvième position ;
- sa durée totale est de `424,73 ms` pour `30` exécutions ;
- `plan count = 1` indique qu’un seul plan a été enregistré pour cette requête sur la période sélectionnée.

La vue histogramme convient à l’identification visuelle des plus gros consommateurs. La vue tabulaire est préférable pour rechercher et comparer précisément les identifiants, les objets et les valeurs. Lorsqu’un `query_id` est déjà connu, utilisez également le rapport **Tracked Queries** plutôt que de le chercher par survol.

![Vue tabulaire triée des requêtes](captures/08-vue-tabulaire.png)

### Lire le pavé droit — Plan summary

Le pavé droit montre les plans de la requête sélectionnée : temps sur l’axe horizontal, métrique choisie sur l’axe vertical et une couleur par `plan_id`. Ici, le seul point correspond au plan 5 et à environ `424,73 ms` cumulées. `Plan 5 [not forced]` signifie qu’aucun plan n’est imposé ; ne forcez un plan qu’après avoir prouvé qu’il est plus stable ou performant.

Le rapport **Regressed Queries** n’est pertinent que lorsqu’une même requête possède plusieurs plans et qu’un plan récent est objectivement moins performant. Une liste vide n’est donc pas une erreur.

![Rapport Top Resource Consuming Queries](captures/08-rapport-top-resource.png)

## Étape 9 — Appliquer un Query Store Hint SQL Server 2022

> **Explication brève :** Cette étape permet d'appliquer un Query Store Hint SQL Server 2022 et précise le rôle de cette action dans le laboratoire.

Le hint est associé au `query_id` sans modifier le texte de la procédure.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
DECLARE @QueryId bigint;
DECLARE @Marqueur nvarchar(100) = N'Atelier_' + N'QueryStore_2022';

SELECT TOP (1)
    @QueryId = q.query_id
FROM sys.query_store_query_text AS qt
JOIN sys.query_store_query AS q
    ON q.query_text_id = qt.query_text_id
WHERE qt.query_sql_text LIKE N'%' + @Marqueur + N'%'
ORDER BY q.last_execution_time DESC;

EXEC sys.sp_query_store_set_hints
    @query_id = @QueryId,
    @query_hints = N'OPTION (MAXDOP 1)';

SELECT
    query_id,
    query_hint_text,
    last_query_hint_failure_reason_desc,
    query_hint_failure_count,
    source_desc
FROM sys.query_store_query_hints
WHERE query_id = @QueryId;
GO
```

Résultat attendu : `OPTION (MAXDOP 1)` et aucune raison d’échec.

![Application du Query Store Hint](captures/09-application-query-store-hint.png)

## Étape 10 — Vérifier que l’application n’a pas été modifiée

> **Explication brève :** Cette étape permet de vérifier que l’application n’a pas été modifiée avant de poursuivre l'atelier.

Réexécutez la procédure avec son appel habituel :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Exécute la procédure système ou applicative nécessaire à cette étape.
EXEC QueryStoreLab.usp_CommandesClient @CustomerID = 29825;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
SELECT
    qh.query_id,
    qh.query_hint_text,
    qh.last_query_hint_failure_reason_desc,
    qh.query_hint_failure_count
FROM sys.query_store_query_hints AS qh
WHERE qh.query_hint_text LIKE N'%MAXDOP 1%';
GO
```

Le code appelant n’a pas changé ; le pilotage du hint est centralisé dans Query Store.

![Vérification du hint après réexécution](captures/10-verification-hint.png)

## Étape 11 — Remise à zéro et nettoyage obligatoire

> **Explication brève :** Cette étape présente « remise à zéro et nettoyage obligatoire » et explique son utilité dans le laboratoire.

Exécutez cette étape uniquement après toutes les captures. Elle supprime le hint, les requêtes et les objets de l’atelier, puis restaure la configuration mémorisée.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
DECLARE @Marqueur nvarchar(100) = N'Atelier_' + N'QueryStore_2022';
DECLARE @QueryId bigint;

SELECT DISTINCT q.query_id
INTO #RequetesAtelier
FROM sys.query_store_query_text AS qt
JOIN sys.query_store_query AS q
    ON q.query_text_id = qt.query_text_id
WHERE qt.query_sql_text LIKE N'%' + @Marqueur + N'%';

DECLARE RequetesAtelier CURSOR LOCAL STATIC READ_ONLY FOR
SELECT DISTINCT q.query_id
FROM #RequetesAtelier AS q;

OPEN RequetesAtelier;
FETCH NEXT FROM RequetesAtelier INTO @QueryId;

WHILE @@FETCH_STATUS = 0
BEGIN
    IF EXISTS
    (
        SELECT 1
        FROM sys.query_store_query_hints
        WHERE query_id = @QueryId
    )
    BEGIN
        EXEC sys.sp_query_store_clear_hints @query_id = @QueryId;
    END;

    EXEC sys.sp_query_store_remove_query @query_id = @QueryId;
    FETCH NEXT FROM RequetesAtelier INTO @QueryId;
END;

CLOSE RequetesAtelier;
DEALLOCATE RequetesAtelier;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
DROP PROCEDURE IF EXISTS QueryStoreLab.usp_CommandesClient;
GO

/*
  Dans cette exécution seulement, l'étape 1 a confirmé que
  Query Store était initialement OFF et vide (0 MB).
  La purge remet donc réellement le stockage à zéro.
*/
ALTER DATABASE AdventureWorks2022
SET QUERY_STORE CLEAR ALL;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
DECLARE
    @EtatInitial nvarchar(60),
    @CaptureInitiale nvarchar(60),
    @IntervalleInitial bigint,
    @FlushInitial bigint,
    @sql nvarchar(max);

SELECT
    @EtatInitial = desired_state_desc,
    @CaptureInitiale = query_capture_mode_desc,
    @IntervalleInitial = interval_length_minutes,
    @FlushInitial = flush_interval_seconds
FROM QueryStoreLab.EtatInitial;

IF @EtatInitial = N'OFF'
BEGIN
    ALTER DATABASE AdventureWorks2022 SET QUERY_STORE = OFF;
END
ELSE
BEGIN
    ALTER DATABASE AdventureWorks2022
    SET QUERY_STORE = ON (OPERATION_MODE = READ_WRITE);

    SET @sql =
        N'ALTER DATABASE AdventureWorks2022 SET QUERY_STORE (' +
        N'QUERY_CAPTURE_MODE = ' + @CaptureInitiale + N', ' +
        N'INTERVAL_LENGTH_MINUTES = ' + CONVERT(nvarchar(20), @IntervalleInitial) + N', ' +
        N'DATA_FLUSH_INTERVAL_SECONDS = ' + CONVERT(nvarchar(20), @FlushInitial) + N');';

    EXEC sys.sp_executesql @sql;

    IF @EtatInitial = N'READ_ONLY'
    BEGIN
        ALTER DATABASE AdventureWorks2022
        SET QUERY_STORE (OPERATION_MODE = READ_ONLY);
    END;
END;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP TABLE QueryStoreLab.EtatInitial;
DROP SCHEMA QueryStoreLab;
GO
```

## Étape 12 — Vérifier le nettoyage

> **Explication brève :** Cette étape permet de vérifier le nettoyage avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Configure ou contrôle Query Store afin de conserver l'historique des requêtes.
DECLARE @Marqueur nvarchar(100) = N'Atelier_' + N'QueryStore_2022';

SELECT
    actual_state_desc,
    desired_state_desc,
    query_capture_mode_desc,
    interval_length_minutes,
    flush_interval_seconds
FROM sys.database_query_store_options;

SELECT SCHEMA_ID(N'QueryStoreLab') AS SchemaRestant;

SELECT q.query_id
FROM sys.query_store_query_text AS qt
JOIN sys.query_store_query AS q
    ON q.query_text_id = qt.query_text_id
WHERE qt.query_sql_text LIKE N'%' + @Marqueur + N'%';
GO
```

Résultats attendus :

- les paramètres correspondent à la capture de l’étape 1 ;
- `SchemaRestant` vaut `NULL` ;
- aucun `query_id` de l’atelier ne reste.
- Query Store est revenu à `OFF` et les données produites pendant l’atelier ont été purgées.

> Ne réutilisez pas `CLEAR ALL` sur une base dont Query Store contenait déjà un historique utile avant l’atelier.

![Vérification finale du nettoyage](captures/11-verification-nettoyage.png)

## Bonnes pratiques

- Utilisez `AUTO` en exploitation courante et surveillez la taille de Query Store.
- Analysez la cause d’une régression avant de forcer un plan ou d’ajouter un hint.
- Documentez chaque plan forcé et chaque Query Store Hint avec une justification, un propriétaire et une date de révision.
- Réévaluez les hints après une mise à jour des statistiques, des index, du volume de données ou du niveau de compatibilité.
- Ne présentez pas Query Store comme un journal d’audit : il ne garantit ni l’exhaustivité ni l’inaltérabilité exigées par un audit de sécurité.

## Références Microsoft

- [Surveiller les performances avec Query Store](https://learn.microsoft.com/sql/relational-databases/performance/monitoring-performance-by-using-the-query-store)
- [Query Store Hints](https://learn.microsoft.com/sql/relational-databases/performance/query-store-hints)
- [Bonnes pratiques de gestion de Query Store](https://learn.microsoft.com/sql/relational-databases/performance/manage-the-query-store)

