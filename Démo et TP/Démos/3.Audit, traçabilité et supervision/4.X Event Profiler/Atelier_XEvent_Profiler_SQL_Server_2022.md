# Atelier — Observer une charge SQL avec XEvent Profiler

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 20 à 25 minutes |
| Niveau | Débutant à intermédiaire |
| Instance | `DESKTOP-463V422\FIRST` |
| Version | SQL Server 2022 |
| Base ciblée | `AdventureWorks2022` |
| Modèle XEvent Profiler | `TSQL` |
| Session créée par SSMS | `QuickSessionTSQL` |

## Positionnement

XEvent Profiler est une fonction de SQL Server Management Studio qui ouvre rapidement un visualiseur en direct basé sur **Extended Events**. Il ne s’agit pas de SQL Server Profiler et il n’utilise pas SQL Trace.

- **TSQL** : convient à cet atelier, car il cible les lots et appels T-SQL.
- **Standard** : collecte un ensemble plus large d’événements de diagnostic.
- Pour une collecte durable, réutilisable ou exécutée sans SSMS, créez plutôt une session Extended Events personnalisée avec une cible `event_file`.

## Objectifs

À la fin de l’atelier, vous saurez :

- lancer la session rapide `TSQL` de XEvent Profiler ;
- produire une charge de test contrôlée ;
- distinguer événement, champ et action collectée ;
- filtrer les événements pour réduire le bruit ;
- distinguer **arrêter le flux d’affichage** et **arrêter la session** ;
- supprimer les objets temporaires créés par l’atelier.

## Prérequis et permissions SQL Server 2022

- SQL Server 2022 et `AdventureWorks2022` sont disponibles.
- Utilisez une version récente de SSMS.
- Le compte de démonstration est administrateur de l’instance.

Pour une délégation selon le moindre privilège, SQL Server 2022 introduit notamment `CREATE ANY EVENT SESSION`. La consultation dans SSMS et des vues d’état nécessite `VIEW SERVER PERFORMANCE STATE`. `ALTER ANY EVENT SESSION` permet aussi de créer, modifier, démarrer, arrêter et supprimer les sessions.

## Étape 1 — Vérifier la version et la base

> **Explication brève :** Cette étape permet de vérifier la version et la base avant de poursuivre l'atelier.

Exécutez :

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
    compatibility_level
FROM sys.databases
WHERE name = N'AdventureWorks2022';
GO
```

Résultat attendu : la base existe et son état est `ONLINE`.

![Vérification de SQL Server 2022 et de la base](captures/01-verification-version-base.png)

## Étape 2 — Lancer le modèle TSQL de XEvent Profiler

> **Explication brève :** Cette étape permet de lancer le modèle TSQL de XEvent Profiler afin de rendre la fonctionnalité opérationnelle.

Dans l’Explorateur d’objets de SSMS :

1. développez l’instance ;
2. développez **XEvent Profiler** ;
3. faites un clic droit sur **TSQL** ;
4. cliquez sur **Launch Session / Lancer la session**.

Au premier lancement, SSMS crée et démarre `QuickSessionTSQL`, puis ouvre la fenêtre **Live Data**.

> Utilisez `TSQL` pour garder une démonstration lisible. Le modèle `Standard` produit davantage d’événements.

![Lancement de la session TSQL](captures/02-lancement-session-tsql.png)

## Étape 3 — Constater l’ouverture du flux en direct

> **Explication brève :** Cette étape présente « constater l’ouverture du flux en direct » et explique son utilité dans le laboratoire.

Attendez l’apparition de la fenêtre **QuickSessionTSQL: Live Data**. Quelques événements internes de SSMS peuvent déjà apparaître : c’est normal.

Repérez :

- la grille des événements en haut ;
- le détail de l’événement sélectionné en bas ;
- les commandes **Pause/Resume Data Feed**, **Stop Data Feed**, **Filters** et **Grouping**.

![Flux en direct de XEvent Profiler](captures/03-flux-live-data.png)

## Étape 4 — Vérifier la session créée et son état

> **Explication brève :** Cette étape permet de vérifier la session créée et son état avant de poursuivre l'atelier.

Dans une nouvelle fenêtre de requête, exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Configure ou contrôle la session Extended Events utilisée pour la supervision.
SELECT
    ses.name,
    ses.startup_state,
    CASE WHEN dxs.name IS NULL THEN N'STOPPED' ELSE N'STARTED' END AS EtatExecution
FROM sys.server_event_sessions AS ses
LEFT JOIN sys.dm_xe_sessions AS dxs
    ON dxs.name = ses.name
WHERE ses.name = N'QuickSessionTSQL';
GO
```

