# Atelier — Créer et gérer un rôle de base de données

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 20 à 25 minutes |
| Niveau | Débutant à intermédiaire |
| Instance | SQL Server 2022 |
| Base utilisée | `AdventureWorks2022` |
| Rôle personnalisé | `RoleLectureVentes` |
| Membres | `UserVentesA`, `UserVentesB` |

## Objectifs

À la fin de cet atelier, vous saurez :

- créer un rôle de base de données personnalisé ;
- accorder des permissions au rôle plutôt qu’aux utilisateurs ;
- ajouter et retirer des membres ;
- vérifier les permissions et les appartenances dans les vues de catalogue ;
- constater que le retrait d’un membre ne modifie pas les autres membres.

## Scénario

Deux identités internes doivent consulter les clients et les commandes. Elles ne doivent pas pouvoir insérer de données.

Les permissions sont attribuées à un rôle unique. Les utilisateurs héritent de ces permissions tant qu’ils restent membres du rôle.

## Étape 1 — Créer les users de démonstration

> **Explication brève :** Cette étape permet de créer les users de démonstration afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Crée ou configure l'utilisateur de base associé au scénario.
CREATE USER UserVentesA WITHOUT LOGIN;
CREATE USER UserVentesB WITHOUT LOGIN;
GO
```

![Création des deux users sans login](captures/01-creation-users-demo.png)

Ces users ne peuvent pas ouvrir une connexion. Ils sont utilisés avec `EXECUTE AS USER` afin de tester les permissions du rôle.

## Étape 2 — Créer le rôle personnalisé

> **Explication brève :** Cette étape permet de créer le rôle personnalisé afin de disposer de l'objet nécessaire au laboratoire.

Dans `AdventureWorks2022` > **Sécurité** > **Rôles** > **Rôles de base de données**, sélectionnez **Nouveau rôle de base de données**.

![Création d’un rôle de base de données](captures/02-nouveau-role-base.png)

Renseignez les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Nom du rôle | `RoleLectureVentes` |
| Propriétaire | `dbo` |

![Configuration du rôle](captures/03-configuration-role.png)

Un rôle personnalisé permet d’accorder uniquement les permissions nécessaires, contrairement à un rôle fixe large comme `db_datareader`.

## Étape 3 — Ajouter les membres

> **Explication brève :** Cette étape permet d'ajouter les membres afin de disposer de l'objet nécessaire au laboratoire.

Ouvrez les propriétés de `RoleLectureVentes`.

![Ouverture des propriétés du rôle](captures/04-proprietes-role.png)

Dans la section des membres, cliquez sur **Add**, puis sélectionnez les deux users.

![Sélection des membres du rôle](captures/05-selection-membres-role.png)

Ajoutez :

- `UserVentesA` ;
- `UserVentesB`.

![Ajout des deux membres](captures/06-ajout-deux-membres.png)

## Étape 4 — Accorder les permissions au rôle

> **Explication brève :** Cette étape permet d'accorder les permissions au rôle et précise le rôle de cette action dans le laboratoire.

Dans **Securables**, ajoutez les deux tables suivantes :

- `Sales.Customer` ;
- `Sales.SalesOrderHeader`.

![Ajout de SalesOrderHeader aux sécurisables](captures/07-ajout-salesorderheader.png)

Sélectionnez successivement chaque table et cochez uniquement **Grant** pour la permission `Select`.

![Permission SELECT sur les deux tables](captures/08-permissions-deux-tables.png)

Le rôle peut lire les deux tables, mais ne peut ni insérer, ni modifier, ni supprimer leurs données.

## Étape 5 — Vérifier les membres et les permissions

> **Explication brève :** Cette étape permet de vérifier les membres et les permissions avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    r.name AS RoleBase,
    u.name AS Membre
FROM sys.database_role_members AS drm
JOIN sys.database_principals AS r
    ON r.principal_id = drm.role_principal_id
JOIN sys.database_principals AS u
    ON u.principal_id = drm.member_principal_id
WHERE r.name = N'RoleLectureVentes';

SELECT
    USER_NAME(dp.grantee_principal_id) AS RoleBase,
    OBJECT_SCHEMA_NAME(dp.major_id) AS SchemaObjet,
    OBJECT_NAME(dp.major_id) AS Objet,
    dp.permission_name,
    dp.state_desc
FROM sys.database_permissions AS dp
WHERE dp.grantee_principal_id =
      DATABASE_PRINCIPAL_ID(N'RoleLectureVentes');
```

Résultats attendus :

- deux membres : `UserVentesA` et `UserVentesB` ;
- deux permissions `SELECT` avec l’état `GRANT` ;
- une permission sur `Sales.Customer` ;
- une permission sur `Sales.SalesOrderHeader`.

