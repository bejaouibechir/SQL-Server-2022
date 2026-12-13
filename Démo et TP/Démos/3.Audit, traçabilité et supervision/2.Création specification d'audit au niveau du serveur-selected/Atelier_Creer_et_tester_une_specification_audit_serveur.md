# Atelier — Créer et tester une spécification d’audit serveur

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 25 à 30 minutes |
| Niveau | Intermédiaire |
| Instance | SQL Server 2022 |
| Audit existant | `Audit_Atelier_2022` |
| Spécification créée | `SpecAuditServeur_Atelier` |
| Login de test | `LoginAuditServeurLab` |

## Objectifs

À la fin de cet atelier, vous saurez :

- créer une spécification d’audit au niveau du serveur ;
- surveiller les connexions réussies et échouées ;
- détecter la création, la modification et la suppression d’un login ;
- consulter et filtrer les événements du fichier d’audit ;
- nettoyer les objets de test sans supprimer l’audit partagé.

## Scénario

L’équipe de sécurité souhaite détecter :

- les tentatives de connexion échouées ;
- les connexions réussies à l’instance ;
- les modifications apportées aux logins SQL Server.

La spécification utilise trois groupes d’actions :

- `FAILED_LOGIN_GROUP` ;
- `SUCCESSFUL_LOGIN_GROUP` ;
- `SERVER_PRINCIPAL_CHANGE_GROUP`.

> Les groupes de connexion peuvent produire beaucoup d’événements. Dans cet atelier, la spécification reste active uniquement pendant le test.

## Prérequis — Vérifier l’audit partagé

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    a.name,
    a.is_state_enabled,
    s.status_desc,
    s.audit_file_path
FROM sys.server_audits AS a
LEFT JOIN sys.dm_server_audit_status AS s
    ON s.audit_id = a.audit_id
WHERE a.name = N'Audit_Atelier_2022';
GO
```

Résultat attendu : `is_state_enabled = 1` et `status_desc = STARTED`.

![Vérification de l’audit partagé actif](captures/01-verification-audit-partage.png)

## Étape 1 — Nettoyer une ancienne exécution

> **Explication brève :** Cette étape retire les objets de test afin de remettre l'environnement en état.

Fermez d’abord toute connexion ouverte avec `LoginAuditServeurLab`, puis exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée, configure ou active l'audit chargé d'enregistrer les événements ciblés.
IF EXISTS
(
    SELECT 1
    FROM sys.server_audit_specifications
    WHERE name = N'SpecAuditServeur_Atelier'
)
BEGIN
    ALTER SERVER AUDIT SPECIFICATION [SpecAuditServeur_Atelier]
    WITH (STATE = OFF);

    DROP SERVER AUDIT SPECIFICATION [SpecAuditServeur_Atelier];
END;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF SUSER_ID(N'LoginAuditServeurLab') IS NOT NULL
    DROP LOGIN LoginAuditServeurLab;
GO
```

Ce nettoyage conserve `Audit_Atelier_2022`.

## Étape 2 — Ouvrir la création d’une spécification serveur

> **Explication brève :** Cette étape permet d'ouvrir la création d’une spécification serveur et précise le rôle de cette action dans le laboratoire.

Dans l’Explorateur d’objets :

1. développez **Sécurité** au niveau de l’instance ;
2. cliquez droit sur **Spécifications d’audit serveur** ;
3. sélectionnez **Nouvelle spécification d’audit serveur…**.

![Ouverture de la création d’une spécification serveur](captures/02-menu-nouvelle-specification-serveur.png)

## Étape 3 — Configurer les groupes d’actions

> **Explication brève :** Cette étape permet de configurer les groupes d’actions avec les paramètres nécessaires au laboratoire.

Renseignez :

| Paramètre | Valeur |
|---|---|
| Nom | `SpecAuditServeur_Atelier` |
| Audit | `Audit_Atelier_2022` |

Ajoutez les groupes suivants :

| Groupe | Utilité |
|---|---|
| `FAILED_LOGIN_GROUP` | Enregistre les échecs d’authentification |
| `SUCCESSFUL_LOGIN_GROUP` | Enregistre les connexions réussies |
| `SERVER_PRINCIPAL_CHANGE_GROUP` | Enregistre les créations, modifications et suppressions de logins |

![Configuration des trois groupes d’actions](captures/03-configuration-specification-serveur.png)

Cliquez sur **OK**.

