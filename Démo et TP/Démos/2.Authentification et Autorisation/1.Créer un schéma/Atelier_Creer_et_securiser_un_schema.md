# Atelier — Créer, organiser et sécuriser un schéma

## Fiche de l’atelier

| Élément          | Description              |
| ---------------- | ------------------------ |
| Durée indicative | 30 à 40 minutes          |
| Niveau           | Débutant à intermédiaire |
| Instance         | SQL Server 2022          |
| Base             | `AdventureWorks2022`     |
| Schéma           | `LabVentes`              |
| Rôle             | `RoleLectureLabVentes`   |
| User de test     | `UserLectureLabVentes`   |

## Objectifs

À la fin de cet atelier, vous saurez :

- créer un schéma et identifier son propriétaire ;
- créer directement un objet dans un schéma ;
- transférer un objet avec `ALTER SCHEMA … TRANSFER` ;
- attribuer une permission à un rôle au niveau du schéma ;
- constater que cette permission couvre les objets actuels et futurs ;
- créer puis retirer une exception avec `DENY` et `REVOKE` ;
- diagnostiquer les droits effectifs ;
- restaurer le contexte avec `REVERT` et nettoyer tous les objets.

## Scénario

Une équipe doit consulter les objets fonctionnels liés aux ventes. Les permissions ne seront pas accordées table par table : elles seront centralisées sur le schéma `LabVentes` et attribuées au rôle `RoleLectureLabVentes`.

```text
UserLectureLabVentes
        ↓ membre
RoleLectureLabVentes
        ↓ GRANT SELECT
      LabVentes
        ↓ couvre
Tables actuelles et futures
```

## Étape 1 — Préparer l’atelier

> **Explication brève :** Cette étape permet de préparer l’atelier pour les manipulations suivantes.

Dans SSMS, exécutez intégralement :

```text
01_Preparer_Atelier_Schema.sql
```

Le script refuse de continuer lorsqu’un objet portant le même nom existe déjà.

## Étape 2 — Créer le schéma

> **Explication brève :** Cette étape permet de créer le schéma afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA LabVentes AUTHORIZATION dbo;
GO
```

Le schéma constitue un espace de noms et une frontière d’autorisation. Son propriétaire est `dbo` ; il est distinct des users qui utiliseront les objets.

Vérification :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name AS SchemaNom,
    USER_NAME(principal_id) AS Proprietaire
FROM sys.schemas
WHERE name = N'LabVentes';
```

## Étape 3 — Transférer un objet dans le schéma

> **Explication brève :** Cette étape permet de transférer un objet dans le schéma et précise le rôle de cette action dans le laboratoire.

La table est d’abord créée sous `dbo`, puis transférée :

```sql
-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
ALTER SCHEMA LabVentes
TRANSFER dbo.ProduitSchemaLab;
GO
```

Après le transfert, son nom complet devient :

```text
LabVentes.ProduitSchemaLab
```

Les données sont conservées. Les références qui utilisent l’ancien nom `dbo.ProduitSchemaLab` doivent cependant être corrigées.

## Étape 4 — Créer directement un objet dans le schéma

> **Explication brève :** Cette étape permet de créer directement un objet dans le schéma afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE LabVentes.CommandeSchemaLab
(
    CommandeID int PRIMARY KEY,
    ProduitID int NOT NULL,
    Quantite int NOT NULL,
    DateCommande date NOT NULL
);
GO
```

Les deux méthodes sont donc possibles : création directe ou transfert d’un objet existant.

## Étape 5 — Créer le rôle et le user de test

> **Explication brève :** Cette étape permet de créer le rôle et le user de test afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Crée ou configure l'utilisateur de base associé au scénario.
CREATE USER UserLectureLabVentes WITHOUT LOGIN;
CREATE ROLE RoleLectureLabVentes AUTHORIZATION dbo;

ALTER ROLE RoleLectureLabVentes
ADD MEMBER UserLectureLabVentes;
GO
```

Le user sans login est utilisé uniquement avec `EXECUTE AS USER`. Dans une application réelle, le rôle contiendrait le user associé au login ou à l’identité applicative.

## Étape 6 — Accorder une permission au niveau du schéma

> **Explication brève :** Cette étape permet d'accorder une permission au niveau du schéma et précise le rôle de cette action dans le laboratoire.

```sql
-- Applique les autorisations nécessaires pour tester le comportement de sécurité.
GRANT SELECT ON SCHEMA::LabVentes
TO RoleLectureLabVentes;
GO
```

Une seule instruction accorde la lecture sur :

- `LabVentes.ProduitSchemaLab` ;
- `LabVentes.CommandeSchemaLab` ;
- les futurs objets compatibles ajoutés à `LabVentes`.

## Étape 7 — Tester les deux tables existantes

> **Explication brève :** Cette étape permet de tester les deux tables existantes avant de poursuivre l'atelier.

Exécutez la première partie de `02_Tester_Permissions_Schema.sql` :

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = N'UserLectureLabVentes';

