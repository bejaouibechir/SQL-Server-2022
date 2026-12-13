# Atelier — Créer et configurer un login et un user

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 20 à 25 minutes |
| Niveau | Débutant à intermédiaire |
| Instance | SQL Server 2022 |
| Base utilisée | `AdventureWorks2022` |
| Login créé | `LoginAtelierVentes` |
| User créé | `UserAtelierVentes` |

## Objectifs

À la fin de cet atelier, vous saurez :

- créer un login SQL Server au niveau de l’instance ;
- créer un user dans une base et l’associer au login ;
- accorder une permission minimale sur une table ;
- tester les permissions dans le contexte du login ;
- vérifier qu’un objet non autorisé reste inaccessible.

## Scénario

Une application de consultation des ventes doit lire les commandes dans `Sales.SalesOrderHeader`. Elle ne doit pas pouvoir insérer de lignes ni consulter les données personnelles de `Person.Person`.

Le principe du moindre privilège sera appliqué : une seule permission `SELECT` sera accordée sur la table nécessaire.

## Prérequis

- disposer d’une connexion administrative à l’instance ;
- disposer de la base `AdventureWorks2022` ;
- utiliser une version récente de SQL Server Management Studio ;
- activer le mode mixte uniquement si une connexion réelle avec le login SQL doit être testée dans une nouvelle session.

## Étape 1 — Créer le login au niveau de l’instance

> **Explication brève :** Cette étape permet de créer le login au niveau de l’instance afin de disposer de l'objet nécessaire au laboratoire.

Dans l’Explorateur d’objets, développez **Sécurité**, effectuez un clic droit sur **Connexions**, puis sélectionnez **Nouvelle connexion**.

![Création d’un nouveau login](captures/01-nouveau-login.png)

Renseignez les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Nom de connexion | `LoginAtelierVentes` |
| Authentification | Authentification SQL Server |
| Mot de passe | Mot de passe robuste réservé au laboratoire |
| Politique de mot de passe | Activée |
| Expiration du mot de passe | Activée |
| Changement à la prochaine connexion | Désactivé pour cet atelier |
| Base de données par défaut | `AdventureWorks2022` |

![Configuration du login](captures/02-configuration-login.png)

Validez, puis actualisez le dossier **Connexions**. Le login apparaît au niveau de l’instance.

![Login créé dans l’instance](captures/03-login-cree.png)

> **À retenir :** le login permet de s’authentifier auprès de l’instance, mais il ne donne pas automatiquement accès aux objets d’une base.

## Étape 2 — Créer le user dans la base

> **Explication brève :** Cette étape permet de créer le user dans la base afin de disposer de l'objet nécessaire au laboratoire.

Développez `AdventureWorks2022` > **Sécurité** > **Utilisateurs**, puis sélectionnez **Nouvel utilisateur**.

![Création d’un nouvel utilisateur](captures/04-nouvel-utilisateur.png)

Configurez l’utilisateur :

| Paramètre | Valeur |
|---|---|
| Type | SQL user with login |
| Nom d’utilisateur | `UserAtelierVentes` |
| Nom de connexion | `LoginAtelierVentes` |
| Schéma par défaut | `dbo` |

![Association du user au login](captures/05-association-user-login.png)

> **À retenir :** le user représente le login à l’intérieur de `AdventureWorks2022`. Un même login peut être associé à un user différent dans chaque base.

## Étape 3 — Accorder uniquement la permission nécessaire

> **Explication brève :** Cette étape permet d'accorder uniquement la permission nécessaire et précise le rôle de cette action dans le laboratoire.

Dans la page **Securables**, cliquez sur **Search**, recherchez les objets spécifiques, puis sélectionnez la table `Sales.SalesOrderHeader`.

![Sélection de la table SalesOrderHeader](captures/06-selection-securisable.png)

Dans la liste des permissions explicites, cochez uniquement **Grant** pour `Select`, puis validez.

![Attribution de la permission SELECT](captures/07-permission-select.png)

Le user peut maintenant lire `Sales.SalesOrderHeader`, mais il ne possède aucun droit d’insertion sur cette table.

## Étape 4 — Tester l’identité et l’accès autorisé

> **Explication brève :** Cette étape permet de tester l’identité et l’accès autorisé avant de poursuivre l'atelier.

Exécutez le script suivant avec votre connexion administrative :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'LoginAtelierVentes';

SELECT
    ORIGINAL_LOGIN() AS ConnexionInitiale,
    SUSER_SNAME()    AS LoginActuel,
    USER_NAME()      AS UserActuel;

SELECT
    HAS_PERMS_BY_NAME(
        'Sales.SalesOrderHeader', 'OBJECT', 'SELECT'
    ) AS PeutLire,
    HAS_PERMS_BY_NAME(
        'Sales.SalesOrderHeader', 'OBJECT', 'INSERT'
    ) AS PeutInserer;

SELECT TOP (5)
    SalesOrderID,
    OrderDate,
    CustomerID,
    TotalDue
