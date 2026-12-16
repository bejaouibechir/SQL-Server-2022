# Atelier — Diagnostiquer une requête T-SQL avec le plan d’exécution

## Objectif

Utiliser le plan d’exécution réel de SQL Server pour diagnostiquer une requête complexe, identifier les opérations coûteuses, réécrire les prédicats non SARGables et mesurer l’effet d’index adaptés.

À la fin de l’atelier, le participant saura :

- activer et lire un plan d’exécution réel dans SSMS ;
- distinguer un `Index Scan` d’un `Index Seek` ;
- détecter un `Key Lookup` répété et le supprimer avec un index couvrant ;
- comparer les lignes estimées aux lignes réelles ;
- identifier des statistiques obsolètes et les mettre à jour ;
- utiliser `SET STATISTICS IO` et `SET STATISTICS TIME` ;
- interpréter une proposition d’index sans l’appliquer aveuglément ;
- mesurer le résultat avant et après optimisation.

## Environnement

- SQL Server 2022 ;
- SQL Server Management Studio ;
- instance de laboratoire : `DESKTOP-463V422\FIRST` ;
- base : `AdventureWorks2022` ;
- droits nécessaires : lecture sur la base et création/suppression d’index pour la partie optimisation.

Durée indicative : 45 à 60 minutes.

## Les trois scénarios de l’atelier

1. **Transformer des scans en recherches ciblées** — une requête non SARGable et des index manquants provoquent la lecture inutile d’un grand nombre de pages.
2. **Supprimer un Key Lookup coûteux avec un index couvrant** — SQL Server trouve les lignes dans un index, mais doit revenir 103 fois dans l’index cluster pour récupérer des colonnes absentes.
3. **Corriger une mauvaise estimation avec les statistiques** — des statistiques obsolètes font estimer 1 ligne alors que la requête en retourne réellement 400.

> Les coûts en pourcentage sont relatifs au plan affiché. Ils peuvent varier selon les statistiques, le cache, la configuration et les données de l’instance.

## 1. Préparer l’analyse

1. Ouvrir une nouvelle requête dans SSMS.
2. Sélectionner la base `AdventureWorks2022`.
3. Activer le plan d’exécution réel avec `Ctrl + M` ou **Requête > Inclure le plan d’exécution réel**.
4. Exécuter la préparation suivante.

```sql
USE AdventureWorks2022;
GO

SET NOCOUNT ON;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO
```

Pour chaque exécution, consulter :

- l’onglet **Résultats** pour vérifier le résultat fonctionnel ;
- l’onglet **Messages** pour les lectures logiques et les temps ;
- l’onglet **Plan d’exécution** pour les opérateurs et les estimations.

Lire le plan de droite à gauche. Examiner en priorité les accès aux tables, les volumes de lignes, les avertissements et les opérateurs répétés. Le pourcentage de coût aide à orienter l’analyse, mais ne constitue pas une preuve suffisante à lui seul.

## Scénario 1 — Transformer des scans en recherches ciblées

Ce scénario montre comment des prédicats non SARGables et des index inadaptés provoquent des scans, puis comment obtenir des accès plus ciblés.

### 1.1. Provoquer un plan inefficace

```sql
SELECT
    p.ProductID,
    p.Name,
    SUM(sod.OrderQty) AS Quantite,
    SUM(sod.LineTotal) AS ChiffreAffaires
FROM Sales.SalesOrderHeader AS soh
JOIN Sales.SalesOrderDetail AS sod
    ON sod.SalesOrderID = soh.SalesOrderID
JOIN Production.Product AS p
    ON p.ProductID = sod.ProductID
WHERE YEAR(soh.OrderDate) = 2013
  AND sod.ProductID + 0 BETWEEN 700 AND 750
GROUP BY
    p.ProductID,
    p.Name
ORDER BY
    ChiffreAffaires DESC;
GO
```

#### Diagnostic attendu

Les expressions suivantes rendent les prédicats non SARGables :

```sql
YEAR(soh.OrderDate) = 2013
sod.ProductID + 0 BETWEEN 700 AND 750
```

SQL Server doit calculer l’expression pour les lignes examinées, ce qui limite l’utilisation efficace des index.

Sur l’instance de validation, le plan a montré :

