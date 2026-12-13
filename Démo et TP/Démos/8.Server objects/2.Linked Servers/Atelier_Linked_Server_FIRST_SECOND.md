# Atelier - Créer un Linked Server entre FIRST et SECOND

## Fiche de l'atelier

| Élément | Description |
|---|---|
| Durée indicative | 25 à 35 minutes |
| Niveau | Initiation |
| Instance locale | `DESKTOP-463V422\FIRST` |
| Instance distante | `DESKTOP-463V422\SECOND` |
| Base distante | `LinkedServer_Lab` |
| Authentification | Windows |
| Outil | SQL Server Management Studio |

## Objectif

Cet atelier montre comment créer un Linked Server de `FIRST` vers `SECOND`, tester la connexion et lire une table distante.

## Explication brève

Un Linked Server permet à une instance SQL Server d'interroger une autre source de données avec un nom en quatre parties.

```text
ServeurLié.Base.Schéma.Objet
```

## Prérequis

- les instances `FIRST` et `SECOND` doivent être démarrées ;
- le compte Windows utilisé doit pouvoir se connecter aux deux instances ;
- la manipulation doit être réalisée sur les instances de laboratoire ;
- la configuration du Linked Server est créée sur `FIRST`.

## Étape 1 - Préparer les données sur SECOND

Connectez une fenêtre SSMS à :

```text
DESKTOP-463V422\SECOND
```

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
IF DB_ID(N'LinkedServer_Lab') IS NULL
    CREATE DATABASE LinkedServer_Lab;
GO

