# Atelier - Réplication transactionnelle sur une seule instance

## Fiche de l'atelier

| Élément | Valeur |
|---|---|
| Durée indicative | 40 à 50 minutes |
| Niveau | Initiation |
| Instance | `DESKTOP-463V422\FIRST` |
| Publisher | `DESKTOP-463V422\FIRST` |
| Distributor | `DESKTOP-463V422\FIRST` |
| Subscriber | `DESKTOP-463V422\FIRST` |
| Base source | `Replication_Source` |
| Base abonnée | `Replication_Abonne` |
| Publication | `Publication_Produits` |
| Type | Réplication transactionnelle |
| Outil principal | SQL Server Management Studio |

## Objectif

Configurer une réplication transactionnelle entre deux bases différentes hébergées sur la même instance SQL Server.

```text
Replication_Source
        │
        ▼
Publication_Produits
        │
        ▼
Replication_Abonne
```

## Explication brève

Une seule instance peut être Publisher, Distributor et Subscriber. Les bases source et destination doivent cependant être différentes.

## Prérequis

- utiliser l'édition Developer de SQL Server 2022 ;
- se connecter avec un compte membre du rôle serveur `sysadmin` ;
- démarrer le service **SQL Server Agent** de l'instance `FIRST` ;
- utiliser le vrai nom de l'instance : `DESKTOP-463V422\FIRST` ;
- réaliser la manipulation uniquement sur l'instance de laboratoire.

> La réplication ne doit pas être configurée avec SQL Server Express comme Publisher.

## Étape 1 - Vérifier l'instance et SQL Server Agent

Connectez SSMS à :

```text
DESKTOP-463V422\FIRST
```

Exécutez :

```sql
-- Vérifie l'identité, la version ou les propriétés de l'instance SQL Server.
SELECT
    @@SERVERNAME AS nom_replication,
    CAST(SERVERPROPERTY(N'ServerName') AS sysname) AS nom_instance,
    CAST(SERVERPROPERTY(N'Edition') AS nvarchar(128)) AS edition;
GO
```

### Résultat attendu

Les deux premières colonnes doivent afficher `DESKTOP-463V422\FIRST`.

Dans l'Explorateur d'objets, vérifiez ensuite que **SQL Server Agent** est démarré.

> Si les deux noms sont différents, arrêtez l'atelier avant de configurer la réplication.

> Capture à intégrer : vrai nom de l'instance et SQL Server Agent démarré.

## Étape 2 - Préparer la base source

Exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
IF DB_ID(N'Replication_Source') IS NULL
    CREATE DATABASE Replication_Source;
GO

-- Place l'exécution dans la base de données indiquée.
USE Replication_Source;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP TABLE IF EXISTS dbo.Produits;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE dbo.Produits
(
    ProduitId int           NOT NULL PRIMARY KEY,
    Libelle   nvarchar(100) NOT NULL,
    Prix      decimal(10,2) NOT NULL
);
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT dbo.Produits (ProduitId, Libelle, Prix)
VALUES
    (1, N'Clavier', 35.00),
    (2, N'Souris', 20.00),
    (3, N'Écran', 210.00);
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT *
FROM dbo.Produits
ORDER BY ProduitId;
GO
```

### Explication brève

La clé primaire permet à la réplication transactionnelle d'identifier chaque ligne.

> Capture à intégrer : table source contenant les trois produits.

## Étape 3 - Configurer le Distributor local dans SSMS

Dans l'Explorateur d'objets :

1. cliquez avec le bouton droit sur **Replication** ;
2. sélectionnez **Configure Distribution** ;
3. choisissez **l'instance agira comme son propre Distributor** ;
4. conservez le dossier d'instantanés proposé par l'assistant ;
5. conservez le nom `distribution` pour la base de distribution ;
6. terminez l'assistant et vérifiez que toutes les actions réussissent.

### Explication brève

Le Distributor stocke les métadonnées, l'historique et les transactions en attente de distribution.

> Pour ce laboratoire local, le dossier proposé par l'assistant suffit. En production, utilisez un partage réseau sécurisé avec des comptes dédiés.

> Capture à intégrer : page de choix du Distributor puis résultat final réussi.

## Étape 4 - Créer la publication transactionnelle

Dans SSMS :

1. développez **Replication** ;
2. cliquez avec le bouton droit sur **Local Publications** ;
3. sélectionnez **New Publication** ;
4. choisissez la base `Replication_Source` ;
5. sélectionnez **Transactional publication** ;
6. cochez la table `dbo.Produits` dans la page **Articles** ;
7. ne définissez aucun filtre ;
8. demandez la création immédiate de l'instantané ;
9. ouvrez **Agent Security**.

Pour ce laboratoire sur une seule machine, utilisez le compte du service SQL Server Agent. Pour un environnement réel, utilisez des comptes Windows dédiés avec les droits minimaux.

Nommez la publication :

```text
Publication_Produits
```

Terminez l'assistant.

### Résultat attendu

La publication apparaît sous :

```text
Replication
  Local Publications
    Publication_Produits