Résultat attendu : `QuickSessionTSQL` existe et son état est `STARTED`.

![Vérification de la session QuickSessionTSQL](captures/04-verification-session-xevent.png)

## Étape 5 — Générer une charge de test identifiable

> **Explication brève :** Cette étape permet de générer une charge de test identifiable afin d'observer son effet dans SQL Server.

Ouvrez une autre fenêtre de requête et exécutez le lot complet :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

/* Atelier_XEventProfiler_2022 */
SELECT TOP (10)
    SalesOrderID,
    OrderDate,
    CustomerID,
    TotalDue
FROM Sales.SalesOrderHeader
ORDER BY SalesOrderID;
GO

/* Atelier_XEventProfiler_2022 */
SELECT
    COUNT_BIG(*) AS NombreCommandes,
    SUM(TotalDue) AS ChiffreAffaires
FROM Sales.SalesOrderHeader;
GO
```

Le commentaire distinctif facilite la recherche du lot dans le flux.

![Exécution de la charge contrôlée](captures/05-charge-test-adventureworks.png)

## Étape 6 — Identifier les événements utiles

> **Explication brève :** Cette étape permet d'identifier les événements utiles et précise le rôle de cette action dans le laboratoire.

Revenez dans **Live Data** puis cliquez sur une ligne correspondant à la charge de test.

Dans le modèle rapide `TSQL` observé ici, les événements apparaissent principalement sous les noms `sql_batch_starting` et `rpc_starting`, avec des événements de connexion associés. D’autres modèles ou sessions personnalisées peuvent également collecter les événements `*_completed`.

Dans le détail, repérez autant que possible :

- le texte SQL (`batch_text`, `statement` ou `sql_text`) ;
- `database_name` ;
- `client_app_name` ;
- `username` ou `nt_username` ;
- `session_id` ;
- le texte du lot marqué `Atelier_XEventProfiler_2022`.

> Le modèle rapide `TSQL` sert surtout à voir immédiatement les commandes exécutées. Pour analyser précisément la durée, le CPU et les lectures logiques, créez une session personnalisée collectant les événements `sql_batch_completed` et `rpc_completed`.

![Identification de la requête et de ses détails](captures/06-details-evenement-xevent.png)

## Étape 7 — Appliquer un filtre ciblé

> **Explication brève :** Cette étape permet d'appliquer un filtre ciblé et précise le rôle de cette action dans le laboratoire.

Dans la barre d’outils de **Live Data** :

1. cliquez sur **Filters…** ;
2. limitez la plage de temps à la période de la démonstration ;
3. ajoutez le critère `database_name = AdventureWorks2022` ;
4. cliquez sur **Apply**, puis **OK**.

Une autre méthode rapide consiste à sélectionner la valeur `AdventureWorks2022` dans le détail d’un événement, puis à utiliser **Filter by this Value**.

Le filtre modifie l’affichage du visualiseur ; il ne modifie pas nécessairement la définition de la session serveur. Une session personnalisée avec prédicats est préférable pour réduire la collecte à la source.

![Configuration du filtre XEvent Profiler](captures/07-configuration-filtre.png)

## Étape 8 — Lire le résultat filtré

> **Explication brève :** Cette étape permet de lire le résultat filtré afin de vérifier le résultat obtenu.

Vérifiez que le nombre d’événements affichés a nettement diminué et que les deux lots marqués `Atelier_XEventProfiler_2022` restent faciles à repérer. Le filtre par base conserve volontairement quelques autres commandes exécutées sur `AdventureWorks2022` : cela permet de montrer qu’un filtre pertinent réduit le bruit sans nécessairement isoler une seule requête.

Sélectionnez l’un des événements filtrés et commentez :

- la requête exécutée ;
- la base concernée ;
- le compte ou l’application à l’origine de la requête ;
- l’identifiant de session et l’horodatage.

![Résultat filtré de la session](captures/08-resultat-filtre.png)

## Étape 9 — Valider la lecture ciblée

> **Explication brève :** Cette étape permet de valider la lecture ciblée avant de poursuivre l'atelier.

Sélectionnez l’un des deux événements marqués et vérifiez simultanément :

- `name = sql_batch_starting` ;
- le commentaire `Atelier_XEventProfiler_2022` dans `[TextData]` ;
- `database_name = AdventureWorks2022` dans le détail ;
- `session_id = 58` dans cette exécution de l’atelier.

La commande **Grouping** n’est pas disponible dans toutes les versions ou dispositions du visualiseur SSMS. Elle reste facultative et n’est pas requise pour atteindre l’objectif de l’atelier.

![Validation de la lecture ciblée](captures/09-validation-lecture-ciblee.png)

## Étape 10 — Arrêter le visualiseur puis la session

> **Explication brève :** Cette étape permet d'arrêter le visualiseur puis la session pour observer ou sécuriser le comportement attendu.

Deux opérations différentes doivent être distinguées :

1. fermer l’onglet **Live Data**, ou utiliser **Stop Data Feed** lorsqu’il est disponible, arrête l’affichage dans SSMS ;
2. **Stop Session**, depuis le nœud `XEvent Profiler > TSQL`, arrête réellement la session `QuickSessionTSQL` sur SQL Server.

Fermez l’onglet **Live Data**, puis faites un clic droit sur **XEvent Profiler > TSQL** et sélectionnez **Stop Session**.

![Arrêt de la session TSQL](captures/10-arret-session.png)

## Étape 11 — Nettoyer et revenir à l’état initial

> **Explication brève :** Cette étape retire les objets de test afin de remettre l'environnement en état.

Exécutez ce script dans une connexion d’administration :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Configure ou contrôle la session Extended Events utilisée pour la supervision.
IF EXISTS
(
    SELECT 1
    FROM sys.dm_xe_sessions
    WHERE name = N'QuickSessionTSQL'
)
BEGIN
    ALTER EVENT SESSION [QuickSessionTSQL]
    ON SERVER
    STATE = STOP;
END;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF EXISTS
(
    SELECT 1
    FROM sys.server_event_sessions
    WHERE name = N'QuickSessionTSQL'
)
BEGIN
    DROP EVENT SESSION [QuickSessionTSQL]
    ON SERVER;
END;
GO

-- Configure ou contrôle la session Extended Events utilisée pour la supervision.
SELECT name
FROM sys.server_event_sessions
WHERE name = N'QuickSessionTSQL';

SELECT name
FROM sys.dm_xe_sessions
WHERE name = N'QuickSessionTSQL';
GO
```