- un `Clustered Index Scan` sur `SalesOrderDetail`, coût relatif observé de 55 % ;
- un `Clustered Index Scan` sur `SalesOrderHeader`, coût relatif observé de 28 % ;
- 890 lectures logiques sur `SalesOrderDetail` ;
- 686 lectures logiques sur `SalesOrderHeader` ;
- environ 31 ms de CPU et 96 ms de durée lors de l’exécution de validation.

Les valeurs exactes peuvent différer sur une autre instance.

### 1.2. Réécrire les prédicats

Remplacer les calculs sur les colonnes par des recherches sur des plages directement exploitables.

```sql
SELECT
    p.ProductID,
    p.Name,
    SUM(sod.OrderQty) AS Quantite,
    SUM(sod.LineTotal) AS ChiffreAffaires
FROM Sales.SalesOrderHeader AS soh
JOIN Sales.SalesOrderDetail AS sod
    ON sod.SalesOrderID = soh.SalesOrderID
JOIN Production.Product AS p
    ON p.ProductID = sod.ProductID
WHERE soh.OrderDate >= '20130101'
  AND soh.OrderDate <  '20140101'
  AND sod.ProductID BETWEEN 700 AND 750
GROUP BY
    p.ProductID,
    p.Name
ORDER BY
    ChiffreAffaires DESC;
GO
```

#### Analyse

La requête est maintenant SARGable :

- la plage de dates inclut toute l’année 2013 sans appliquer `YEAR()` à la colonne ;
- la plage de produits utilise directement `ProductID` ;
- la borne supérieure exclusive évite les erreurs liées à l’heure si la colonne contient une composante temporelle.

La réécriture ne garantit pas à elle seule un `Index Seek`. SQL Server ne peut effectuer une recherche efficace que si un index adapté existe. Lors de la validation, le plan a proposé un index sur `SalesOrderDetail(ProductID)` avec un impact estimé d’environ 53 %.

### 1.3. Ajouter un premier index ciblé

Créer un index couvrant pour rechercher les produits et fournir les colonnes utilisées par l’agrégation.

```sql
CREATE NONCLUSTERED INDEX IX_Demo_SOD_ProductID
ON Sales.SalesOrderDetail(ProductID)
INCLUDE (OrderQty, LineTotal);
GO
```

Relancer la requête 2 et observer le plan.

#### Résultat attendu

- l’analyse de `SalesOrderDetail` devient une recherche d’index `Index Seek` ;
- la suggestion d’index sur `SalesOrderDetail` disparaît ;
- `SalesOrderHeader` peut rester en `Clustered Index Scan` si aucun index ne couvre `OrderDate`.

Lors de la validation, le principal coût restant était le scan de `SalesOrderHeader`, à environ 52 % du plan. SQL Server a alors proposé un index sur `OrderDate`.

### 1.4. Ajouter le second index

```sql
CREATE NONCLUSTERED INDEX IX_Demo_SOH_OrderDate
ON Sales.SalesOrderHeader(OrderDate);
GO
```

`SalesOrderID`, clé de l’index cluster de la table, est automatiquement présent dans l’index non cluster. Il n’est donc pas nécessaire de l’ajouter avec `INCLUDE`.

### 1.5. Mesurer le plan final

Relancer une dernière fois la requête optimisée.

```sql
SELECT
    p.ProductID,
    p.Name,
    SUM(sod.OrderQty) AS Quantite,
    SUM(sod.LineTotal) AS ChiffreAffaires
FROM Sales.SalesOrderHeader AS soh
JOIN Sales.SalesOrderDetail AS sod
    ON sod.SalesOrderID = soh.SalesOrderID
JOIN Production.Product AS p
    ON p.ProductID = sod.ProductID
WHERE soh.OrderDate >= '20130101'
  AND soh.OrderDate <  '20140101'
  AND sod.ProductID BETWEEN 700 AND 750
GROUP BY
    p.ProductID,
    p.Name
ORDER BY
    ChiffreAffaires DESC;
GO
```

#### Résultat attendu

- `Index Seek` sur `SalesOrderHeader` pour la plage de dates ;
- `Index Seek` sur `SalesOrderDetail` pour la plage de produits ;
- disparition des deux scans initiaux ;
- estimations proches des lignes réelles ;
- réduction des lectures et du temps d’exécution.