### Équivalent T-SQL

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée, configure ou active l'audit chargé d'enregistrer les événements ciblés.
CREATE SERVER AUDIT SPECIFICATION [SpecAuditServeur_Atelier]
FOR SERVER AUDIT [Audit_Atelier_2022]
ADD (FAILED_LOGIN_GROUP),
ADD (SUCCESSFUL_LOGIN_GROUP),
ADD (SERVER_PRINCIPAL_CHANGE_GROUP)
WITH (STATE = OFF);
GO
```

> N’exécutez pas ce script si la spécification a déjà été créée avec l’interface graphique.

## Étape 4 — Activer la spécification

> **Explication brève :** Cette étape permet d'activer la spécification afin de rendre la fonctionnalité opérationnelle.

La spécification apparaît initialement avec une croix rouge.

1. cliquez droit sur `SpecAuditServeur_Atelier` ;
2. sélectionnez **Activer la spécification d’audit serveur** ;
3. confirmez l’opération ;
4. actualisez le dossier.

![Activation de la spécification d’audit serveur](captures/04-activation-specification-serveur.png)

## Étape 5 — Vérifier l’activation et les groupes

> **Explication brève :** Cette étape permet de vérifier l’activation et les groupes avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    sas.name AS Specification,
    sas.is_state_enabled,
    sad.audit_action_name
FROM sys.server_audit_specifications AS sas
JOIN sys.server_audit_specification_details AS sad
    ON sad.server_specification_id = sas.server_specification_id
WHERE sas.name = N'SpecAuditServeur_Atelier';
GO
```

Résultat attendu : trois lignes et `is_state_enabled = 1`.

![Vérification de l’activation et des groupes d’actions](captures/05-verification-specification-serveur.png)

## Étape 6 — Créer le login de laboratoire

> **Explication brève :** Cette étape permet de créer le login de laboratoire afin de disposer de l'objet nécessaire au laboratoire.

La création doit être réalisée après l’activation de la spécification afin qu’elle soit auditée.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée ou configure le login utilisé pour la démonstration de sécurité.
CREATE LOGIN LoginAuditServeurLab
WITH
    PASSWORD = N'Lab-Audit#2026!Serveur-74',
    DEFAULT_DATABASE = master,
    CHECK_POLICY = ON,
    CHECK_EXPIRATION = OFF;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    type_desc,
    is_disabled,
    default_database_name
FROM sys.server_principals
WHERE name = N'LoginAuditServeurLab';
GO
```

![Création du login de laboratoire](captures/06-creation-login-laboratoire.png)

## Étape 7 — Produire un échec de connexion

> **Explication brève :** Cette étape permet de produire un échec de connexion afin d'observer son effet dans SQL Server.

Dans SSMS, ouvrez **Connecter > Moteur de base de données**, puis utilisez :

| Champ | Valeur |
|---|---|
| Authentification | Authentification SQL Server |
| Login | `LoginAuditServeurLab` |
| Mot de passe | Saisissez volontairement un mot de passe incorrect |

Cliquez sur **Connecter**. La connexion doit échouer.

![Échec volontaire de connexion du login de laboratoire](captures/07-echec-connexion-login-laboratoire.png)

Fermez le message d’erreur.

## Étape 8 — Produire une connexion réussie

> **Explication brève :** Cette étape permet de produire une connexion réussie afin d'observer son effet dans SQL Server.

Reconnectez-vous avec le mot de passe correct :

```text
Lab-Audit#2026!Serveur-74
```

Dans une nouvelle requête ouverte avec ce login, exécutez :

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    SUSER_SNAME() AS LoginActuel,
    ORIGINAL_LOGIN() AS ConnexionInitiale,
    DB_NAME() AS BaseActuelle;
GO
```

![Connexion réussie sous l’identité de laboratoire](captures/08-connexion-reussie-login-laboratoire.png)

Déconnectez ensuite cette connexion afin de ne pas bloquer le nettoyage.

## Étape 9 — Modifier le login

> **Explication brève :** Cette étape permet de modifier le login et précise le rôle de cette action dans le laboratoire.

Depuis votre connexion administrateur :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée ou configure le login utilisé pour la démonstration de sécurité.
ALTER LOGIN LoginAuditServeurLab
WITH DEFAULT_DATABASE = AdventureWorks2022;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    default_database_name
FROM sys.server_principals
WHERE name = N'LoginAuditServeurLab';
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
WAITFOR DELAY '00:00:02';
GO
```

![Modification du login de laboratoire](captures/09-modification-login-laboratoire.png)

## Étape 10 — Vérifier le moindre privilège

> **Explication brève :** Cette étape permet de vérifier le moindre privilège avant de poursuivre l'atelier.

Depuis la connexion `LoginAuditServeurLab`, une tentative de lecture du fichier avec `sys.fn_get_audit_file` doit échouer.

![Lecture de l’audit refusée au login de laboratoire](captures/10-permission-audit-refusee.png)

Cette erreur est attendue : `LoginAuditServeurLab` ne possède pas la permission SQL Server 2022 `VIEW SERVER SECURITY AUDIT`. La consultation de l’audit doit être réalisée par un administrateur ou un compte d’auditeur dédié.

## Étape 11 — Consulter les événements avec T-SQL

> **Explication brève :** Cette étape permet de consulter les événements avec T-SQL afin de vérifier le résultat obtenu.

Revenez impérativement à la connexion administrateur `DESKTOP-463V422\DELL`, puis exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
WITH Evenements AS
(
    SELECT
        event_time,
        action_id,
        succeeded,
        server_principal_name,
        session_server_principal_name,
        statement,
        ROW_NUMBER() OVER
        (
            PARTITION BY action_id
            ORDER BY event_time DESC
        ) AS Numero
    FROM sys.fn_get_audit_file
    (
        N'C:\SQLAudit\*.sqlaudit',
        DEFAULT,
        DEFAULT
    )
    WHERE server_principal_name = N'LoginAuditServeurLab'
       OR statement LIKE N'%LoginAuditServeurLab%'
)
SELECT
    event_time,
    action_id,
    succeeded,
    server_principal_name,
    statement
FROM Evenements
WHERE Numero = 1
ORDER BY event_time;
GO
```