FROM Sales.SalesOrderHeader;

REVERT;
GO
```

Résultats attendus :

- `LoginActuel` vaut `LoginAtelierVentes` ;
- `UserActuel` vaut `UserAtelierVentes` ;
- `PeutLire` vaut `1` ;
- `PeutInserer` vaut `0` ;
- cinq commandes sont retournées.

![Test positif de la permission SELECT](captures/08-test-positif.png)

## Étape 5 — Vérifier le refus sur un autre objet

> **Explication brève :** Cette étape permet de vérifier le refus sur un autre objet avant de poursuivre l'atelier.

Exécutez ce second test :

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'LoginAtelierVentes';
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
BEGIN TRY
    SELECT TOP (1) *
    FROM Person.Person;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS AccesRefuse;
END CATCH;
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
REVERT;
GO
```

La lecture de `Person.Person` doit être refusée, car aucune permission n’a été accordée sur cette table.

![Test d’un accès refusé](captures/09-test-refuse.png)

## Validation de l’atelier

L’atelier est réussi si :

- le login existe au niveau de l’instance ;
- le user existe uniquement dans `AdventureWorks2022` ;
- l’association login/user est correcte ;
- la lecture de `Sales.SalesOrderHeader` réussit ;
- la permission `INSERT` reste absente ;
- la lecture de `Person.Person` échoue ;
- le contexte initial est restauré avec `REVERT`.

## Nettoyage avant l’atelier suivant

Exécutez le nettoyage depuis une connexion administrative différente de `LoginAtelierVentes`.

Le user doit être supprimé avant le login. Les éventuelles sessions encore ouvertes avec le login sont ensuite identifiées et arrêtées.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserAtelierVentes') IS NOT NULL
    DROP USER UserAtelierVentes;
GO

-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
DECLARE @SessionId int;
DECLARE @Commande nvarchar(50);

DECLARE SessionsLogin CURSOR LOCAL FAST_FORWARD FOR
SELECT session_id
FROM sys.dm_exec_sessions
WHERE login_name = N'LoginAtelierVentes'
  AND session_id <> @@SPID;

OPEN SessionsLogin;
FETCH NEXT FROM SessionsLogin INTO @SessionId;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @Commande =
        N'KILL ' + CONVERT(nvarchar(11), @SessionId);

    PRINT @Commande;
    EXEC sys.sp_executesql @Commande;

    FETCH NEXT FROM SessionsLogin INTO @SessionId;
END;

CLOSE SessionsLogin;
DEALLOCATE SessionsLogin;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF SUSER_ID(N'LoginAtelierVentes') IS NOT NULL
    DROP LOGIN LoginAtelierVentes;
GO
```

Vérifiez que le user et le login ont disparu :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.server_principals
WHERE name = N'LoginAtelierVentes';

USE AdventureWorks2022;

SELECT name
FROM sys.database_principals
WHERE name = N'UserAtelierVentes';
```

Les deux requêtes ne doivent retourner aucune ligne. Actualisez ensuite les dossiers **Connexions** et **Utilisateurs** dans l’Explorateur d’objets de SSMS.

## Scénario 2 — Créer un Windows user

### Objectif

Associer le login Windows existant `DESKTOP-463V422\director` à un user dans `AdventureWorks2022`, puis lui accorder uniquement la lecture de `Sales.Customer`.

### Étape 1 — Vérifier le login Windows

> **Explication brève :** Cette étape permet de vérifier le login Windows avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, type_desc
FROM sys.server_principals
WHERE name = N'DESKTOP-463V422\director';
```

Le résultat attendu est `WINDOWS_LOGIN`.

![Vérification du login Windows](captures/10-verification-login-windows.png)

### Étape 2 — Créer le Windows user

> **Explication brève :** Cette étape permet de créer le Windows user afin de disposer de l'objet nécessaire au laboratoire.

Dans `AdventureWorks2022` > **Sécurité** > **Utilisateurs**, sélectionnez **Nouvel utilisateur**.

![Création d’un Windows user](captures/11-nouveau-windows-user.png)

Renseignez les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Type | Windows user |
| Nom d’utilisateur | `UserWindowsDirector` |
| Nom de connexion | `DESKTOP-463V422\director` |
| Langue par défaut | English |
| Schéma par défaut | `dbo` |

![Configuration du Windows user](captures/12-configuration-windows-user.png)

Le login Windows reste défini au niveau de l’instance. `UserWindowsDirector` représente ce login uniquement dans `AdventureWorks2022`.

### Étape 3 — Accorder une permission minimale

> **Explication brève :** Cette étape permet d'accorder une permission minimale et précise le rôle de cette action dans le laboratoire.

Dans **Securables**, recherchez et sélectionnez la table `Sales.Customer`.

![Sélection de Sales.Customer](captures/13-selection-sales-customer.png)

Cochez uniquement **Grant** pour la permission `Select`, puis validez.

![Permission SELECT accordée au Windows user](captures/14-permission-select-windows-user.png)

### Étape 4 — Tester l’identité et la lecture autorisée

> **Explication brève :** Cette étape permet de tester l’identité et la lecture autorisée avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';

SELECT
    ORIGINAL_LOGIN() AS ConnexionInitiale,
    SUSER_SNAME()    AS LoginActuel,
    USER_NAME()      AS UserActuel;

SELECT
    HAS_PERMS_BY_NAME(
        'Sales.Customer', 'OBJECT', 'SELECT'
    ) AS PeutLire,
    HAS_PERMS_BY_NAME(
        'Sales.Customer', 'OBJECT', 'INSERT'
    ) AS PeutInserer;

SELECT TOP (5)
    CustomerID,
    PersonID,
    StoreID,
    TerritoryID
FROM Sales.Customer;

REVERT;
GO
```