SELECT * FROM LabVentes.ProduitSchemaLab;
SELECT * FROM LabVentes.CommandeSchemaLab;

REVERT;
GO
```

Les deux lectures doivent réussir. `REVERT` restaure obligatoirement le contexte initial.

## Étape 8 — Vérifier l’héritage sur un futur objet

> **Explication brève :** Cette étape permet de vérifier l’héritage sur un futur objet avant de poursuivre l'atelier.

Le script de test crée `LabVentes.NouveauteSchemaLab` après le `GRANT`. Aucune permission supplémentaire n’est accordée.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = N'UserLectureLabVentes';

SELECT *
FROM LabVentes.NouveauteSchemaLab;

REVERT;
GO
```

La lecture réussit grâce à la permission déjà définie sur le schéma.

## Étape 9 — Créer une exception avec `DENY`

> **Explication brève :** Cette étape permet de créer une exception avec `DENY` afin de disposer de l'objet nécessaire au laboratoire.

```sql
-- Applique les autorisations nécessaires pour tester le comportement de sécurité.
DENY SELECT ON OBJECT::LabVentes.CommandeSchemaLab
TO UserLectureLabVentes;
GO
```

Le user conserve la lecture des autres tables du schéma, mais ne peut plus lire `CommandeSchemaLab`. Cette exception doit rester rare et documentée.

Le script utilise `TRY…CATCH`, puis exécute `REVERT`, afin que l’erreur attendue ne laisse jamais la session sous une identité simulée.

## Étape 10 — Retirer l’exception avec `REVOKE`

> **Explication brève :** Cette étape permet de retirer l’exception avec `REVOKE` et précise le rôle de cette action dans le laboratoire.

```sql
-- Applique les autorisations nécessaires pour tester le comportement de sécurité.
REVOKE SELECT ON OBJECT::LabVentes.CommandeSchemaLab
FROM UserLectureLabVentes;
GO
```

`REVOKE` retire le `DENY` explicite. Le `GRANT SELECT` hérité du rôle au niveau du schéma redevient effectif.

## Étape 11 — Diagnostiquer les permissions effectives

> **Explication brève :** Cette étape permet de diagnostiquer les permissions effectives avant de poursuivre l'atelier.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = N'UserLectureLabVentes';

SELECT
    HAS_PERMS_BY_NAME(
        N'LabVentes', N'SCHEMA', N'SELECT'
    ) AS PeutLireSchema,
    HAS_PERMS_BY_NAME(
        N'LabVentes.CommandeSchemaLab', N'OBJECT', N'SELECT'
    ) AS PeutLireCommandes,
    HAS_PERMS_BY_NAME(
        N'LabVentes.CommandeSchemaLab', N'OBJECT', N'UPDATE'
    ) AS PeutModifierCommandes;

REVERT;
GO
```

Résultats attendus :

| Test                    | Valeur |
| ----------------------- | ------:|
| `PeutLireSchema`        | 1      |
| `PeutLireCommandes`     | 1      |
| `PeutModifierCommandes` | 0      |

## Nettoyage et retour à l’état initial

Ouvrez une nouvelle fenêtre SSMS avec votre compte administrateur et exécutez :

```text
03_Nettoyer_Atelier_Schema.sql
```

Le nettoyage supprime, dans cet ordre :

1. les trois tables de l’atelier ;
2. le membre du rôle ;
3. le user ;
4. le rôle ;
5. le schéma `LabVentes`.

Les trois requêtes finales doivent retourner zéro ligne. Aucun objet initial d’AdventureWorks2022 n’est modifié ou supprimé.

## Captures à réaliser sur SQL Server 2022

Les anciennes images du dossier ne sont pas utilisées. Réalisez de nouvelles captures :

1. création du schéma et propriétaire `dbo` ;
2. table sous `dbo` avant le transfert ;
3. objets regroupés sous `LabVentes` après le transfert ;
4. rôle, membre et `GRANT SELECT` sur le schéma ;
5. lecture réussie des deux tables ;
6. lecture réussie du futur objet ;
7. refus ciblé après `DENY` ;
8. permissions restaurées après `REVOKE` ;
9. résultat de `HAS_PERMS_BY_NAME` ;
10. nettoyage avec trois résultats vides.

## Synthèse

| Élément                   | Fonction                              |
| ------------------------- | ------------------------------------- |
| Schéma                    | Regroupe et sécurise les objets       |
| `AUTHORIZATION dbo`       | Définit le propriétaire du schéma     |
| `ALTER SCHEMA … TRANSFER` | Déplace un objet vers un autre schéma |
| Rôle de base              | Centralise les permissions des users  |
| `GRANT … ON SCHEMA`       | Couvre les objets actuels et futurs   |
| `DENY`                    | Crée une exception restrictive        |
| `REVOKE`                  | Retire la décision explicite          |
| `EXECUTE AS` / `REVERT`   | Teste puis restaure le contexte       |

**Message clé : attribuer les permissions au rôle sur le schéma simplifie la sécurité et accompagne automatiquement l’évolution des objets.**
