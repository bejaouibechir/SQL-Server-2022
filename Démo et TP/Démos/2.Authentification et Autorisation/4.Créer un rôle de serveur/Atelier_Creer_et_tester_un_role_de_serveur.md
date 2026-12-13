# Atelier — Créer et tester un rôle de serveur personnalisé

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 20 à 25 minutes |
| Niveau | Intermédiaire |
| Instance | `DESKTOP-463V422\FIRST` — SQL Server 2022 |
| Base de travail | `master` |
| Rôle personnalisé | `RoleGestionSessions` |
| Login membre | `DESKTOP-463V422\director` |

## Objectifs

À la fin de cet atelier, vous saurez :

- créer un rôle de serveur personnalisé ;
- lui accorder des permissions précises au niveau de l’instance ;
- ajouter un login au rôle ;
- vérifier l’appartenance et les permissions effectives ;
- tester le rôle avec `EXECUTE AS LOGIN` et `REVERT` ;
- supprimer proprement tous les objets créés par l’atelier.

## Scénario

Une personne chargée de l’exploitation doit pouvoir consulter les sessions de SQL Server et interrompre une connexion bloquante. Elle ne doit pas recevoir le rôle `sysadmin`.

Le rôle personnalisé regroupe uniquement les permissions suivantes :

| Permission | Utilité |
|---|---|
| `VIEW SERVER STATE` | Consulter les sessions et l’état de l’instance |
| `ALTER ANY CONNECTION` | Arrêter une session avec `KILL` |

> **Attention :** `ALTER ANY CONNECTION` est une permission sensible. Une session interrompue peut déclencher l’annulation d’une transaction.

## Étape 1 — Vérifier le login utilisé

> **Explication brève :** Cette étape permet de vérifier le login utilisé avant de poursuivre l'atelier.

Exécutez la requête suivante avec un compte `sysadmin` :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    type_desc,
    is_disabled
FROM sys.server_principals
WHERE name = N'DESKTOP-463V422\director';
GO
```

Résultat attendu : une ligne de type `WINDOWS_LOGIN` avec `is_disabled = 0`.

Si aucune ligne n’est retournée, créez d’abord le login Windows, à condition que le compte existe réellement dans Windows :

```sql
-- Crée ou configure le login utilisé pour la démonstration de sécurité.
CREATE LOGIN [DESKTOP-463V422\director]
FROM WINDOWS;
GO
```

## Étape 2 — Créer le rôle dans SSMS

> **Explication brève :** Cette étape permet de créer le rôle dans SSMS afin de disposer de l'objet nécessaire au laboratoire.

Dans l’Explorateur d’objets :

1. développez **Sécurité** puis **Rôles de serveur** ;
2. effectuez un clic droit sur **Rôles de serveur** ;
3. sélectionnez **Nouveau rôle de serveur** ;
4. saisissez `RoleGestionSessions` comme nom du rôle ;
5. conservez le propriétaire proposé par SSMS.

Dans **Sécurisables**, sélectionnez le serveur puis accordez uniquement :

- `View server state` ;
- `Alter any connection`.

Dans **Membres**, ajoutez `DESKTOP-463V422\director`, puis validez.

> N’exécutez pas ensuite le bloc de création T-SQL de l’étape 3 : il représente l’équivalent scripté de cette manipulation.

## Étape 3 — Équivalent T-SQL de la création

> **Explication brève :** Cette étape présente « équivalent T-SQL de la création » et explique son utilité dans le laboratoire.

Utilisez ce bloc à la place de l’étape 2 lorsque vous souhaitez automatiser la création :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
IF EXISTS
(
    SELECT 1
    FROM sys.server_principals
    WHERE name = N'RoleGestionSessions'
      AND type = 'R'
)
    THROW 50001,
          'RoleGestionSessions existe déjà. Exécutez le nettoyage.',
          1;
GO

-- Crée le rôle ou gère ses membres afin de regrouper les autorisations.
CREATE SERVER ROLE RoleGestionSessions;
GO

-- Applique les autorisations nécessaires pour tester le comportement de sécurité.
GRANT VIEW SERVER STATE
TO RoleGestionSessions;

GRANT ALTER ANY CONNECTION
TO RoleGestionSessions;
GO

-- Crée le rôle ou gère ses membres afin de regrouper les autorisations.
ALTER SERVER ROLE RoleGestionSessions
ADD MEMBER [DESKTOP-463V422\director];
GO
```

## Étape 4 — Vérifier le rôle et son membre

> **Explication brève :** Cette étape permet de vérifier le rôle et son membre avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    r.name AS RoleServeur,
    m.name AS Membre,
    m.type_desc AS TypeMembre
FROM sys.server_role_members AS srm
JOIN sys.server_principals AS r
    ON r.principal_id = srm.role_principal_id
JOIN sys.server_principals AS m
    ON m.principal_id = srm.member_principal_id
WHERE r.name = N'RoleGestionSessions';
GO
```

Résultat attendu : `DESKTOP-463V422\director` apparaît comme membre de `RoleGestionSessions`.

## Étape 5 — Vérifier les permissions accordées au rôle

> **Explication brève :** Cette étape permet de vérifier les permissions accordées au rôle avant de poursuivre l'atelier.

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    r.name AS RoleServeur,
    p.permission_name,
    p.state_desc
FROM sys.server_permissions AS p
JOIN sys.server_principals AS r
    ON r.principal_id = p.grantee_principal_id
WHERE r.name = N'RoleGestionSessions'
ORDER BY p.permission_name;
GO
```

Résultats attendus :