Résultats attendus :

- `LoginActuel` vaut `DESKTOP-463V422\director` ;
- `UserActuel` vaut `UserWindowsDirector` ;
- `PeutLire` vaut `1` ;
- `PeutInserer` vaut `0` ;
- cinq clients sont retournés.

![Test positif du Windows user](captures/15-test-windows-user.png)

### Étape 5 — Vérifier le refus sur une autre table

> **Explication brève :** Cette étape permet de vérifier le refus sur une autre table avant de poursuivre l'atelier.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
BEGIN TRY
    SELECT TOP (1) * FROM Person.Person;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS AccesRefuse;
END CATCH;
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
REVERT;
GO
```

La lecture de `Person.Person` est refusée, car aucune permission n’a été accordée sur cette table.

![Accès refusé au Windows user](captures/16-refus-windows-user.png)

### Nettoyage du scénario Windows

Exécutez le nettoyage depuis une connexion administrative différente de `DESKTOP-463V422\director`.

Le script ferme les sessions du compte Windows encore connectées à `AdventureWorks2022`, puis supprime uniquement le user de la base. Le login Windows est conservé au niveau de l’instance.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
DECLARE @SessionId int;
DECLARE @Commande nvarchar(50);

DECLARE SessionsWindows CURSOR LOCAL FAST_FORWARD FOR
SELECT session_id
FROM sys.dm_exec_sessions
WHERE login_name = N'DESKTOP-463V422\director'
  AND database_id = DB_ID(N'AdventureWorks2022')
  AND session_id <> @@SPID;

OPEN SessionsWindows;
FETCH NEXT FROM SessionsWindows INTO @SessionId;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @Commande =
        N'KILL ' + CONVERT(nvarchar(11), @SessionId);

    PRINT @Commande;
    EXEC sys.sp_executesql @Commande;

    FETCH NEXT FROM SessionsWindows INTO @SessionId;
END;

CLOSE SessionsWindows;
DEALLOCATE SessionsWindows;
GO

-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserWindowsDirector') IS NOT NULL
    DROP USER UserWindowsDirector;
GO
```

Vérifiez le nettoyage :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.database_principals
WHERE name = N'UserWindowsDirector';
```

La requête ne doit retourner aucune ligne. Actualisez ensuite le dossier **Utilisateurs** dans l’Explorateur d’objets. Le login `DESKTOP-463V422\director` ne doit pas être supprimé.

## Scénario 3 — Créer un SQL user with password

### Objectif

Créer un contained user capable de s’authentifier directement auprès de `AdventureWorks2022`, sans login défini au niveau de l’instance.

### Étape 1 — Activer l’authentification des bases contenues

> **Explication brève :** Cette étape permet d'activer l’authentification des bases contenues afin de rendre la fonctionnalité opérationnelle.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Modifie l'option d'instance requise puis applique la nouvelle configuration.
EXEC sp_configure 'contained database authentication', 1;
RECONFIGURE;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
ALTER DATABASE AdventureWorks2022
SET CONTAINMENT = PARTIAL;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, containment_desc
FROM sys.databases
WHERE name = N'AdventureWorks2022';
```

Le résultat attendu pour `containment_desc` est `PARTIAL`.

![Activation de la base contenue](captures/17-activation-base-contenue.png)

### Étape 2 — Créer le contained user

> **Explication brève :** Cette étape permet de créer le contained user afin de disposer de l'objet nécessaire au laboratoire.

Dans `AdventureWorks2022` > **Sécurité** > **Utilisateurs**, sélectionnez **Nouvel utilisateur**.

![Création d’un contained user](captures/18-nouveau-contained-user.png)

Configurez l’utilisateur :

| Paramètre | Valeur |
|---|---|
| Type | SQL user with password |
| Nom d’utilisateur | `ContainedVentes` |
| Mot de passe | Mot de passe robuste réservé au laboratoire |
| Langue par défaut | English |
| Schéma par défaut | `dbo` |

![Configuration du contained user](captures/19-configuration-contained-user.png)

### Étape 3 — Accorder uniquement la permission nécessaire

> **Explication brève :** Cette étape permet d'accorder uniquement la permission nécessaire et précise le rôle de cette action dans le laboratoire.

