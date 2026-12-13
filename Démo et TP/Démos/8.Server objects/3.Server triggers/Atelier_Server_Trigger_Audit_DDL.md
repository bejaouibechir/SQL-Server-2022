# Atelier - Auditer des événements serveur avec un Server Trigger

## Fiche de l'atelier

| Élément | Description |
|---|---|
| Durée indicative | 25 à 35 minutes |
| Niveau | Initiation |
| Instance | `DESKTOP-463V422\FIRST` |
| Base d'audit | `ServerTrigger_Lab` |
| Déclencheur | `trg_Audit_Database_DDL` |
| Événements suivis | `CREATE_DATABASE` et `DROP_DATABASE` |
| Outils | SQL Server Management Studio et T-SQL |

## Objectif

Cet atelier montre comment créer un déclencheur DDL de niveau serveur qui enregistre la création et la suppression d'une base de données.

## Explication brève

Un Server Trigger réagit à un événement qui concerne l'ensemble de l'instance. Dans cet atelier, il journalise les événements sans les bloquer.

## Précautions

- utilisez uniquement une instance de laboratoire ;
- connectez-vous avec un compte `sysadmin` ou disposant de `CONTROL SERVER` ;
- ne modifiez pas le déclencheur pour ajouter un `ROLLBACK` ;
- l'atelier n'utilise pas de déclencheur `LOGON` afin d'éviter tout blocage des connexions.

## Étape 1 - Préparer la table d'audit

Dans une nouvelle requête SSMS connectée à `FIRST`, exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
IF DB_ID(N'ServerTrigger_Lab') IS NULL
    CREATE DATABASE ServerTrigger_Lab;
GO