```

> Capture à intégrer : sélection de l'article puis publication visible dans SSMS.

## Étape 5 - Vérifier la création de l'instantané

1. cliquez avec le bouton droit sur `Publication_Produits` ;
2. sélectionnez **View Snapshot Agent Status** ;
3. cliquez sur **Start** si l'agent n'a pas encore été exécuté ;
4. attendez le message indiquant que l'instantané a été généré.

### Explication brève

L'instantané initialise la base abonnée avec la structure et les données de départ.

> Capture à intégrer : état réussi du Snapshot Agent.

## Étape 6 - Créer un abonnement local

Dans SSMS :

1. cliquez avec le bouton droit sur `Publication_Produits` ;
2. sélectionnez **New Subscriptions** ;
3. vérifiez que `Publication_Produits` est sélectionnée ;
4. choisissez **Run all agents at the Distributor** ;
5. sélectionnez comme Subscriber la même instance `DESKTOP-463V422\FIRST` ;
6. cliquez sur **New Database** ;
7. créez la base `Replication_Abonne` ;
8. configurez la sécurité de l'agent avec le compte SQL Server Agent pour ce laboratoire ;
9. choisissez une exécution continue ;
10. sélectionnez **Initialize Immediately** ;
11. terminez l'assistant.

### Explication brève

Il s'agit d'un abonnement **Push** : l'agent s'exécute au niveau du Distributor et envoie les données vers la base abonnée.

> Capture à intégrer : même instance sélectionnée comme Subscriber et base `Replication_Abonne`.

## Étape 7 - Vérifier l'initialisation

Attendez la fin de la synchronisation, puis exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE Replication_Abonne;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT *
FROM dbo.Produits
ORDER BY ProduitId;
GO
```

### Résultat attendu

Les trois produits de la base source apparaissent dans la base abonnée.

> Ne modifiez pas directement les données de la base abonnée dans cet atelier.

> Capture à intégrer : table répliquée et trois lignes dans `Replication_Abonne`.

## Étape 8 - Tester la réplication des modifications

Dans la base source, exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE Replication_Source;
GO

-- Génère plusieurs modifications afin d'observer leur traitement par SQL Server.
INSERT dbo.Produits (ProduitId, Libelle, Prix)
VALUES (4, N'Casque', 65.00);

UPDATE dbo.Produits
SET Prix = 22.50
WHERE ProduitId = 2;

