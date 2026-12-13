# Atelier — Créer et tester une spécification d’audit de base de données

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 25 à 30 minutes |
| Niveau | Intermédiaire |
| Instance | SQL Server 2022 |
| Base utilisée | `AdventureWorks2022` |
| Audit existant | `Audit_Atelier_2022` |
| Spécification créée | `SpecAuditBDD_Atelier` |
| Objet surveillé | `AuditLab.ClientAudit` |
| Principal surveillé | `UserAuditLab` |

## Objectifs

À la fin de cet atelier, vous saurez :

- créer une spécification d’audit dans une base de données ;
- auditer précisément des actions sur un objet et pour un principal ;
- produire des événements `SELECT` et `UPDATE` contrôlés ;
- consulter les fichiers avec SSMS et `sys.fn_get_audit_file` ;
- nettoyer les objets de laboratoire sans supprimer l’audit serveur partagé.

## Scénario

Une table de laboratoire contient des données considérées comme sensibles. L’entreprise souhaite tracer les consultations et les modifications réalisées par un utilisateur déterminé, sans auditer toutes les tables ni tous les utilisateurs de la base.

L’atelier utilise donc une spécification ciblée sur :

- les actions `SELECT` et `UPDATE` ;
- la table `AuditLab.ClientAudit` ;
- l’utilisateur `UserAuditLab`.

## Prérequis — Vérifier l’audit serveur

L’atelier précédent doit avoir créé et activé `Audit_Atelier_2022`.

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

![Vérification de l’audit serveur actif](captures/01-verification-audit-serveur-actif.png)

## Étape 1 — Nettoyer une ancienne exécution

> **Explication brève :** Cette étape retire les objets de test afin de remettre l'environnement en état.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF EXISTS
(
    SELECT 1
    FROM sys.database_audit_specifications
    WHERE name = N'SpecAuditBDD_Atelier'
)
BEGIN
    ALTER DATABASE AUDIT SPECIFICATION [SpecAuditBDD_Atelier]
    WITH (STATE = OFF);

    DROP DATABASE AUDIT SPECIFICATION [SpecAuditBDD_Atelier];
END;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF OBJECT_ID(N'AuditLab.ClientAudit', N'U') IS NOT NULL
    DROP TABLE AuditLab.ClientAudit;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserAuditLab') IS NOT NULL
    DROP USER UserAuditLab;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF SCHEMA_ID(N'AuditLab') IS NOT NULL
    DROP SCHEMA AuditLab;
GO
```

Ce nettoyage ne supprime pas `Audit_Atelier_2022`, car il sera également utilisé par l’atelier de spécification serveur.

## Étape 2 — Préparer le scénario de test

> **Explication brève :** Cette étape permet de préparer le scénario de test pour les manipulations suivantes.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA AuditLab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE AuditLab.ClientAudit
(
    ClientID     int           NOT NULL PRIMARY KEY,
    NomClient    nvarchar(80)  NOT NULL,
    NiveauRisque varchar(10)   NOT NULL
);
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT INTO AuditLab.ClientAudit
    (ClientID, NomClient, NiveauRisque)
VALUES
    (1, N'Client Alpha', 'FAIBLE'),
    (2, N'Client Beta',  'ELEVE');
GO

-- Crée ou configure l'utilisateur de base associé au scénario.
CREATE USER UserAuditLab WITHOUT LOGIN;
GO

-- Applique les autorisations nécessaires pour tester le comportement de sécurité.
GRANT SELECT, UPDATE
ON OBJECT::AuditLab.ClientAudit
TO UserAuditLab;
GO
```