Dans **Securables**, sélectionnez `Sales.SalesOrderHeader`, puis cochez uniquement **Grant** pour `Select`.

![Permission SELECT du contained user](captures/20-permission-contained-user.png)

### Étape 4 — Préparer la connexion dans SSMS

> **Explication brève :** Cette étape permet de préparer la connexion dans SSMS pour les manipulations suivantes.

Ouvrez une nouvelle connexion avec les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Serveur | `DESKTOP-463V422\FIRST` |
| Authentification | SQL Server Authentication |
| Login | `ContainedVentes` |
| Mot de passe | Mot de passe défini lors de la création |

![Identifiants du contained user](captures/21-connexion-contained-user.png)

#### Piège à connaître : la base initiale est obligatoire

Si aucune base initiale n’est indiquée, SSMS tente d’authentifier `ContainedVentes` dans `master`. Comme cet utilisateur existe uniquement dans `AdventureWorks2022`, la connexion échoue avec l’erreur 18456.

![Erreur lorsque la base initiale est absente](captures/22-erreur-base-initiale-absente.png)

Dans l’onglet **Connection Properties**, saisissez obligatoirement `AdventureWorks2022` dans **Connect to database**, puis relancez la connexion.

![Sélection obligatoire de la base initiale](captures/23-base-initiale-adventureworks.png)

> **À retenir :** un contained user s’authentifie auprès d’une base précise. Le client doit donc transmettre cette base comme catalogue initial dans la connexion.

### Étape 5 — Vérifier la configuration

> **Explication brève :** Cette étape permet de vérifier la configuration avant de poursuivre l'atelier.

Depuis une connexion administrative, exécutez :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT value_in_use
FROM sys.configurations
WHERE name = 'contained database authentication';

USE AdventureWorks2022;

SELECT
    name,
    type_desc,
    authentication_type_desc
FROM sys.database_principals
WHERE name = N'ContainedVentes';
```

Résultats attendus :

- `value_in_use` vaut `1` ;
- `type_desc` vaut `SQL_USER` ;
- `authentication_type_desc` vaut `DATABASE`.

![Vérification du contained user](captures/24-verification-contained-user.png)

### Étape 6 — Tester les permissions depuis la session contenue

> **Explication brève :** Cette étape permet de tester les permissions depuis la session contenue avant de poursuivre l'atelier.

Depuis la connexion `ContainedVentes`, vérifiez l’identité, la lecture autorisée et l’absence du droit d’insertion :

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    SUSER_SNAME() AS IdentiteConnectee,
    USER_NAME()   AS UserActuel,
    DB_NAME()     AS BaseActuelle;

SELECT
    HAS_PERMS_BY_NAME(
        'Sales.SalesOrderHeader', 'OBJECT', 'SELECT'
    ) AS PeutLire,
    HAS_PERMS_BY_NAME(
        'Sales.SalesOrderHeader', 'OBJECT', 'INSERT'
    ) AS PeutInserer;

SELECT TOP (5)
    SalesOrderID,
    OrderDate,
    CustomerID,
    TotalDue
FROM Sales.SalesOrderHeader;
```

Résultats attendus : `PeutLire = 1`, `PeutInserer = 0` et cinq commandes retournées.

![Test positif du contained user](captures/25-test-contained-user.png)

### Étape 7 — Vérifier le refus sur une autre table

> **Explication brève :** Cette étape permet de vérifier le refus sur une autre table avant de poursuivre l'atelier.

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
BEGIN TRY
    SELECT TOP (1) * FROM Person.Person;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS AccesRefuse;
END CATCH;
```

La lecture de `Person.Person` doit être refusée.

![Accès refusé au contained user](captures/26-refus-contained-user.png)

### Nettoyage du scénario contained user

Exécutez ce nettoyage depuis une connexion administrative différente de `ContainedVentes`.

Le script ferme les sessions du contained user, supprime l’utilisateur, remet `AdventureWorks2022` en mode non contenu et désactive l’option serveur si aucune autre base contenue ne l’utilise.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
DECLARE @SessionId int;
DECLARE @Commande nvarchar(50);

DECLARE SessionsContained CURSOR LOCAL FAST_FORWARD FOR
SELECT session_id
FROM sys.dm_exec_sessions
WHERE login_name = N'ContainedVentes'
  AND database_id = DB_ID(N'AdventureWorks2022')
  AND session_id <> @@SPID;

OPEN SessionsContained;
FETCH NEXT FROM SessionsContained INTO @SessionId;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @Commande =
        N'KILL ' + CONVERT(nvarchar(11), @SessionId);

    PRINT @Commande;
    EXEC sys.sp_executesql @Commande;

    FETCH NEXT FROM SessionsContained INTO @SessionId;
END;

CLOSE SessionsContained;
DEALLOCATE SessionsContained;
GO

-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'ContainedVentes') IS NOT NULL
    DROP USER ContainedVentes;
GO

-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
IF NOT EXISTS
(
    SELECT 1
    FROM AdventureWorks2022.sys.database_principals
    WHERE authentication_type_desc = N'DATABASE'
      AND principal_id > 4
)
BEGIN
    ALTER DATABASE AdventureWorks2022
    SET CONTAINMENT = NONE;
END;
ELSE
BEGIN
    PRINT N'CONTAINMENT reste sur PARTIAL : un autre contained user existe.';
END;
GO

-- Modifie l'option d'instance requise puis applique la nouvelle configuration.
IF NOT EXISTS
(
    SELECT 1
    FROM sys.databases
    WHERE containment_desc <> N'NONE'
)
BEGIN
    EXEC sp_configure 'contained database authentication', 0;
    RECONFIGURE;
END;
GO
```