Sur l’instance de validation, la durée affichée dans le plan final était d’environ 0,035 seconde. Un `Hash Match` restait présent : ce n’est pas automatiquement un défaut. Cette jointure est adaptée lorsque SQL Server doit rapprocher un volume important de lignes.

## Scénario 2 — Supprimer un Key Lookup coûteux avec un index couvrant

Ce scénario montre qu’un `Index Seek` peut rester coûteux lorsque SQL Server doit effectuer un `Key Lookup` pour chaque ligne afin de récupérer des colonnes absentes de l’index.

### 2.1. Provoquer les Key Lookup

```sql
SELECT
    BusinessEntityID,
    FirstName,
    LastName,
    EmailPromotion,
    rowguid,
    ModifiedDate
FROM Person.Person
WHERE LastName = N'Smith';
GO
```

#### Diagnostic attendu

Dans le plan réel, repérer :

- un `Index Seek` sur `IX_Person_LastName_FirstName_MiddleName` ;
- un `Nested Loops` ;
- un `Key Lookup` sur `PK_Person_BusinessEntityID` ;
- le nombre d’exécutions du `Key Lookup`.

Sur l’instance de validation, la requête retourne 103 personnes et exécute 103 recherches dans l’index cluster. L’index utilisé permet de filtrer sur `LastName`, mais il ne contient pas `EmailPromotion`, `rowguid` et `ModifiedDate`.

### 2.2. Créer un index couvrant

```sql
CREATE NONCLUSTERED INDEX IX_Demo_Person_LastName_Cover
ON Person.Person(LastName)
INCLUDE (FirstName, EmailPromotion, rowguid, ModifiedDate);
GO
```

Relancer la requête précédente.

#### Résultat attendu

- un seul `Index Seek` sur `IX_Demo_Person_LastName_Cover` ;
- disparition du `Nested Loops` et du `Key Lookup` ;
- toutes les colonnes demandées sont fournies directement par l’index couvrant.

Un index couvrant accélère la lecture, mais augmente l’espace occupé et le coût des écritures. Il faut vérifier la fréquence et l’importance de la requête avant de conserver cet index en production.

### 2.3. Nettoyer le scénario

```sql
DROP INDEX IF EXISTS IX_Demo_Person_LastName_Cover
ON Person.Person;
GO
```

## Scénario 3 — Corriger une mauvaise estimation avec les statistiques

Ce scénario crée une distribution que les statistiques ne connaissent pas encore. SQL Server estime 1 ligne au lieu de 400, puis choisit un plan plus adapté après la mise à jour des statistiques.

### 3.1. Créer une table de démonstration

```sql
DROP TABLE IF EXISTS dbo.DemoEstimation;
GO

CREATE TABLE dbo.DemoEstimation
(
    Id          int IDENTITY(1,1) NOT NULL
        CONSTRAINT PK_DemoEstimation PRIMARY KEY,
    CodeProduit int NOT NULL,
    Montant     decimal(10,2) NOT NULL
);
GO

INSERT dbo.DemoEstimation(CodeProduit, Montant)
SELECT TOP (1000)
    ROW_NUMBER() OVER (ORDER BY (SELECT NULL)),
    CAST(10.00 AS decimal(10,2))
FROM sys.all_objects AS a
CROSS JOIN sys.all_objects AS b;
GO

CREATE INDEX IX_DemoEstimation_CodeProduit
ON dbo.DemoEstimation(CodeProduit);
GO

UPDATE STATISTICS dbo.DemoEstimation
    IX_DemoEstimation_CodeProduit
    WITH FULLSCAN;
GO
```

Les statistiques décrivent maintenant 1 000 codes produits distincts.

### 3.2. Ajouter une valeur absente des statistiques

```sql
INSERT dbo.DemoEstimation(CodeProduit, Montant)
SELECT TOP (400)
    9999,
    CAST(25.00 AS decimal(10,2))
FROM sys.all_objects;
GO
```

Les 400 nouvelles lignes utilisent `CodeProduit = 9999`, une valeur qui n’existait pas lors de la création des statistiques.

