# Atelier — SQL Profiler : découvrir un outil historique

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 15 à 20 minutes |
| Niveau | Débutant à intermédiaire |
| Instance | SQL Server 2022 |
| Base ciblée | `AdventureWorks2022` |
| Nom de la trace | `Trace_Lab_Profiler` |
| Fichier | `C:\SQLTrace\Trace_Lab_Profiler.trc` |

## Avertissement

SQL Trace et SQL Server Profiler sont dépréciés pour le moteur relationnel. Ils ne doivent plus servir à construire de nouvelles solutions de supervision.

Cet atelier est conservé uniquement pour :

- reconnaître un outil encore présent dans certains environnements ;
- comprendre le fonctionnement d’une trace historique ;
- préparer la comparaison avec Extended Events.

> Exécutez cet atelier uniquement dans un environnement de formation. Pour la production, utilisez Extended Events.

## Objectifs

À la fin de cet atelier, vous saurez :

- ouvrir SQL Server Profiler depuis SSMS ;
- créer une trace courte et ciblée ;
- sélectionner uniquement les événements nécessaires ;
- appliquer un filtre sur la base de données ;
- générer puis reconnaître une requête dans la trace ;
- arrêter la collecte et supprimer les fichiers de laboratoire.

## Étape 1 — Préparer le dossier de destination

> **Explication brève :** Cette étape permet de préparer le dossier de destination pour les manipulations suivantes.

Créez le dossier Windows suivant :

```text
C:\SQLTrace
```

Vérifiez qu’aucun ancien fichier `Trace_Lab_Profiler.trc` n’est présent.

## Étape 2 — Ouvrir SQL Server Profiler

> **Explication brève :** Cette étape permet d'ouvrir SQL Server Profiler et précise le rôle de cette action dans le laboratoire.

Dans SSMS :

1. ouvrez le menu **Outils** ;
2. sélectionnez **SQL Server Profiler** ;
3. confirmez la connexion à l’instance `DESKTOP-463V422\FIRST`.

![Ouverture de SQL Server Profiler depuis SSMS](captures/02-ouverture-sql-server-profiler.png)

## Étape 3 — Créer une nouvelle trace

> **Explication brève :** Cette étape permet de créer une nouvelle trace afin de disposer de l'objet nécessaire au laboratoire.

Dans SQL Server Profiler :

1. ouvrez **Fichier > Nouvelle trace…** ;
2. connectez-vous avec l’authentification Windows ;
3. vérifiez que l’instance cible est SQL Server 2022.

La fenêtre des propriétés de la trace confirme ensuite la connexion à SQL Server 2022.

## Étape 4 — Configurer les propriétés générales

> **Explication brève :** Cette étape permet de configurer les propriétés générales avec les paramètres nécessaires au laboratoire.

Dans l’onglet **Général**, renseignez :

| Paramètre | Valeur |
|---|---|
| Nom de la trace | `Trace_Lab_Profiler` |
| Modèle | `Blank` ou modèle vide |
| Enregistrer dans un fichier | Oui |
| Chemin | `C:\SQLTrace\Trace_Lab_Profiler.trc` |
| Taille maximale | `5 MB` |
| Activer le remplacement de fichier | Oui |
| Enregistrer dans une table | Non |
| Arrêt automatique | 10 minutes maximum |

N’enregistrez pas la trace dans `tempdb`. Cela ajoute des écritures et mélange la charge observée avec la charge produite par l’outil de diagnostic.

![Configuration générale de la trace](captures/04-proprietes-generales-trace.png)

## Étape 5 — Sélectionner les événements et les colonnes

> **Explication brève :** Cette étape présente « sélectionner les événements et les colonnes » et explique son utilité dans le laboratoire.

Dans **Sélection des événements** :

1. cochez **Afficher tous les événements** si nécessaire ;
2. désélectionnez les événements proposés par défaut ;
3. sélectionnez uniquement `TSQL > SQL:BatchCompleted` ;
4. conservez les colonnes utiles suivantes :