Vérifiez les données initiales :

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT *
FROM AuditLab.ClientAudit;
GO
```

![Préparation de la table et de l’utilisateur de laboratoire](captures/02-preparation-table-et-utilisateur.png)

## Étape 3 — Ouvrir la création d’une spécification

> **Explication brève :** Cette étape permet d'ouvrir la création d’une spécification et précise le rôle de cette action dans le laboratoire.

Dans l’Explorateur d’objets :

1. développez `AdventureWorks2022` ;
2. développez **Sécurité** ;
3. cliquez droit sur **Spécifications d’audit de base de données** ;
4. sélectionnez **Nouvelle spécification d’audit de base de données…**.

![Ouverture de la création d’une spécification de base](captures/03-menu-nouvelle-specification-base.png)

## Étape 4 — Configurer les actions auditées

> **Explication brève :** Cette étape permet de configurer les actions auditées avec les paramètres nécessaires au laboratoire.

Renseignez :

| Paramètre | Valeur |
|---|---|
| Nom | `SpecAuditBDD_Atelier` |
| Audit | `Audit_Atelier_2022` |

Ajoutez deux lignes :

| Type d’action | Classe | Schéma | Objet | Principal |
|---|---|---|---|---|
| `SELECT` | `OBJECT` | `AuditLab` | `ClientAudit` | `UserAuditLab` |
| `UPDATE` | `OBJECT` | `AuditLab` | `ClientAudit` | `UserAuditLab` |

Pour renseigner correctement l’objet dans chaque ligne :

1. sélectionnez `OBJECT` dans la colonne **Classe de l’objet** ;
2. saisissez `AuditLab` dans **Schéma de l’objet** ;
3. dans **Nom de l’objet**, cliquez sur le bouton `…` ;
4. dans la fenêtre de sélection, recherchez et choisissez la table `AuditLab.ClientAudit` ;
5. validez avec **OK** ;
6. vérifiez que le nom affiché est `ClientAudit` ;
7. sélectionnez `UserAuditLab` comme principal ;
8. répétez la sélection de l’objet pour la ligne `UPDATE`.

Selon la version de SSMS, la sélection de `AuditLab.ClientAudit` peut renseigner automatiquement les colonnes **Schéma de l’objet** et **Nom de l’objet**. Ne validez la spécification que lorsque les deux lignes affichent explicitement `AuditLab` et `ClientAudit`.

![Configuration ciblée des actions SELECT et UPDATE](captures/04-configuration-specification-base.png)

Cliquez sur **OK**.

### Équivalent T-SQL

La même configuration pourrait être créée avec :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
CREATE DATABASE AUDIT SPECIFICATION [SpecAuditBDD_Atelier]
FOR SERVER AUDIT [Audit_Atelier_2022]
ADD
(
    SELECT ON OBJECT::AuditLab.ClientAudit
    BY UserAuditLab
),
ADD
(
    UPDATE ON OBJECT::AuditLab.ClientAudit
    BY UserAuditLab
)
WITH (STATE = OFF);
GO
```

> N’exécutez pas ce script si la spécification a déjà été créée avec l’interface graphique.

## Étape 5 — Activer la spécification

> **Explication brève :** Cette étape permet d'activer la spécification afin de rendre la fonctionnalité opérationnelle.

La spécification apparaît initialement avec une croix rouge. Cliquez droit sur `SpecAuditBDD_Atelier`, puis sélectionnez **Activer la spécification d’audit de base de données**.

![Activation de la spécification d’audit de base de données](captures/05-activation-specification-base.png)

Confirmez l’opération et actualisez le dossier avant d’exécuter les actions à auditer.

## Étape 6 — Vérifier la configuration

> **Explication brève :** Cette étape permet de vérifier la configuration avant de poursuivre l'atelier.

Commencez par vérifier que la spécification est effectivement active :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    is_state_enabled
FROM sys.database_audit_specifications
WHERE name = N'SpecAuditBDD_Atelier';
GO
```

`is_state_enabled` doit impérativement valoir `1`.

![Vérification de l’activation de la spécification](captures/06-verification-activation-specification.png)

Pour afficher le détail des actions configurées :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    das.name AS Specification,
    das.is_state_enabled,
    sad.audit_action_name,
    sad.class_desc,
    OBJECT_SCHEMA_NAME(sad.major_id) AS SchemaObjet,
    OBJECT_NAME(sad.major_id) AS Objet,
    USER_NAME(sad.audited_principal_id) AS PrincipalAudite
FROM sys.database_audit_specifications AS das
JOIN sys.database_audit_specification_details AS sad
    ON sad.database_specification_id = das.database_specification_id
WHERE das.name = N'SpecAuditBDD_Atelier';
GO
```

Résultat attendu : deux lignes, `SELECT` et `UPDATE`, avec `is_state_enabled = 1`.

## Étape 7 — Produire les événements audités

> **Explication brève :** Cette étape permet de produire les événements audités afin d'observer son effet dans SQL Server.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Change temporairement le contexte de sécurité afin de vérifier les permissions effectives.
EXECUTE AS USER = N'UserAuditLab';

SELECT
    ClientID,
    NomClient,
    NiveauRisque
FROM AuditLab.ClientAudit;

UPDATE AuditLab.ClientAudit
SET NiveauRisque = 'ELEVE'
WHERE ClientID = 1;