-- Place l'exécution dans la base de données indiquée.
USE LinkedServer_Lab;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
IF OBJECT_ID(N'dbo.SourceDistante', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SourceDistante
    (
        Id      int           NOT NULL PRIMARY KEY,
        Libelle nvarchar(100) NOT NULL
    );

    INSERT dbo.SourceDistante (Id, Libelle)
    VALUES
        (1, N'Donnée hébergée sur SECOND'),
        (2, N'Lecture depuis FIRST'),
        (3, N'Test du Linked Server');
END;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT *
FROM dbo.SourceDistante;
GO
```

### Résultat attendu

La table distante contient trois lignes.

> Capture à intégrer : données créées sur l'instance SECOND.

## Étape 2 - Ouvrir la création du Linked Server sur FIRST

Revenez dans l'Explorateur d'objets connecté à :

```text
DESKTOP-463V422\FIRST
```

1. développez **Server Objects** ;
2. cliquez avec le bouton droit sur **Linked Servers** ;
3. sélectionnez **New Linked Server**.

> Capture à intégrer : accès à la fenêtre New Linked Server.

## Étape 3 - Configurer la page General

Dans la page **General** :

| Propriété | Valeur |
|---|---|
| Linked server | `DESKTOP-463V422\SECOND` |
| Server type | `SQL Server` |

### Explication brève

Le nom du Linked Server correspond ici au vrai nom de l'instance distante.

> Capture à intégrer : page General du Linked Server.

## Étape 4 - Configurer la sécurité

Ouvrez la page **Security** puis sélectionnez :

```text
Be made using the login's current security context
```

Cette option transmet le contexte Windows de la connexion utilisée sur `FIRST`.

> Si cette option échoue, ne saisissez pas immédiatement un compte administrateur distant. Consultez la section Diagnostic rapide.

> Capture à intégrer : page Security.

## Étape 5 - Vérifier les options du serveur

Dans **Server Options**, vérifiez :

| Option | Valeur |
|---|---|
| Data Access | `True` |
| RPC | `False` |
| RPC Out | `False` |

Cliquez ensuite sur **OK**.

### Explication brève

`Data Access = True` autorise les requêtes distribuées. Les appels de procédures distantes ne sont pas nécessaires dans cet atelier.

> Capture à intégrer : options puis Linked Server visible sous FIRST.

## Étape 6 - Tester la connexion

Dans l'Explorateur d'objets de `FIRST` :

1. développez **Server Objects > Linked Servers** ;
2. cliquez avec le bouton droit sur `DESKTOP-463V422\SECOND` ;
3. sélectionnez **Test Connection**.

### Résultat attendu

```text
The test connection to the linked server succeeded.
```

> Capture à intégrer : test de connexion réussi.

## Étape 7 - Vérifier la définition sur FIRST

Dans une fenêtre connectée à `FIRST`, exécutez :

```sql
-- Configure ou vérifie l'accès à la source distante via le Linked Server.
SELECT
    name,
    product,
    provider,
    data_source,
    is_linked
FROM sys.servers
WHERE name = N'DESKTOP-463V422\SECOND';
GO
```

### Résultat attendu

La colonne `is_linked` vaut `1`.

## Étape 8 - Interroger la table distante

Toujours depuis `FIRST`, exécutez :

```sql
-- Configure ou vérifie l'accès à la source distante via le Linked Server.
SELECT
    Id,
    Libelle
FROM [DESKTOP-463V422\SECOND].LinkedServer_Lab.dbo.SourceDistante
ORDER BY Id;
GO
```

### Explication brève

La requête s'exécute sur `FIRST`, mais les données proviennent de la base `LinkedServer_Lab` hébergée sur `SECOND`.

### Résultat attendu

Les trois lignes créées sur `SECOND` sont visibles depuis `FIRST`.

> Capture à intégrer : requête distante et résultat sur FIRST.

## Étape 9 - Afficher les bases distantes dans SSMS

> **Explication brève :** Cette étape permet d'afficher les bases distantes dans SSMS afin de vérifier le résultat obtenu.

Dans l'Explorateur d'objets de `FIRST`, développez :

```text
Server Objects
  Linked Servers
    DESKTOP-463V422\SECOND
      Catalogs
```

Vérifiez que `LinkedServer_Lab` apparaît dans la liste des catalogues.

> Capture à intégrer : catalogue distant visible sous le Linked Server.

## Diagnostic rapide

| Symptôme | Cause probable | Action |
|---|---|---|
| Test Connection échoue | Instance SECOND arrêtée ou nom incorrect | Vérifier la connexion directe à SECOND |
| Login failed | Le compte Windows n'est pas autorisé sur SECOND | Vérifier le login Windows et ses permissions sur SECOND |
| Anonymous logon | Délégation Windows indisponible | Utiliser un compte distant dédié avec des droits minimaux |
| Base inaccessible | Permissions insuffisantes | Accorder uniquement les droits nécessaires sur `LinkedServer_Lab` |
| Requête distante refusée | `Data Access` désactivé | Définir `Data Access = True` |

## Validation de l'atelier

| Contrôle | Résultat attendu | Validé |
|---|---|---|
| Base distante | `LinkedServer_Lab` visible sur SECOND | ☐ |
| Linked Server | Instance SECOND visible sous FIRST | ☐ |
| Test Connection | Succès | ☐ |
| Définition | `is_linked = 1` | ☐ |
| Requête distante | Trois lignes retournées | ☐ |
| Catalogue | `LinkedServer_Lab` visible dans SSMS | ☐ |

## Nettoyage

### Sur FIRST

Dans l'Explorateur d'objets :

1. cliquez avec le bouton droit sur `DESKTOP-463V422\SECOND` sous **Linked Servers** ;
2. sélectionnez **Delete** ;
3. confirmez la suppression ;
4. actualisez **Linked Servers**.

Contrôlez avec :

```sql
-- Configure ou vérifie l'accès à la source distante via le Linked Server.
SELECT name
FROM sys.servers
WHERE name = N'DESKTOP-463V422\SECOND';
GO
```

La requête ne doit retourner aucune ligne.

### Sur SECOND

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE IF EXISTS LinkedServer_Lab;
GO
```

## Points à retenir

- le Linked Server est configuré sur l'instance qui lance la requête ;
- un nom en quatre parties permet de cibler un objet distant ;
- la page Security détermine l'identité utilisée sur le serveur distant ;
- `Data Access` doit être activé pour lire les données distantes ;
- les comptes distants doivent respecter le principe du moindre privilège.

## Définitions

- **SSMS — SQL Server Management Studio :** interface graphique d'administration de SQL Server.
- **RPC — Remote Procedure Call :** mécanisme permettant d'exécuter une procédure sur un serveur distant.
- **T-SQL — Transact-SQL :** langage d'administration et d'interrogation de SQL Server.

## Références

- Microsoft Learn, [Créer un Linked Server](https://learn.microsoft.com/en-us/sql/relational-databases/linked-servers/create-linked-servers-sql-server-database-engine)
- Microsoft Learn, [Linked Servers](https://learn.microsoft.com/en-us/sql/relational-databases/linked-servers/linked-servers-database-engine)