![Synthèse des événements d’audit serveur](captures/11-synthese-evenements-audit-serveur.png)

Les résultats permettent d’identifier :

- `CR` : création du login ;
- `LGIF` : échec de connexion ;
- `LGDB` : modification du login ;
- `LGIS` : connexion réussie.

## Consultation facultative avec SSMS

Dans **Sécurité > Audits** :

1. cliquez droit sur `Audit_Atelier_2022` ;
2. sélectionnez **Afficher les journaux d’audit** ;
3. utilisez **Load Log** si SSMS ne charge pas automatiquement le fichier ;
4. sélectionnez le fichier `.sqlaudit` le plus récent dans `C:\SQLAudit`.

Le visualiseur SSMS peut ne pas actualiser immédiatement le contenu. La lecture avec `sys.fn_get_audit_file` constitue la validation de référence de cet atelier.

## Nettoyage de l’atelier

Exécutez ce nettoyage depuis la connexion administrateur. Il arrête uniquement les éventuelles sessions du login de laboratoire. La suppression du login est réalisée pendant que la spécification est encore active afin que cette suppression soit également auditée. La spécification est ensuite supprimée, mais `Audit_Atelier_2022` est conservé.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Fermer uniquement les sessions du login de laboratoire
DECLARE @CommandesKill nvarchar(max) = N'';

SELECT @CommandesKill = @CommandesKill
    + N'KILL '
    + CONVERT(nvarchar(11), session_id)
    + N';'
FROM sys.dm_exec_sessions
WHERE login_name = N'LoginAuditServeurLab'
  AND session_id <> @@SPID;

IF @CommandesKill <> N''
    EXEC sys.sp_executesql @CommandesKill;
GO

-- La suppression est encore capturée par la spécification active
IF SUSER_ID(N'LoginAuditServeurLab') IS NOT NULL
    DROP LOGIN LoginAuditServeurLab;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
WAITFOR DELAY '00:00:02';
GO

-- Crée, configure ou active l'audit chargé d'enregistrer les événements ciblés.
IF EXISTS
(
    SELECT 1
    FROM sys.server_audit_specifications
    WHERE name = N'SpecAuditServeur_Atelier'
)
BEGIN
    ALTER SERVER AUDIT SPECIFICATION [SpecAuditServeur_Atelier]
    WITH (STATE = OFF);

    DROP SERVER AUDIT SPECIFICATION [SpecAuditServeur_Atelier];
END;
GO
```

Vérifiez le nettoyage et la conservation de l’audit partagé :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.server_audit_specifications
WHERE name = N'SpecAuditServeur_Atelier';

SELECT SUSER_ID(N'LoginAuditServeurLab') AS LoginRestant;

SELECT
    a.name,
    a.is_state_enabled,
    s.status_desc
FROM sys.server_audits AS a
LEFT JOIN sys.dm_server_audit_status AS s
    ON s.audit_id = a.audit_id
WHERE a.name = N'Audit_Atelier_2022';
GO
```

Résultats attendus :

- aucune spécification `SpecAuditServeur_Atelier` ;
- `LoginRestant = NULL` ;
- `Audit_Atelier_2022` toujours actif avec `STARTED`.

![Vérification du nettoyage et conservation de l’audit partagé](captures/12-verification-nettoyage-specification-serveur.png)

## Synthèse

| Élément | Rôle dans l’atelier |
|---|---|
| `FAILED_LOGIN_GROUP` | Détecte les échecs d’authentification |
| `SUCCESSFUL_LOGIN_GROUP` | Trace les connexions réussies |
| `SERVER_PRINCIPAL_CHANGE_GROUP` | Trace les modifications des logins |
| `LoginAuditServeurLab` | Identité temporaire utilisée pour les tests |
| `Audit_Atelier_2022` | Audit partagé conservé pour les ateliers suivants |

**Message clé : une spécification serveur doit surveiller uniquement les groupes nécessaires, être activée pendant la période utile et être associée à une stratégie de filtrage et de rétention.**