DELETE dbo.Produits
WHERE ProduitId = 1;
GO
```

Après quelques secondes, contrôlez la base abonnée :

```sql
-- Place l'exécution dans la base de données indiquée.
USE Replication_Abonne;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT *
FROM dbo.Produits
ORDER BY ProduitId;
GO
```

### Résultat attendu

- le produit `Casque` apparaît ;
- le prix de `Souris` vaut `22.50` ;
- le produit `Clavier` n'apparaît plus.

### Interprétation brève

Les opérations `INSERT`, `UPDATE` et `DELETE` effectuées sur le Publisher ont été transmises au Subscriber.

> Capture à intégrer : résultat obtenu dans la base abonnée.

## Étape 9 - Superviser la réplication

### État de la synchronisation

1. développez `Publication_Produits` ;
2. cliquez avec le bouton droit sur l'abonnement ;
3. sélectionnez **View Synchronization Status**.

### Replication Monitor

1. cliquez avec le bouton droit sur **Replication** ;
2. sélectionnez **Launch Replication Monitor** ;
3. vérifiez l'état du Publisher, de la publication et de l'abonnement.

### Explication brève

La supervision permet de détecter un agent arrêté, une erreur ou un retard de distribution.

> Capture à intégrer : synchronisation réussie ou Replication Monitor sans erreur.

## Validation de l'atelier

| Contrôle | Résultat attendu | Validé |
|---|---|---|
| SQL Server Agent | Démarré | ☐ |
| Distributor | Local et opérationnel | ☐ |
| Publication | `Publication_Produits` visible | ☐ |
| Instantané | Généré sans erreur | ☐ |
| Abonnement | `Replication_Abonne` initialisée | ☐ |
| Modifications | Insert, update et delete transmis | ☐ |
| Supervision | Synchronisation sans erreur | ☐ |

## Diagnostic rapide

| Symptôme | Cause probable | Action |
|---|---|---|
| SQL Server Agent absent ou arrêté | Service non démarré | Démarrer SQL Server Agent |
| Erreur sur le Publisher | Connexion par alias ou nom incorrect | Utiliser `DESKTOP-463V422\FIRST` et vérifier `@@SERVERNAME` |
| Snapshot Agent en erreur | Dossier inaccessible | Vérifier le chemin et les droits du compte de l'agent |
| Table non proposée comme article | Clé primaire absente | Ajouter une clé primaire |
| Abonné non initialisé | Instantané non généré ou non appliqué | Relancer le Snapshot Agent puis la synchronisation |
| Données non reçues | Distribution Agent arrêté | Ouvrir **View Synchronization Status** et le redémarrer |

## Nettoyage

### 1. Supprimer l'abonnement

Dans SSMS :

1. développez `Publication_Produits` ;
2. cliquez avec le bouton droit sur l'abonnement vers `Replication_Abonne` ;
3. sélectionnez **Delete** et confirmez.

### 2. Supprimer la publication

1. cliquez avec le bouton droit sur `Publication_Produits` ;
2. sélectionnez **Delete** et confirmez ;
3. actualisez **Local Publications**.

### 3. Désactiver la publication de la base et supprimer les bases de test

Après la suppression de l'abonnement et de la publication, exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Exécute la procédure système ou applicative nécessaire à cette étape.
EXEC sys.sp_replicationdboption
    @dbname  = N'Replication_Source',
    @optname = N'publish',
    @value   = N'false';
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE IF EXISTS Replication_Abonne;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE IF EXISTS Replication_Source;
GO
```

### 4. Conserver ou supprimer le Distributor

Conservez le Distributor si d'autres ateliers de réplication sont prévus.

Pour une instance exclusivement utilisée par ce laboratoire, vous pouvez cliquer avec le bouton droit sur **Replication**, puis utiliser **Disable Publishing and Distribution**.

> Ne désactivez jamais la distribution avant d'avoir vérifié qu'aucune autre publication ne l'utilise.

## Points à retenir

- Publisher, Distributor et Subscriber peuvent partager la même instance ;
- les bases source et abonnée restent différentes ;
- l'instantané fournit l'état initial ;
- la réplication transactionnelle transmet ensuite les modifications ;
- SQL Server Agent exécute les agents de réplication ;
- la supervision fait partie de l'administration de la réplication.

## Définitions

- **SSMS — SQL Server Management Studio :** interface graphique d'administration de SQL Server.
- **Publisher — Serveur de publication :** instance qui fournit les données.
- **Distributor — Distributeur :** instance qui stocke et distribue les modifications.
- **Subscriber — Abonné :** instance qui reçoit les données.
- **Push subscription — Abonnement poussé :** abonnement dont l'agent s'exécute au niveau du Distributor.
- **T-SQL — Transact-SQL :** langage d'administration et d'interrogation de SQL Server.

## Références

- Microsoft Learn, [Replication tutorials](https://learn.microsoft.com/en-us/sql/relational-databases/replication/replication-tutorials)
- Microsoft Learn, [Configure Publishing and Distribution](https://learn.microsoft.com/en-us/sql/relational-databases/replication/configure-publishing-and-distribution)
- Microsoft Learn, [Configure Transactional Replication](https://learn.microsoft.com/en-us/sql/relational-databases/replication/tutorial-replicating-data-between-continuously-connected-servers)