- `TextData` ;
- `ApplicationName` ;
- `LoginName` ;
- `DatabaseName` ;
- `CPU` ;
- `Reads` ;
- `Writes` ;
- `Duration` ;
- `SPID` ;
- `StartTime` ;
- `EndTime`.

![Sélection de SQL BatchCompleted et des colonnes](captures/05-selection-evenement-et-colonnes.png)

## Étape 6 — Appliquer le filtre

> **Explication brève :** Cette étape permet d'appliquer le filtre et précise le rôle de cette action dans le laboratoire.

Cliquez sur **Filtres de colonnes…**, puis configurez :

```text
DatabaseName
    Like : AdventureWorks2022
```

Ce filtre évite de collecter les requêtes exécutées dans les autres bases et réduit la surcharge.

![Filtre DatabaseName limité à AdventureWorks2022](captures/06-filtre-adventureworks2022.png)

Validez le filtre, puis cliquez sur **Exécuter** pour démarrer la trace.

## Étape 7 — Générer une charge contrôlée

> **Explication brève :** Cette étape permet de générer une charge contrôlée afin d'observer son effet dans SQL Server.

Dans SSMS, exécutez depuis la connexion administrateur :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT TOP (10)
    SalesOrderID,
    OrderDate,
    CustomerID,
    TotalDue
FROM Sales.SalesOrderHeader
ORDER BY SalesOrderID;
GO
```

![Exécution de la requête contrôlée dans AdventureWorks2022](captures/07-requete-test-adventureworks.png)

## Étape 8 — Identifier la requête dans la trace

> **Explication brève :** Cette étape permet d'identifier la requête dans la trace et précise le rôle de cette action dans le laboratoire.

Revenez dans SQL Server Profiler. La trace filtrée doit afficher uniquement les événements associés à `AdventureWorks2022`.

![Trace filtrée sur AdventureWorks2022](captures/08-trace-filtree-adventureworks.png)

Recherchez l’événement `SQL:BatchCompleted` qui contient la requête sur `Sales.SalesOrderHeader`.

Vérifiez notamment :

- `TextData` ;
- `DatabaseName` ;
- `LoginName` ;
- `CPU` ;
- `Reads` ;
- `Duration`.

![Identification du texte de la requête capturée](captures/09-requete-identifiee-profiler.png)

## Étape 9 — Arrêter la trace

> **Explication brève :** Cette étape permet d'arrêter la trace pour observer ou sécuriser le comportement attendu.

Arrêtez immédiatement la collecte avec le bouton **Stop** ou avec **Fichier > Arrêter la trace**.

Vérifiez que la barre d’état n’indique plus `Trace is running`.

La présence de `Trace Stop` et de l’état `Done` dans la capture précédente confirme l’arrêt.

## Étape 10 — Vérifier le fichier produit

> **Explication brève :** Cette étape permet de vérifier le fichier produit avant de poursuivre l'atelier.

Dans l’Explorateur de fichiers, vérifiez la présence du fichier dans :

```text
C:\SQLTrace
```

Le nom peut contenir un suffixe numérique si le mécanisme de rollover a créé plusieurs fichiers.

![Fichier de trace produit dans le dossier SQLTrace](captures/10-fichier-trace-produit.png)

## Nettoyage de l’atelier

1. vérifiez que la trace est arrêtée ;
2. fermez SQL Server Profiler ;
3. supprimez les fichiers `Trace_Lab_Profiler*.trc` ;
4. supprimez le dossier `C:\SQLTrace` s’il est vide.

Aucun objet SQL Server n’a été créé et `Audit_Atelier_2022` reste inchangé.

<!-- Capture à intégrer : captures/11-verification-nettoyage-profiler.png -->

## Synthèse

| Élément | Conclusion |
|---|---|
| SQL Profiler | Interface graphique historique basée sur SQL Trace |
| Filtrage | Indispensable pour réduire le volume et la surcharge |
| Enregistrement en table | À éviter pendant une analyse légère |
| Production | Extended Events doit être privilégié |
| Nettoyage | Toujours arrêter la trace et supprimer les fichiers de test |

**Message clé : SQL Profiler peut aider à comprendre les anciennes traces, mais Extended Events est la solution moderne à utiliser pour les nouveaux diagnostics.**