-- Place l'exécution dans la base de données indiquée.
USE ServerTrigger_Lab;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
IF OBJECT_ID(N'dbo.AuditServeur', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AuditServeur
    (
        Id            int IDENTITY(1,1) NOT NULL PRIMARY KEY,
        DateCapture   datetime2(0)      NOT NULL
            CONSTRAINT DF_AuditServeur_DateCapture DEFAULT SYSDATETIME(),
        DonneesEvenement xml            NOT NULL
    );
END;
GO

-- Retire les données de test afin de préparer ou nettoyer le scénario.
TRUNCATE TABLE dbo.AuditServeur;
GO
```

### Explication brève

La table conserve la date et le document XML fourni par `EVENTDATA()` lors du déclenchement.

> Capture à intégrer : base et table d'audit visibles dans SSMS.

## Étape 2 - Nettoyer un ancien test éventuel

Exécutez avant de créer le déclencheur :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP TRIGGER IF EXISTS trg_Audit_Database_DDL
ON ALL SERVER;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE IF EXISTS Trigger_Demo_DB;
GO
```

## Étape 3 - Créer le Server Trigger

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée ou contrôle le déclencheur chargé de réagir aux événements ciblés.
CREATE TRIGGER trg_Audit_Database_DDL
ON ALL SERVER
FOR CREATE_DATABASE, DROP_DATABASE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT ServerTrigger_Lab.dbo.AuditServeur
    (
        DonneesEvenement
    )
    VALUES
    (
        EVENTDATA()
    );
END;
GO
```

### Explication brève

Le déclencheur se lance après chaque création ou suppression de base et enregistre les informations de l'événement.

> Capture à intégrer : création réussie du Server Trigger.

## Étape 4 - Afficher le déclencheur dans SSMS

Dans l'Explorateur d'objets :

1. développez **Server Objects** ;
2. développez **Triggers** ;
3. actualisez le dossier ;
4. repérez `trg_Audit_Database_DDL` ;
5. ouvrez ses propriétés sans les modifier.

> Capture à intégrer : déclencheur visible sous Server Objects > Triggers.

## Étape 5 - Générer deux événements

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
CREATE DATABASE Trigger_Demo_DB;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE Trigger_Demo_DB;
GO
```

### Explication brève

La création puis la suppression de la base produisent deux événements capturés par le déclencheur.

## Étape 6 - Consulter les événements enregistrés

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE ServerTrigger_Lab;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    Id,
    DateCapture,
    DonneesEvenement.value(
        '(/EVENT_INSTANCE/EventType)[1]',
        'nvarchar(100)'
    ) AS TypeEvenement,
    DonneesEvenement.value(
        '(/EVENT_INSTANCE/DatabaseName)[1]',
        'sysname'
    ) AS BaseConcernee,
    DonneesEvenement.value(
        '(/EVENT_INSTANCE/LoginName)[1]',
        'sysname'
    ) AS LoginOrigine,
    DonneesEvenement.value(
        '(/EVENT_INSTANCE/TSQLCommand/CommandText)[1]',
        'nvarchar(4000)'
    ) AS Commande
FROM dbo.AuditServeur
ORDER BY Id;
GO
```

### Résultat attendu

Deux lignes sont affichées :

- `CREATE_DATABASE` pour `Trigger_Demo_DB` ;
- `DROP_DATABASE` pour `Trigger_Demo_DB`.

> Capture à intégrer : événements enregistrés dans la table d'audit.

## Étape 7 - Désactiver puis réactiver le déclencheur

Dans SSMS :

1. cliquez avec le bouton droit sur `trg_Audit_Database_DDL` ;
2. sélectionnez **Disable** ;
3. actualisez le dossier ;
4. cliquez de nouveau avec le bouton droit sur le déclencheur ;
5. sélectionnez **Enable**.

Contrôlez son état :

```sql
-- Crée ou contrôle le déclencheur chargé de réagir aux événements ciblés.
SELECT
    name,
    is_disabled,
    create_date,
    modify_date
FROM sys.server_triggers
WHERE name = N'trg_Audit_Database_DDL';
GO
```

### Explication brève

La désactivation conserve le déclencheur, mais empêche son exécution. Après réactivation, `is_disabled` doit valoir `0`.

> Capture à intégrer : options Disable et Enable puis état final.

## Validation de l'atelier

| Contrôle | Résultat attendu | Validé |
|---|---|---|
| Base d'audit | `ServerTrigger_Lab` visible | ☐ |
| Déclencheur | Visible sous Server Objects | ☐ |
| Création de base | Événement enregistré | ☐ |
| Suppression de base | Événement enregistré | ☐ |
| État final | `is_disabled = 0` | ☐ |

## Nettoyage

Le déclencheur doit être supprimé avant la base qui contient sa table d'audit.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP TRIGGER IF EXISTS trg_Audit_Database_DDL
ON ALL SERVER;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE IF EXISTS Trigger_Demo_DB;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE IF EXISTS ServerTrigger_Lab;
GO
```

Contrôlez la suppression :

```sql
-- Crée ou contrôle le déclencheur chargé de réagir aux événements ciblés.
SELECT name
FROM sys.server_triggers
WHERE name = N'trg_Audit_Database_DDL';
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT DB_ID(N'ServerTrigger_Lab') AS id_base_audit;
GO
```

### Résultat attendu

- aucune ligne pour le déclencheur ;
- `id_base_audit` vaut `NULL`.

## Points à retenir

- un Server Trigger peut réagir à un événement DDL de niveau serveur ;
- `EVENTDATA()` fournit les informations de l'événement au format XML ;
- un déclencheur peut auditer ou bloquer une opération ;
- un déclencheur mal conçu peut perturber l'administration de l'instance ;
- les déclencheurs `LOGON` exigent une prudence particulière.

## Définitions

- **DDL — Data Definition Language :** commandes de définition comme `CREATE`, `ALTER` et `DROP`.
- **XML — Extensible Markup Language :** format structuré utilisé ici pour décrire l'événement.
- **T-SQL — Transact-SQL :** langage d'administration et d'interrogation de SQL Server.

## Références

- Microsoft Learn, [DDL Triggers](https://learn.microsoft.com/en-us/sql/relational-databases/triggers/ddl-triggers)
- Microsoft Learn, [CREATE TRIGGER](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-trigger-transact-sql)
- Microsoft Learn, [Logon Triggers](https://learn.microsoft.com/en-us/sql/relational-databases/triggers/logon-triggers)