- `ALTER ANY CONNECTION` — `GRANT` ;
- `VIEW SERVER STATE` — `GRANT`.

## Étape 6 — Tester les permissions effectives

> **Explication brève :** Cette étape permet de tester les permissions effectives avant de poursuivre l'atelier.

Le test suivant change temporairement le contexte de sécurité de la session :

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
SELECT
    ORIGINAL_LOGIN() AS ConnexionInitiale,
    SUSER_SNAME() AS LoginActuel;

SELECT
    HAS_PERMS_BY_NAME(
        NULL, NULL, 'VIEW SERVER STATE'
    ) AS PeutObserver,
    HAS_PERMS_BY_NAME(
        NULL, NULL, 'ALTER ANY CONNECTION'
    ) AS PeutTerminer;

SELECT TOP (10)
    session_id,
    login_name,
    host_name,
    program_name,
    status
FROM sys.dm_exec_sessions
WHERE is_user_process = 1
ORDER BY session_id;

REVERT;
GO
```

Résultats attendus :

- `LoginActuel` vaut `DESKTOP-463V422\director` ;
- `PeutObserver` vaut `1` ;
- `PeutTerminer` vaut `1` ;
- les sessions utilisateur sont visibles ;
- après `REVERT`, le contexte initial est restauré.

> Pour une permission au niveau du serveur, utilisez `HAS_PERMS_BY_NAME(NULL, NULL, 'permission')`. La valeur `'SERVER'` comme deuxième argument retournerait `NULL`.

## Étape 7 — Démonstration facultative de `KILL`

> **Explication brève :** Cette étape présente « démonstration facultative de `KILL` » et explique son utilité dans le laboratoire.

Cette démonstration nécessite deux fenêtres de requête. N’interrompez jamais une session système, une sauvegarde ou une opération importante.

### Fenêtre A — Créer une session d’attente

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT @@SPID AS SessionATerminer;
WAITFOR DELAY '00:05:00';
GO
```

Notez le numéro retourné avant le démarrage de l’attente.

### Fenêtre B — Interrompre la session avec le rôle

Remplacez `<session_id>` par le numéro affiché dans la fenêtre A :

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
KILL <session_id>;
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
REVERT;
GO
```

Résultat attendu : la fenêtre A reçoit un message indiquant que la session a été arrêtée.

Si la session annulée exécutait une transaction, suivez la progression de son annulation avec :

```sql
-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
KILL <session_id> WITH STATUSONLY;
GO
```

## Étape 8 — Montrer la limite du rôle

> **Explication brève :** Cette étape permet de montrer la limite du rôle et précise le rôle de cette action dans le laboratoire.

Le rôle peut gérer les connexions, mais il ne peut pas modifier la configuration globale de l’instance.

```sql
-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS LOGIN = 'DESKTOP-463V422\director';
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
SELECT
    HAS_PERMS_BY_NAME(
        NULL, NULL, 'ALTER SETTINGS'
    ) AS PeutModifierConfiguration,
    HAS_PERMS_BY_NAME(
        NULL, NULL, 'CONTROL SERVER'
    ) AS ControleTotal;

REVERT;
GO
```

Résultat attendu : les deux valeurs sont `0`.

## Nettoyage de l’atelier

Exécutez le nettoyage avec un compte `sysadmin`. Le login Windows préexistant est conservé.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée le rôle ou gère ses membres afin de regrouper les autorisations.
IF IS_SRVROLEMEMBER
(
    N'RoleGestionSessions',
    N'DESKTOP-463V422\director'
) = 1
BEGIN
    ALTER SERVER ROLE RoleGestionSessions
    DROP MEMBER [DESKTOP-463V422\director];
END;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
IF EXISTS
(
    SELECT 1
    FROM sys.server_principals
    WHERE name = N'RoleGestionSessions'
      AND type = 'R'
)
BEGIN
    DROP SERVER ROLE RoleGestionSessions;
END;
GO
```

Vérifiez le nettoyage :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, type_desc
FROM sys.server_principals
WHERE name = N'RoleGestionSessions';
GO
```

La requête ne doit retourner aucune ligne. Actualisez ensuite le dossier **Sécurité > Rôles de serveur** dans SSMS.

## Captures à réaliser sur SQL Server 2022

Les anciennes images du dossier ne doivent pas être réutilisées. Réalisez de nouvelles captures :

1. ouverture de **Nouveau rôle de serveur** ;
2. saisie du nom `RoleGestionSessions` ;
3. attribution des deux permissions ;
4. ajout du login `director` ;
5. vérification dans `sys.server_role_members` ;
6. résultat `PeutObserver = 1` et `PeutTerminer = 1` ;
7. accès à `sys.dm_exec_sessions` ;
8. refus des permissions `ALTER SETTINGS` et `CONTROL SERVER` ;
9. résultat du nettoyage.

## Synthèse

| Élément | Fonction |
|---|---|
| `RoleGestionSessions` | Regroupe les permissions de diagnostic des sessions |
| `VIEW SERVER STATE` | Autorise la consultation de l’activité de l’instance |
| `ALTER ANY CONNECTION` | Autorise l’utilisation de `KILL` |
| `ALTER SERVER ROLE … ADD MEMBER` | Ajoute un login au rôle |
| `EXECUTE AS LOGIN` | Teste les permissions d’un login sans ouvrir une nouvelle session |
| `REVERT` | Restaure obligatoirement le contexte initial |

**Message clé : un rôle personnalisé permet de regrouper des permissions serveur précises sans attribuer `sysadmin`.**