### 3.3. Observer la mauvaise estimation

```sql
SELECT SUM(Montant) AS Total
FROM dbo.DemoEstimation
WHERE CodeProduit = 9999
OPTION (RECOMPILE);
GO
```

Dans les propriétés de l’opérateur `Index Seek`, comparer :

- **Nombre estimé de lignes** : 1 lors de la validation ;
- **Nombre réel de lignes** : 400 ;
- le `Key Lookup`, également exécuté 400 fois.

L’option `RECOMPILE` oblige SQL Server à produire un nouveau plan pour la démonstration. Elle ne corrige pas des statistiques obsolètes.

### 3.4. Mettre à jour les statistiques

```sql
UPDATE STATISTICS dbo.DemoEstimation
    IX_DemoEstimation_CodeProduit
    WITH FULLSCAN;
GO

SELECT SUM(Montant) AS Total
FROM dbo.DemoEstimation
WHERE CodeProduit = 9999
OPTION (RECOMPILE);
GO
```

#### Résultat attendu

- 400 lignes estimées et 400 lignes réelles ;
- disparition du fort écart d’estimation ;
- lors de la validation, SQL Server choisit un `Clustered Index Scan`, car 400 lignes sur 1 400 représentent une part importante de la table.

Ce dernier point rappelle qu’un scan n’est pas toujours mauvais : après une estimation correcte, il peut être moins coûteux que des centaines de recherches individuelles.

### 3.5. Nettoyer le scénario

```sql
DROP TABLE IF EXISTS dbo.DemoEstimation;
GO
```

## Grille de lecture commune aux trois scénarios

Pour diagnostiquer une autre requête, appliquer l’ordre suivant :

1. Vérifier que le résultat de la requête est correct.
2. Repérer les avertissements du plan.
3. Comparer les lignes estimées et les lignes réelles.
4. Rechercher les scans sur les tables volumineuses.
5. Rechercher les `Key Lookup` exécutés un grand nombre de fois.
6. Examiner les tris, agrégations et jointures qui traitent beaucoup de lignes.
7. Vérifier les conversions implicites et les prédicats non SARGables.
8. Consulter les index manquants comme des pistes, pas comme des ordres.
9. Appliquer une seule correction à la fois.
10. Comparer le plan, les lectures logiques, le CPU et la durée avant et après.

### Signaux utiles

| Signal | Interprétation possible | Vérification |
|---|---|---|
| `Index Scan` ou `Clustered Index Scan` | Lecture d’une grande partie de l’index | Volume lu, sélectivité du filtre, index disponibles |
| `Index Seek` | Accès ciblé à une plage de clés | Nombre de lignes retournées et prédicat résiduel |
| `Key Lookup` répété | Colonnes absentes de l’index utilisé | Nombre d’exécutions et possibilité d’un index couvrant |
| Écart important entre lignes estimées et réelles | Statistiques ou distribution mal estimées | Statistiques, paramètres et expressions utilisées |
| Avertissement de conversion implicite | Types incompatibles dans un filtre ou une jointure | Types des colonnes, paramètres et littéraux |
| Suggestion d’index manquant | Index potentiellement utile pour cette requête | Charge globale, index existants et coût de maintenance |
| `Hash Match` | Jointure ou agrégation de volumes importants | Mémoire accordée, déversement sur disque et volumes réels |

## Nettoyage général

Supprimer uniquement les index créés pour l’atelier.

```sql
DROP INDEX IF EXISTS IX_Demo_SOH_OrderDate
ON Sales.SalesOrderHeader;

DROP INDEX IF EXISTS IX_Demo_SOD_ProductID
ON Sales.SalesOrderDetail;

DROP INDEX IF EXISTS IX_Demo_Person_LastName_Cover
ON Person.Person;

DROP TABLE IF EXISTS dbo.DemoEstimation;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
```

## Conclusion

Le plan d’exécution permet de comprendre comment SQL Server accède aux données et combine les résultats. La démarche fiable consiste à établir une mesure initiale, identifier la cause, appliquer une correction ciblée, puis comparer les lectures, le CPU, la durée et les lignes réelles. Le coût relatif ou la suggestion d’index ne doivent jamais être utilisés seuls pour décider d’une modification en production.