![Vérification des permissions du rôle](captures/09-verification-permissions-role.png)

## Étape 6 — Tester un membre du rôle

> **Explication brève :** Cette étape permet de tester un membre du rôle avant de poursuivre l'atelier.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = 'UserVentesA';

SELECT USER_NAME() AS UserActuel;

SELECT TOP (5)
    CustomerID,
    PersonID,
    StoreID
FROM Sales.Customer;

SELECT TOP (5)
    SalesOrderID,
    OrderDate,
    TotalDue
FROM Sales.SalesOrderHeader;

SELECT
    HAS_PERMS_BY_NAME(
        'Sales.SalesOrderHeader', 'OBJECT', 'INSERT'
    ) AS PeutInserer;

REVERT;
GO
```

Les deux lectures doivent réussir et `PeutInserer` doit valoir `0`.

## Étape 7 — Retirer un membre

> **Explication brève :** Cette étape permet de retirer un membre et précise le rôle de cette action dans le laboratoire.

```sql
-- Crée le rôle ou gère ses membres afin de regrouper les autorisations.
ALTER ROLE RoleLectureVentes
DROP MEMBER UserVentesA;
GO
```

![Retrait de UserVentesA](captures/10-retrait-membre.png)

Les permissions du rôle restent inchangées. Seule l’appartenance de `UserVentesA` est supprimée.

## Étape 8 — Comparer le membre retiré et le membre restant

> **Explication brève :** Cette étape permet de comparer le membre retiré et le membre restant et précise le rôle de cette action dans le laboratoire.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = 'UserVentesA';

BEGIN TRY
    SELECT TOP (1) *
    FROM Sales.Customer;
END TRY
BEGIN CATCH
    SELECT ERROR_MESSAGE() AS AccesUserVentesA;
END CATCH;

REVERT;
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = 'UserVentesB';

SELECT TOP (5)
    CustomerID,
    PersonID,
    StoreID
FROM Sales.Customer;

SELECT TOP (5)
    SalesOrderID,
    OrderDate,
    TotalDue
FROM Sales.SalesOrderHeader;

REVERT;
GO
```

Résultats attendus :

- `UserVentesA` reçoit une erreur de permission ;
- `UserVentesB` conserve la lecture des deux tables.

![Comparaison après le retrait d’un membre](captures/11-comparaison-apres-retrait.png)

## Nettoyage de l’atelier

Vérifiez que le contexte a été restauré avec `REVERT`, puis retirez les membres encore présents avant de supprimer les users et le rôle.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Crée le rôle ou gère ses membres afin de regrouper les autorisations.
IF EXISTS
(
    SELECT 1
    FROM sys.database_role_members AS drm
    WHERE drm.role_principal_id =
          DATABASE_PRINCIPAL_ID(N'RoleLectureVentes')
      AND drm.member_principal_id =
          DATABASE_PRINCIPAL_ID(N'UserVentesA')
)
    ALTER ROLE RoleLectureVentes DROP MEMBER UserVentesA;
GO

-- Crée le rôle ou gère ses membres afin de regrouper les autorisations.
IF EXISTS
(
    SELECT 1
    FROM sys.database_role_members AS drm
    WHERE drm.role_principal_id =
          DATABASE_PRINCIPAL_ID(N'RoleLectureVentes')
      AND drm.member_principal_id =
          DATABASE_PRINCIPAL_ID(N'UserVentesB')
)
    ALTER ROLE RoleLectureVentes DROP MEMBER UserVentesB;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserVentesA') IS NOT NULL
    DROP USER UserVentesA;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserVentesB') IS NOT NULL
    DROP USER UserVentesB;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'RoleLectureVentes') IS NOT NULL
    DROP ROLE RoleLectureVentes;
GO
```

Vérifiez le nettoyage :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, type_desc
FROM sys.database_principals
WHERE name IN
(
    N'RoleLectureVentes',
    N'UserVentesA',
    N'UserVentesB'
);
```

La requête ne doit retourner aucune ligne. Actualisez ensuite les dossiers **Utilisateurs** et **Rôles de base de données**.

## Synthèse

| Élément | Rôle dans l’atelier |
|---|---|
| `RoleLectureVentes` | Centralise les permissions de consultation |
| `UserVentesA` | Membre retiré pendant la démonstration |
| `UserVentesB` | Membre qui conserve les permissions |
| `ALTER ROLE … ADD MEMBER` | Ajoute une identité au rôle |
| `ALTER ROLE … DROP MEMBER` | Retire une identité sans modifier le rôle |
| `GRANT SELECT` | Accorde la lecture au rôle et à tous ses membres |

**Message clé : les permissions doivent être attribuées aux rôles ; les utilisateurs sont ensuite ajoutés ou retirés selon leurs responsabilités.**