Résultat attendu : les deux jeux de résultats sont vides.

> Ce nettoyage ne touche ni `system_health`, ni `AlwaysOn_health`, ni les autres sessions système ou ateliers.

![Vérification finale du nettoyage](captures/11-verification-nettoyage.png)

## Synthèse

| Besoin | Outil conseillé |
|---|---|
| Observer immédiatement quelques requêtes | XEvent Profiler `TSQL` |
| Diagnostic rapide plus général | XEvent Profiler `Standard` |
| Collecte durable, filtrée et automatisable | Session Extended Events personnalisée avec `event_file` |
| Ancienne démonstration ou environnement hérité | SQL Server Profiler, avec prudence |

## Points de vigilance

- Ne laissez pas une collecte large fonctionner sans nécessité.
- Filtrez au plus près du besoin ; un filtre d’affichage ne réduit pas toujours la collecte serveur.
- Ne confondez pas l’arrêt du flux dans SSMS avec l’arrêt de la session serveur.
- N’accordez pas `sysadmin` uniquement pour autoriser une équipe à utiliser Extended Events ; utilisez les permissions granulaires de SQL Server 2022.
- Une session rapide sert au diagnostic ponctuel, pas à l’audit réglementaire.

## Références Microsoft

- [Utiliser SSMS XEvent Profiler](https://learn.microsoft.com/sql/relational-databases/extended-events/use-the-ssms-xe-profiler)
- [Démarrage rapide avec Extended Events](https://learn.microsoft.com/sql/relational-databases/extended-events/quick-start-extended-events-in-sql-server)