Vérifiez le nettoyage :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, containment_desc
FROM sys.databases
WHERE name = N'AdventureWorks2022';

USE AdventureWorks2022;

SELECT name
FROM sys.database_principals
WHERE name = N'ContainedVentes';
```

Résultats attendus : `containment_desc = NONE` et aucune ligne pour `ContainedVentes`. Actualisez ensuite le dossier **Utilisateurs** dans l’Explorateur d’objets.

## Scénario 4 — Créer un SQL user without login

### Objectif

Créer une identité interne à `AdventureWorks2022`. Ce user ne peut pas ouvrir de connexion, mais il peut recevoir des permissions et servir de contexte avec `EXECUTE AS USER` ou dans un module SQL.

### Étape 1 — Créer le user sans login

> **Explication brève :** Cette étape permet de créer le user sans login afin de disposer de l'objet nécessaire au laboratoire.

Dans `AdventureWorks2022` > **Sécurité** > **Utilisateurs**, sélectionnez **Nouvel utilisateur**.

![Création d’un user sans login](captures/27-nouveau-user-sans-login.png)

Configurez l’utilisateur :

| Paramètre | Valeur |
|---|---|
| Type | SQL user without login |
| Nom d’utilisateur | `UserLectureInterne` |
| Schéma par défaut | `dbo` |

![Configuration du user sans login](captures/28-configuration-user-sans-login.png)

### Étape 2 — Accorder uniquement la permission nécessaire

> **Explication brève :** Cette étape permet d'accorder uniquement la permission nécessaire et précise le rôle de cette action dans le laboratoire.

Dans **Securables**, recherchez et sélectionnez `Sales.SalesOrderHeader`.

![Sélection de SalesOrderHeader](captures/29-selection-objet-user-sans-login.png)

Cochez uniquement **Grant** pour la permission `Select`, puis validez.

![Permission SELECT du user sans login](captures/30-permission-user-sans-login.png)

### Étape 3 — Vérifier l’absence de login

> **Explication brève :** Cette étape permet de vérifier l’absence de login avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    type_desc,
    authentication_type_desc,
    SUSER_SNAME(sid) AS LoginAssocie
FROM sys.database_principals
WHERE name = N'UserLectureInterne';
```

Résultats attendus :

- `type_desc` vaut `SQL_USER` ;
- `authentication_type_desc` vaut `NONE` ;
- `LoginAssocie` vaut `NULL`.

![Vérification de l’absence de login](captures/31-verification-user-sans-login.png)

### Étape 4 — Tester le contexte interne

> **Explication brève :** Cette étape permet de tester le contexte interne avant de poursuivre l'atelier.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = 'UserLectureInterne';

SELECT
    ORIGINAL_LOGIN() AS ConnexionInitiale,
    SUSER_SNAME()    AS LoginServeur,
    USER_NAME()      AS UserActuel;

SELECT
    HAS_PERMS_BY_NAME(
        'Sales.SalesOrderHeader', 'OBJECT', 'SELECT'
    ) AS PeutLire,
    HAS_PERMS_BY_NAME(
        'Sales.SalesOrderHeader', 'OBJECT', 'INSERT'
    ) AS PeutInserer;

SELECT TOP (5)
    SalesOrderID,
    OrderDate,
    CustomerID,
    TotalDue
FROM Sales.SalesOrderHeader
ORDER BY SalesOrderID;

REVERT;
GO
```

Résultats attendus : `UserActuel = UserLectureInterne`, `PeutLire = 1`, `PeutInserer = 0` et cinq commandes retournées.

`LoginServeur` peut afficher le SID interne du user : aucune identité de connexion serveur ne lui est associée.

![Test positif du user sans login](captures/32-test-user-sans-login.png)

### Étape 5 — Vérifier le refus sur une autre table

> **Explication brève :** Cette étape permet de vérifier le refus sur une autre table avant de poursuivre l'atelier.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = 'UserLectureInterne';

BEGIN TRY
    SELECT TOP (1) *
    FROM Person.Person;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS AccesRefuse;
END CATCH;

REVERT;
GO
```

La lecture de `Person.Person` doit être refusée.

![Accès refusé au user sans login](captures/33-refus-user-sans-login.png)

### Nettoyage du scénario user sans login

Vérifiez que le contexte a été restauré par `REVERT`, puis supprimez le user. Aucun login serveur ni aucune session autonome ne sont à supprimer.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserLectureInterne') IS NOT NULL
    DROP USER UserLectureInterne;