SELECT
    ClientID,
    NomClient,
    NiveauRisque
FROM AuditLab.ClientAudit
WHERE ClientID = 1;

REVERT;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
WAITFOR DELAY '00:00:02';
GO
```

![Exécution des actions SELECT et UPDATE auditées](captures/07-execution-actions-auditees.png)

Le premier et le dernier `SELECT` ainsi que l’`UPDATE` correspondent aux actions ciblées par la spécification.

## Étape 8 — Consulter les journaux avec SSMS

> **Explication brève :** Cette étape permet de consulter les journaux avec SSMS afin de vérifier le résultat obtenu.

Dans **Sécurité > Audits** :

1. cliquez droit sur `Audit_Atelier_2022` ;
2. sélectionnez **Afficher les journaux d’audit** ;
3. recherchez les événements dont l’objet est `ClientAudit`.

![Ouverture des journaux de l’audit](captures/08-menu-journaux-audit.png)

Vérifiez notamment :

- la date et l’heure ;
- l’action `SELECT` ou `UPDATE` ;
- la base `AdventureWorks2022` ;
- le schéma `AuditLab` ;
- l’objet `ClientAudit` ;
- le principal `UserAuditLab` ;
- le texte de l’instruction.

## Étape 9 — Lire les fichiers avec T-SQL

> **Explication brève :** Cette étape permet de lire les fichiers avec T-SQL afin de vérifier le résultat obtenu.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT TOP (20)
    event_time,
    action_id,
    succeeded,
    server_principal_name,
    database_principal_name,
    database_name,
    schema_name,
    object_name,
    statement
FROM sys.fn_get_audit_file
(
    N'C:\SQLAudit\*.sqlaudit',
    DEFAULT,
    DEFAULT
)
WHERE database_name = N'AdventureWorks2022'
  AND schema_name = N'AuditLab'
  AND object_name = N'ClientAudit'
ORDER BY event_time DESC;
GO
```

![Lecture et filtrage des événements avec T-SQL](captures/09-lecture-audit-avec-tsql.png)

> Dans SQL Server 2022, la permission granulaire `VIEW SERVER SECURITY AUDIT` permet de lire les fichiers d’audit sans accorder systématiquement `CONTROL SERVER`.

## Nettoyage de l’atelier

Le nettoyage suivant supprime uniquement la spécification et les objets de laboratoire. Il conserve `Audit_Atelier_2022` pour l’atelier suivant.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF EXISTS
(
    SELECT 1
    FROM sys.database_audit_specifications
    WHERE name = N'SpecAuditBDD_Atelier'
)
BEGIN
    ALTER DATABASE AUDIT SPECIFICATION [SpecAuditBDD_Atelier]
    WITH (STATE = OFF);

    DROP DATABASE AUDIT SPECIFICATION [SpecAuditBDD_Atelier];
END;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF OBJECT_ID(N'AuditLab.ClientAudit', N'U') IS NOT NULL
    DROP TABLE AuditLab.ClientAudit;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF DATABASE_PRINCIPAL_ID(N'UserAuditLab') IS NOT NULL
    DROP USER UserAuditLab;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
IF SCHEMA_ID(N'AuditLab') IS NOT NULL
    DROP SCHEMA AuditLab;
GO
```

Vérifiez le nettoyage :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.database_audit_specifications
WHERE name = N'SpecAuditBDD_Atelier';

SELECT
    OBJECT_ID(N'AuditLab.ClientAudit') AS TableRestante,
    DATABASE_PRINCIPAL_ID(N'UserAuditLab') AS UserRestant,
    SCHEMA_ID(N'AuditLab') AS SchemaRestant;
GO
```

La première requête ne doit retourner aucune ligne et les trois valeurs suivantes doivent être `NULL`.

<!-- Capture restant à intégrer : captures/10-verification-nettoyage-specification-base.png -->

## Synthèse

| Élément | Rôle dans l’atelier |
|---|---|
| `Audit_Atelier_2022` | Reçoit les événements et écrit les fichiers |
| `SpecAuditBDD_Atelier` | Sélectionne les actions à auditer dans la base |
| `AuditLab.ClientAudit` | Objet surveillé |
| `UserAuditLab` | Principal surveillé |
| `sys.fn_get_audit_file` | Lit et filtre les événements enregistrés |

**Message clé : une spécification de base de données doit cibler les actions, les objets et les principaux réellement nécessaires afin de limiter le volume et de protéger le processus métier.**
