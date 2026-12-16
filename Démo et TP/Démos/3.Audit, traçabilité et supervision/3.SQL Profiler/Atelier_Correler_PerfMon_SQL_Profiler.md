# Atelier — Corréler Performance Monitor et SQL Profiler

## Présentation

Cet atelier montre comment déterminer si une lenteur vient d’une requête SQL Server, du processeur, de la mémoire ou des disques. Performance Monitor indique la ressource sous pression ; SQL Profiler permet d’identifier la requête exécutée au même moment.

| Élément | Valeur |
|---|---|
| Durée | 20 à 25 minutes |
| Instance | `DESKTOP-463V422\FIRST` |
| Base | `AdventureWorks2022` |
| Niveau | Intermédiaire |

> SQL Profiler est utilisé ici uniquement dans le laboratoire. Pour une nouvelle supervision en production, privilégier Extended Events.

## Objectifs

- observer les ressources Windows et les compteurs SQL Server ;
- capturer une requête avec son CPU, ses lectures et sa durée ;
- corréler les deux outils grâce à l’heure d’exécution ;
- distinguer un problème SQL Server d’un problème externe au moteur.

## Étape 1 — Préparer Performance Monitor

1. Ouvrir **Performance Monitor** avec la recherche Windows ou la commande `perfmon`.
2. Ouvrir **Outils d’analyse > Analyseur de performances**.
3. Cliquer sur **+ Ajouter des compteurs**.
4. Ajouter les compteurs suivants.

| Objet | Compteur | Rôle |
|---|---|---|
| `Processor` | `% Processor Time`, instance `_Total` | Charge CPU globale du serveur |
| `Process` | `% Processor Time`, processus `sqlservr` | Part du CPU consommée par SQL Server |
| `Memory` | `Available MBytes` | Mémoire encore disponible dans Windows |
| `PhysicalDisk` | `Avg. Disk sec/Read` | Latence des lectures disque |
| `PhysicalDisk` | `Avg. Disk sec/Write` | Latence des écritures disque |
| `MSSQL$FIRST:SQL Statistics` | `Batch Requests/sec` | Débit des lots T-SQL |
| `MSSQL$FIRST:SQL Statistics` | `SQL Compilations/sec` | Fréquence des compilations |
| `MSSQL$FIRST:Buffer Manager` | `Page life expectancy` | Stabilité du cache de données |

Pour une instance par défaut, les objets SQL Server peuvent commencer par `SQLServer:`. Pour l’instance nommée `FIRST`, rechercher en priorité le préfixe `MSSQL$FIRST:`.

Observer les compteurs pendant environ 30 secondes avant le test afin d’obtenir une valeur de référence.

## Étape 2 — Préparer une trace SQL Profiler ciblée

1. Ouvrir **Outils > SQL Server Profiler** depuis SSMS.
2. Se connecter à `DESKTOP-463V422\FIRST`.
3. Créer une trace avec le modèle **Blank**.
4. Sélectionner uniquement l’événement `TSQL > SQL:BatchCompleted`.
5. Conserver les colonnes suivantes :

- `TextData` ;
- `DatabaseName` ;
- `CPU` ;
- `Reads` ;
- `Writes` ;
- `Duration` ;
- `SPID` ;
- `StartTime` ;
- `EndTime`.

6. Ajouter le filtre suivant :

```text
DatabaseName
    Like : AdventureWorks2022
```

7. Démarrer la trace.

Le filtre est indispensable : une trace trop large produit du bruit et peut ajouter une surcharge au serveur.

## Étape 3 — Générer une charge contrôlée

Dans SSMS, ouvrir une nouvelle requête sur `FIRST`, puis exécuter le script suivant. `GO 30` demande à SSMS d’envoyer trente fois le même lot.

```sql
USE AdventureWorks2022;
GO

SET NOCOUNT ON;
GO

SELECT
    COUNT_BIG(*) AS LignesTraitees,
    SUM(CONVERT(bigint, sod.OrderQty) * v.Facteur) AS ChargeControlee
FROM Sales.SalesOrderDetail AS sod
JOIN Sales.SalesOrderHeader AS soh
    ON soh.SalesOrderID = sod.SalesOrderID
CROSS JOIN
(
    VALUES (1), (2), (3), (4), (5),
           (6), (7), (8), (9), (10)
) AS v(Facteur)
WHERE soh.OrderDate >= '20130101'
  AND soh.OrderDate <  '20140101'
OPTION (RECOMPILE, MAXDOP 1);
GO 30
```

### Résultat validé

Sur l’instance `FIRST`, chaque exécution retourne :

```text
LignesTraitees : 565730
ChargeControlee : 7248340
```

Les trente exécutions durent suffisamment longtemps pour observer une variation dans Performance Monitor sans modifier les données.

## Étape 4 — Observer les deux outils

Pendant l’exécution :

1. observer la courbe `% Processor Time` globale ;
2. vérifier si la hausse vient du processus `sqlservr` ;
3. observer `Batch Requests/sec` et `SQL Compilations/sec` ;
4. vérifier la mémoire disponible et la latence des disques ;
5. revenir dans SQL Profiler après la fin du script.

Dans SQL Profiler, repérer les événements `SQL:BatchCompleted` correspondant à la requête. Comparer leurs colonnes `CPU`, `Reads`, `Writes`, `Duration` et leurs heures avec la période de variation des compteurs Windows.

## Étape 5 — Poser le diagnostic

| Observation croisée | Diagnostic probable |
|---|---|
| CPU Windows élevé, CPU de `sqlservr` élevé et valeur `CPU` importante dans Profiler | Requête SQL consommatrice de processeur |
| CPU Windows élevé mais CPU de `sqlservr` faible | Autre processus Windows responsable |
| Latence disque en hausse et grand nombre de `Reads` dans Profiler | Requête fortement consommatrice d’entrées-sorties |
| `Available MBytes` diminue et `Page life expectancy` chute durablement | Pression mémoire possible |
| `SQL Compilations/sec` augmente presque autant que `Batch Requests/sec` | Compilations trop fréquentes ou requêtes peu réutilisées |
| Profiler montre une longue durée avec peu de CPU et peu de lectures | Examiner les attentes, les blocages ou une ressource externe |

Un compteur isolé ne suffit pas. Le diagnostic doit s’appuyer sur une tendance, une valeur de référence et plusieurs indicateurs observés au même moment.

## Nettoyage

1. Arrêter immédiatement la trace SQL Profiler.
2. Fermer la trace sans l’enregistrer si aucun fichier n’est nécessaire.
3. Arrêter toute collecte PerfMon éventuellement enregistrée.
4. Vérifier qu’aucune requête de charge ne reste active.

Aucune table et aucun index ne sont créés par cet atelier.

## Message clé

Performance Monitor indique **quelle ressource est sous pression**. SQL Profiler indique **quelle requête s’exécutait à cet instant**. La corrélation par l’heure, le CPU, les lectures et la durée permet de passer d’un symptôme système à une requête précise.