GO
```

Vérifiez le nettoyage :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.database_principals
WHERE name = N'UserLectureInterne';
```

La requête ne doit retourner aucune ligne. Actualisez ensuite le dossier **Utilisateurs** dans l’Explorateur d’objets.

## Scénario 5 — Créer un user associé à un certificat

### Objectif

Autoriser `DESKTOP-463V422\director` à lire certaines colonnes de `Person.Person` uniquement par une procédure signée. Le compte ne reçoit aucun droit direct sur la table.

### Étape 1 — Créer l’appelant et la procédure

> **Explication brève :** Cette étape permet de créer l’appelant et la procédure afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Crée ou configure l'utilisateur de base associé au scénario.
IF DATABASE_PRINCIPAL_ID(N'UserWindowsDirector') IS NULL
    CREATE USER UserWindowsDirector
    FOR LOGIN [DESKTOP-463V422\director]
    WITH DEFAULT_SCHEMA = dbo;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
CREATE OR ALTER PROCEDURE dbo.usp_LirePersonnesSigne
AS
BEGIN
    SET NOCOUNT ON;

    EXEC sys.sp_executesql N'
        SELECT TOP (5)
            BusinessEntityID,
            FirstName,
            LastName
        FROM Person.Person
        ORDER BY BusinessEntityID;';
END;
GO

-- Applique les autorisations nécessaires pour tester le comportement de sécurité.
GRANT EXECUTE
ON OBJECT::dbo.usp_LirePersonnesSigne
TO UserWindowsDirector;
GO
```

Le SQL dynamique garantit que la démonstration ne repose pas simplement sur le chaînage de propriété.

### Étape 2 — Constater l’échec avant la signature

> **Explication brève :** Cette étape présente « constater l’échec avant la signature » et explique son utilité dans le laboratoire.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';

BEGIN TRY
    EXEC dbo.usp_LirePersonnesSigne;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS EchecAvantSignature;
END CATCH;

REVERT;
GO
```

La procédure échoue, car `director` ne possède pas la permission `SELECT` sur `Person.Person`.

![Échec de la procédure avant signature](captures/34-echec-avant-signature.png)

### Étape 3 — Créer le certificat

> **Explication brève :** Cette étape permet de créer le certificat afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Crée ou active les éléments cryptographiques nécessaires au chiffrement.
CREATE CERTIFICATE CertLecturePerson
    ENCRYPTION BY PASSWORD = 'Certificat#SQL2022!Person-7'
    WITH SUBJECT = 'Lecture contrôlée de Person.Person';
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, subject, expiry_date
FROM sys.certificates
WHERE name = N'CertLecturePerson';
```

![Création du certificat](captures/35-creation-certificat.png)

### Étape 4 — Créer le user associé au certificat

> **Explication brève :** Cette étape permet de créer le user associé au certificat afin de disposer de l'objet nécessaire au laboratoire.

Dans `AdventureWorks2022` > **Sécurité** > **Utilisateurs**, sélectionnez **Nouvel utilisateur**.

![Création d’un user certificat](captures/36-nouveau-user-certificat.png)

Renseignez les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Type | User mapped to a certificate |
| Nom d’utilisateur | `UserCertLecturePerson` |
| Certificat | `CertLecturePerson` |

![Association du user au certificat](captures/37-configuration-user-certificat.png)

Ce user ne possède ni login ni mot de passe et ne peut pas ouvrir une session.

### Étape 5 — Accorder le droit porté par la signature

> **Explication brève :** Cette étape permet d'accorder le droit porté par la signature et précise le rôle de cette action dans le laboratoire.

Dans **Securables**, recherchez et sélectionnez `Person.Person`.

![Sélection de Person.Person](captures/38-selection-person-person.png)

Accordez uniquement **Grant** pour `Select`, puis validez.

![Permission SELECT du user certificat](captures/39-permission-user-certificat.png)

La permission appartient au user certificat, pas à `director`.

### Étape 6 — Signer la procédure

> **Explication brève :** Cette étape présente « signer la procédure » et explique son utilité dans le laboratoire.

```sql
-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
ADD SIGNATURE
TO OBJECT::dbo.usp_LirePersonnesSigne
BY CERTIFICATE CertLecturePerson
WITH PASSWORD = 'Certificat#SQL2022!Person-7';
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    OBJECT_NAME(major_id) AS ModuleSigne,
    crypt_type_desc
FROM sys.crypt_properties
WHERE major_id = OBJECT_ID(N'dbo.usp_LirePersonnesSigne');
```

Le résultat attendu est `SIGNATURE BY CERTIFICATE`.

![Signature de la procédure](captures/40-signature-procedure-certificat.png)

> **Attention :** toute modification de la procédure avec `ALTER PROCEDURE` ou `CREATE OR ALTER PROCEDURE` supprime sa signature. Il faut alors la signer à nouveau.

### Étape 7 — Tester la procédure signée

> **Explication brève :** Cette étape permet de tester la procédure signée avant de poursuivre l'atelier.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';

-- Réussit grâce aux permissions ajoutées par la signature
EXEC dbo.usp_LirePersonnesSigne;

-- L’accès direct reste interdit
BEGIN TRY
    SELECT TOP (1) *
    FROM Person.Person;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS AccesDirectRefuse;
END CATCH;

REVERT;
GO
```

