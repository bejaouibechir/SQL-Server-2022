# Atelier - Créer et administrer un Endpoint dans SQL Server 2022

## Fiche de l'atelier

| Élément | Description |
|---|---|
| Durée indicative | 20 à 30 minutes |
| Niveau | Initiation |
| Instance | `DESKTOP-463V422\FIRST` |
| Endpoint de démonstration | `Endpoint_Demo` |
| Port proposé | `5023` |
| Outils | SQL Server Management Studio et T-SQL |

## Objectif

Cet atelier montre comment examiner les endpoints d'une instance, créer un endpoint TCP de démonstration, modifier son état puis le supprimer.

## Explication brève

Un endpoint est un point de communication de SQL Server. Il associe un protocole, un port, un type d'utilisation et un état.

## Précautions

- utilisez uniquement une instance de laboratoire ;
- connectez-vous avec un compte `sysadmin` ou disposant de `CONTROL SERVER` ;
- ne créez pas l'endpoint si un endpoint `DATABASE_MIRRORING` existe déjà ;
- cet atelier ne configure ni Always On ni Database Mirroring ;
- aucune règle de pare-feu n'est créée.

## Étape 1 - Examiner les endpoints existants

Dans une nouvelle requête SSMS, exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
SELECT
    name,
    protocol_desc,
    type_desc,
    state_desc
FROM sys.endpoints
ORDER BY type_desc, name;
GO
```

### Explication brève

La vue `sys.endpoints` présente les points de communication connus par l'instance et leur état actuel.

> Capture à intégrer : liste initiale des endpoints.

## Étape 2 - Vérifier les conditions de création

Exécutez :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    state_desc,
    role_desc
FROM sys.database_mirroring_endpoints;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    port
FROM sys.tcp_endpoints
WHERE port = 5023;
GO
```

### Résultat attendu

Les deux requêtes ne retournent aucune ligne.

> Si un endpoint de mirroring existe déjà ou si le port `5023` est utilisé, arrêtez l'atelier et demandez au formateur de choisir une autre instance ou un autre scénario.

## Étape 3 - Créer l'endpoint de démonstration

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
CREATE ENDPOINT Endpoint_Demo
    STATE = STARTED
    AS TCP
    (
        LISTENER_PORT = 5023,
        LISTENER_IP = ALL
    )
    FOR DATABASE_MIRRORING
    (
        AUTHENTICATION = WINDOWS NEGOTIATE,
        ENCRYPTION = REQUIRED ALGORITHM AES,
        ROLE = ALL
    );
GO
```

### Explication brève

L'endpoint écoute sur le port TCP `5023`, utilise l'authentification Windows et exige un chiffrement AES.

> Capture à intégrer : message de création réussie.

## Étape 4 - Afficher l'endpoint dans SSMS

Dans l'Explorateur d'objets :

1. développez **Server Objects** ;
2. développez **Endpoints** ;
3. actualisez le dossier ;
4. repérez `Endpoint_Demo` ;
5. ouvrez ses propriétés sans les modifier.

> Capture à intégrer : endpoint visible dans SSMS et fenêtre de propriétés.

## Étape 5 - Vérifier la configuration

Exécutez :

```sql
-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
SELECT
    e.name,
    e.type_desc,
    e.state_desc,
    t.port,
    d.role_desc,
    d.connection_auth_desc,
    d.encryption_algorithm_desc
FROM sys.endpoints AS e
JOIN sys.tcp_endpoints AS t
    ON t.endpoint_id = e.endpoint_id
JOIN sys.database_mirroring_endpoints AS d
    ON d.endpoint_id = e.endpoint_id
WHERE e.name = N'Endpoint_Demo';
GO
```

### Résultat attendu

| Propriété | Valeur attendue |
|---|---|
| Name | `Endpoint_Demo` |
| Type | `DATABASE_MIRRORING` |
| State | `STARTED` |
| Port | `5023` |
| Role | `ALL` |
| Authentication | Windows Negotiate |
| Encryption | AES |

> Capture à intégrer : résultat de la vérification.

## Étape 6 - Arrêter puis redémarrer l'endpoint

Arrêtez l'endpoint :

```sql
-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
ALTER ENDPOINT Endpoint_Demo
STATE = STOPPED;
GO

-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
SELECT name, state_desc
FROM sys.endpoints
WHERE name = N'Endpoint_Demo';
GO
```

Redémarrez-le :

```sql
-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
ALTER ENDPOINT Endpoint_Demo
STATE = STARTED;
GO

-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
SELECT name, state_desc
FROM sys.endpoints
WHERE name = N'Endpoint_Demo';
GO
```

### Explication brève

L'état `STOPPED` conserve la définition, mais empêche l'endpoint de traiter des connexions. L'état `STARTED` le remet en écoute.

> Capture à intégrer : états `STOPPED` puis `STARTED`.

## Validation de l'atelier

| Contrôle | Résultat attendu | Validé |
|---|---|---|
| Port | `5023` disponible | ☐ |
| Endpoint | `Endpoint_Demo` visible | ☐ |
| Type | `DATABASE_MIRRORING` | ☐ |
| Chiffrement | AES | ☐ |
| Arrêt | État `STOPPED` observé | ☐ |
| Redémarrage | État `STARTED` observé | ☐ |

## Nettoyage

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
ALTER ENDPOINT Endpoint_Demo
STATE = STOPPED;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP ENDPOINT Endpoint_Demo;
GO
```

Contrôlez la suppression :

```sql
-- Crée, modifie ou vérifie l'endpoint de communication SQL Server.
SELECT name
FROM sys.endpoints
WHERE name = N'Endpoint_Demo';
GO
```

### Résultat attendu

La dernière requête ne retourne aucune ligne.

## Points à retenir

- un endpoint représente un point de communication de l'instance ;
- un port TCP ne peut être utilisé que par un seul endpoint sur la machine ;
- un endpoint possède un type et un état ;
- SQL Server autorise un seul endpoint `DATABASE_MIRRORING` par instance ;
- la création d'un endpoint ne configure pas automatiquement le pare-feu.

## Définitions

- **TCP — Transmission Control Protocol :** protocole réseau utilisé pour transporter les communications.
- **AES — Advanced Encryption Standard :** algorithme de chiffrement utilisé pour protéger les échanges.
- **T-SQL — Transact-SQL :** langage d'administration et d'interrogation de SQL Server.

## Références

- Microsoft Learn, [Créer un endpoint de Database Mirroring](https://learn.microsoft.com/en-us/sql/database-engine/database-mirroring/create-a-database-mirroring-endpoint-for-windows-authentication-transact-sql)
- Microsoft Learn, [CREATE ENDPOINT](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-endpoint-transact-sql)
- Microsoft Learn, [Vue sys.endpoints](https://learn.microsoft.com/en-us/sql/relational-databases/system-catalog-views/sys-endpoints-transact-sql)