La procédure retourne cinq personnes, tandis que l’accès direct à la table reste refusé.

![Procédure autorisée et accès direct refusé](captures/41-test-procedure-signee.png)

### Nettoyage du scénario user certificat

Vérifiez que le contexte a été restauré par `REVERT`, puis supprimez les objets dans l’ordre suivant : procédure, user certificat, certificat et user Windows de démonstration. Le login Windows `director` est conservé.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
IF OBJECT_ID(N'dbo.usp_LirePersonnesSigne', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_LirePersonnesSigne;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserCertLecturePerson') IS NOT NULL
    DROP USER UserCertLecturePerson;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF EXISTS
(
    SELECT 1
    FROM sys.certificates
    WHERE name = N'CertLecturePerson'
)
    DROP CERTIFICATE CertLecturePerson;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserWindowsDirector') IS NOT NULL
    DROP USER UserWindowsDirector;
GO
```

Vérifiez le nettoyage :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.database_principals
WHERE name IN (N'UserCertLecturePerson', N'UserWindowsDirector');

SELECT name
FROM sys.certificates
WHERE name = N'CertLecturePerson';

SELECT OBJECT_ID(N'dbo.usp_LirePersonnesSigne') AS ProcedureRestante;
```

Résultats attendus : aucune ligne pour les users et le certificat, puis `NULL` pour la procédure. Actualisez les dossiers **Utilisateurs**, **Certificats** et **Procédures stockées**.

## Scénario 6 — Créer un user associé à une clé asymétrique

### Objectif

Autoriser `DESKTOP-463V422\director` à lire certaines colonnes de `Sales.CreditCard` uniquement par une procédure signée avec une clé asymétrique. Le compte ne reçoit aucun droit direct sur la table.

### Étape 1 — Créer l’appelant et la procédure

> **Explication brève :** Cette étape permet de créer l’appelant et la procédure afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Crée ou configure l'utilisateur de base associé au scénario.
IF DATABASE_PRINCIPAL_ID(N'UserWindowsDirector') IS NULL
    CREATE USER UserWindowsDirector
    FOR LOGIN [DESKTOP-463V422\director]
    WITH DEFAULT_SCHEMA = dbo;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
CREATE OR ALTER PROCEDURE dbo.usp_LireCartesAsym
AS
BEGIN
    SET NOCOUNT ON;

    EXEC sys.sp_executesql N'
        SELECT TOP (5)
            CreditCardID,
            CardType,
            ExpMonth,
            ExpYear
        FROM Sales.CreditCard
        ORDER BY CreditCardID;';
END;
GO

-- Applique les autorisations nécessaires pour tester le comportement de sécurité.
GRANT EXECUTE
ON OBJECT::dbo.usp_LireCartesAsym
TO UserWindowsDirector;
GO
```

### Étape 2 — Constater l’échec avant la signature

> **Explication brève :** Cette étape présente « constater l’échec avant la signature » et explique son utilité dans le laboratoire.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';

BEGIN TRY
    EXEC dbo.usp_LireCartesAsym;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS EchecAvantSignature;
END CATCH;

REVERT;
GO
```

La procédure échoue, car `director` ne possède pas la permission `SELECT` sur `Sales.CreditCard`.

![Échec avant signature par clé asymétrique](captures/42-echec-avant-signature-asym.png)

### Étape 3 — Créer la clé asymétrique

> **Explication brève :** Cette étape permet de créer la clé asymétrique afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
CREATE ASYMMETRIC KEY KeyLectureCarte
WITH ALGORITHM = RSA_3072
ENCRYPTION BY PASSWORD = 'Asym#SQL2022!Carte-7';
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    algorithm_desc,
    key_length,
    pvt_key_encryption_type_desc
FROM sys.asymmetric_keys
WHERE name = N'KeyLectureCarte';
```

Les résultats attendus sont `RSA_3072`, une longueur de `3072` bits et `ENCRYPTED_BY_PASSWORD`.

![Création de la clé asymétrique](captures/43-creation-cle-asymetrique.png)

### Étape 4 — Créer le user associé à la clé

> **Explication brève :** Cette étape permet de créer le user associé à la clé afin de disposer de l'objet nécessaire au laboratoire.

Dans `AdventureWorks2022` > **Sécurité** > **Utilisateurs**, sélectionnez **Nouvel utilisateur**, puis choisissez **User mapped to an asymmetric key**.

![Choix du type user mapped to an asymmetric key](captures/44-type-user-cle-asymetrique.png)

Renseignez les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Type | User mapped to an asymmetric key |
| Nom d’utilisateur | `UserAsymLectureCarte` |
| Clé asymétrique | `KeyLectureCarte` |

![Association du user à la clé asymétrique](captures/45-configuration-user-cle-asymetrique.png)

Ce user ne possède ni login ni mot de passe et ne peut pas ouvrir une session.

### Étape 5 — Accorder la permission portée par la signature

> **Explication brève :** Cette étape permet d'accorder la permission portée par la signature et précise le rôle de cette action dans le laboratoire.

Dans **Securables**, recherchez et sélectionnez `Sales.CreditCard`.

![Sélection de Sales.CreditCard](captures/46-selection-sales-creditcard.png)

Accordez uniquement **Grant** pour `Select`, puis validez.

![Permission SELECT du user associé à la clé](captures/47-permission-user-cle-asymetrique.png)

### Étape 6 — Signer la procédure

> **Explication brève :** Cette étape présente « signer la procédure » et explique son utilité dans le laboratoire.

```sql
-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
ADD SIGNATURE
TO OBJECT::dbo.usp_LireCartesAsym
BY ASYMMETRIC KEY KeyLectureCarte
WITH PASSWORD = 'Asym#SQL2022!Carte-7';
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    OBJECT_NAME(major_id) AS ModuleSigne,
    crypt_type_desc
FROM sys.crypt_properties
WHERE major_id = OBJECT_ID(N'dbo.usp_LireCartesAsym');
```

Le résultat attendu est `SIGNATURE BY ASYMMETRIC KEY`.

![Signature par clé asymétrique](captures/48-signature-procedure-cle-asymetrique.png)

> **Attention :** toute modification de la procédure supprime sa signature. Elle doit alors être signée à nouveau.

### Étape 7 — Tester la procédure signée

> **Explication brève :** Cette étape permet de tester la procédure signée avant de poursuivre l'atelier.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';

-- Réussit grâce aux permissions ajoutées par la signature
EXEC dbo.usp_LireCartesAsym;

-- L’accès direct reste interdit
BEGIN TRY
    SELECT TOP (1) *
    FROM Sales.CreditCard;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS AccesDirectRefuse;
END CATCH;

REVERT;
GO
```

La procédure retourne cinq lignes sans exposer le numéro de carte, tandis que l’accès direct à la table reste refusé.

![Procédure signée et accès direct refusé](captures/49-test-procedure-cle-asymetrique.png)

### Nettoyage du scénario user associé à une clé asymétrique

Vérifiez que le contexte a été restauré par `REVERT`, puis supprimez les objets dans l’ordre suivant : procédure, user associé, clé asymétrique et user Windows de démonstration. Le login Windows `director` est conservé.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
IF OBJECT_ID(N'dbo.usp_LireCartesAsym', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_LireCartesAsym;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserAsymLectureCarte') IS NOT NULL
    DROP USER UserAsymLectureCarte;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
IF EXISTS
(
    SELECT 1
    FROM sys.asymmetric_keys
    WHERE name = N'KeyLectureCarte'
)
    DROP ASYMMETRIC KEY KeyLectureCarte;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserWindowsDirector') IS NOT NULL
    DROP USER UserWindowsDirector;
GO
```

Vérifiez le nettoyage :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.database_principals
WHERE name IN (N'UserAsymLectureCarte', N'UserWindowsDirector');

SELECT name
FROM sys.asymmetric_keys
WHERE name = N'KeyLectureCarte';

SELECT OBJECT_ID(N'dbo.usp_LireCartesAsym') AS ProcedureRestante;
```

Résultats attendus : aucune ligne pour les users et la clé, puis `NULL` pour la procédure. Actualisez les dossiers **Utilisateurs**, **Clés asymétriques** et **Procédures stockées**.

## Synthèse

| Objet | Rôle dans l’atelier |
|---|---|
| `LoginAtelierVentes` | Authentifie la connexion au niveau de l’instance |
| `UserAtelierVentes` | Représente le login dans `AdventureWorks2022` |
| `DESKTOP-463V422\director` | Login authentifié par Windows |
| `UserWindowsDirector` | Représente le login Windows dans `AdventureWorks2022` |
| `ContainedVentes` | S’authentifie directement auprès de `AdventureWorks2022` |
| `UserLectureInterne` | Identité interne sans login, utilisable avec `EXECUTE AS USER` |
| `UserCertLecturePerson` | Porte la permission ajoutée à la procédure signée |
| `CertLecturePerson` | Signe le module sans transmettre un droit direct à l’appelant |
| `UserAsymLectureCarte` | Porte la permission ajoutée par la signature asymétrique |
| `KeyLectureCarte` | Clé RSA‑3072 utilisée pour signer la procédure |
| `GRANT SELECT` | Autorise uniquement la lecture de la table nécessaire |
| `EXECUTE AS LOGIN` | Simule le contexte de sécurité du login |
| `REVERT` | Restaure le contexte de sécurité initial |

**Message clé : être connecté à l’instance ne suffit pas ; l’accès aux données dépend du user et de ses permissions dans chaque base.**
