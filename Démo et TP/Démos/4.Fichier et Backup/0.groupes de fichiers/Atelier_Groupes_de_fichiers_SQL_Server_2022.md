# Atelier — Gérer les fichiers et groupes de fichiers avec SSMS

> **État :** version de travail validée jusqu'au contrôle du placement de la table. Le nettoyage final et sa capture restent à réaliser.

## Contexte

Une base SQL Server contient au minimum un fichier principal de données `.mdf` et un fichier journal `.ldf`. Des fichiers secondaires `.ndf` peuvent être regroupés dans des groupes de fichiers définis par l'utilisateur afin d'organiser le placement des objets et de faciliter certaines opérations d'administration, de sauvegarde et de restauration.

Dans cet atelier, SSMS est privilégié pour créer et configurer la base, ses fichiers et ses groupes de fichiers. La création de la table et les contrôles sont réalisés en T-SQL.

## Objectifs

- Distinguer fichier physique, fichier logique et groupe de fichiers.
- Créer un groupe de fichiers avec SSMS.
- Ajouter un fichier secondaire `.ndf` à ce groupe.
- Configurer des tailles et croissances maîtrisées.
- Placer une table dans un groupe de fichiers.
- Définir un groupe de fichiers par défaut.
- Contrôler la configuration avec les vues système.
- Nettoyer complètement l'environnement de laboratoire.

## Environnement

| Élément | Valeur |
|---|---|
| Instance | `DESKTOP-463V422\FIRST` |
| Version cible | SQL Server 2022 |
| Base | `FilegroupsLabDB` |
| Groupe principal | `PRIMARY` |
| Groupe utilisateur | `FG_Application` |
| Fichier principal | `FilegroupsLabDB.mdf` |
| Fichier secondaire | `FilegroupsLabDB_Application1.ndf` |
| Journal | `FilegroupsLabDB_log.ldf` |
| Table de démonstration | `[Lab].[Commande]` |

## Prérequis et permissions

- SQL Server Management Studio.
- Accès à l'instance `DESKTOP-463V422\FIRST`.
- Pour ce laboratoire, utiliser un compte membre du rôle serveur `sysadmin`.
- Les fichiers sont placés dans le répertoire par défaut de l'instance. Aucun dossier Windows supplémentaire n'est créé.

---

## 1. Créer la base avec SSMS

1. Dans l'Explorateur d'objets, cliquer avec le bouton droit sur **Databases**.
2. Sélectionner **New Database…**.
3. Saisir `FilegroupsLabDB` dans **Database name**.
4. Ne pas cliquer immédiatement sur **OK**.

## 2. Ajouter le groupe de fichiers

1. Ouvrir la page **Filegroups**.
2. Dans la section **Rows**, cliquer sur **Add Filegroup**.
3. Saisir `FG_Application`.
4. Laisser `PRIMARY` comme groupe par défaut à cette étape.
5. Ne pas sélectionner **Read-only**.

![Création du groupe FG_Application](captures/01_creation_filegroup.png)

### Résultat attendu

Deux groupes apparaissent : `PRIMARY` et `FG_Application`. Le nouveau groupe ne contient encore aucun fichier.

## 3. Configurer les fichiers

Ouvrir la page **Files**, puis configurer les fichiers comme suit.

### Fichier principal

| Propriété | Valeur |
|---|---|
| Type | `ROWS Data` |
| Groupe | `PRIMARY` |
| Taille initiale | `64 MB` |
| Croissance | `64 MB` |
| Taille maximale | `1024 MB` |

### Journal

| Propriété | Valeur |
|---|---|
| Type | `LOG` |
| Groupe | Non applicable |
| Taille initiale | `64 MB` |
| Croissance | `64 MB` |
| Taille maximale | `512 MB` |

### Fichier secondaire

1. Cliquer sur **Add**.
2. Saisir le nom logique `FilegroupsLabDB_Application`.
3. Sélectionner le type `ROWS Data`.
4. Sélectionner le groupe `FG_Application`.
5. Saisir une taille initiale de `64 MB`.
6. Définir une croissance fixe de `64 MB` et une taille maximale de `1024 MB`.
7. Conserver le chemin par défaut proposé par l'instance.

![Configuration finale des trois fichiers](captures/02_configuration_fichiers.png)

> Une croissance fixe en mégaoctets est préférable à une croissance en pourcentage. L'autogrowth constitue un mécanisme de secours et ne remplace pas le dimensionnement de la base.

Cliquer sur **OK** pour créer la base, puis actualiser le dossier **Databases**.

## 4. Créer le schéma et la table en T-SQL

Ouvrir une nouvelle fenêtre de requête et exécuter le bloc suivant :

```sql
-- Place l'exécution dans la base de données indiquée.
USE [FilegroupsLabDB];
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
IF SCHEMA_ID(N'Lab') IS NULL
    EXEC(N'CREATE SCHEMA [Lab] AUTHORIZATION [dbo];');
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
IF OBJECT_ID(N'[Lab].[Commande]', N'U') IS NOT NULL
    THROW 51000, N'La table [Lab].[Commande] existe déjà.', 1;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE [Lab].[Commande]
(
    CommandeId  int IDENTITY(1,1) NOT NULL,
    Reference   nvarchar(50) NOT NULL,
    Montant     decimal(12,2) NOT NULL,
    DateCreation datetime2(0) NOT NULL,

    CONSTRAINT [PK_Lab_Commande]
        PRIMARY KEY CLUSTERED (CommandeId)
) ON [FG_Application];
GO

-- Insère les données de test nécessaires à la démonstration.
INSERT INTO [Lab].[Commande] (Reference, Montant, DateCreation)
VALUES
    (N'CMD-2022-001', 125.00, SYSDATETIME()),
    (N'CMD-2022-002', 480.00, SYSDATETIME()),
    (N'CMD-2022-003', 79.00,  SYSDATETIME());
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT CommandeId, Reference, Montant, DateCreation
FROM [Lab].[Commande]
ORDER BY CommandeId;
GO
```

### Résultat attendu

- Le schéma est `Lab`.
- Le nom de la table est `Commande`.
- La clé primaire cluster est `PK_Lab_Commande`.
- La table est placée dans `FG_Application` grâce à la clause `ON [FG_Application]`.

La propriété de stockage peut également être observée dans SSMS :

![Affectation de la table à FG_Application](captures/03_affectation_table_filegroup.png)

> Le schéma et le nom sont deux propriétés différentes. L'objet correct est `[Lab].[Commande]`, et non `[dbo].[Lab.Commande]`.

## 5. Contrôler les fichiers et leurs groupes

Exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE [FilegroupsLabDB];
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    df.file_id AS IdFichier,
    df.name AS NomLogique,
    df.type_desc AS TypeFichier,
    COALESCE(fg.name, N'Aucun groupe') AS GroupeFichiers,
    df.physical_name AS CheminPhysique,
    CONVERT(decimal(12,2), df.size * 8.0 / 1024) AS TailleMo,
    CASE
        WHEN df.is_percent_growth = 1
            THEN CONCAT(df.growth, N' %')
        ELSE CONCAT(df.growth * 8 / 1024, N' Mo')
    END AS Croissance
FROM sys.database_files AS df
LEFT JOIN sys.filegroups AS fg
    ON fg.data_space_id = df.data_space_id
ORDER BY df.file_id;
GO
```

![Contrôle des fichiers avec sys.database_files](captures/04_controle_fichiers.png)

### Résultat attendu

- Le fichier principal appartient à `PRIMARY`.
- Le fichier `.ndf` appartient à `FG_Application`.
- Le journal apparaît avec `Aucun groupe`.
- Les trois fichiers utilisent une croissance fixe de `64 Mo`.

## 6. Définir le groupe par défaut

1. Cliquer avec le bouton droit sur `FilegroupsLabDB`.
2. Sélectionner **Properties**.
3. Ouvrir **Filegroups**.
4. Cocher **Default** pour `FG_Application`.
5. Vérifier que `PRIMARY` n'est plus sélectionné comme groupe par défaut.
6. Cliquer sur **OK**.

![FG_Application défini comme groupe par défaut](captures/05_filegroup_par_defaut.png)

Contrôler le réglage :

```sql
-- Place l'exécution dans la base de données indiquée.
USE [FilegroupsLabDB];
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name AS GroupeFichiers,
    is_default AS GroupeParDefaut,
    is_read_only AS LectureSeule
FROM sys.filegroups
ORDER BY data_space_id;
GO
```

Le résultat attendu est `is_default = 1` pour `FG_Application`.

> Changer le groupe par défaut ne déplace pas les objets existants. Ce réglage concerne les futurs objets créés sans clause de placement explicite.

## 7. Vérifier le placement de la table

Exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE [FilegroupsLabDB];
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    s.name AS SchemaObjet,
    o.name AS Objet,
    i.name AS IndexObjet,
    i.type_desc AS TypeIndex,
    fg.name AS GroupeFichiers
FROM sys.objects AS o
JOIN sys.schemas AS s
    ON s.schema_id = o.schema_id
JOIN sys.indexes AS i
    ON i.object_id = o.object_id
JOIN sys.filegroups AS fg
    ON fg.data_space_id = i.data_space_id
WHERE
    s.name = N'Lab'
    AND o.name = N'Commande'
    AND i.index_id IN (0, 1);
GO
```

![Contrôle du placement de Lab.Commande](captures/06_controle_placement_table.png)

### Résultat attendu

La requête retourne une ligne indiquant :

| Schéma | Objet | Index | Type | Groupe |
|---|---|---|---|---|
| `Lab` | `Commande` | `PK_Lab_Commande` | `CLUSTERED` | `FG_Application` |

## 8. Limites et bonnes pratiques

- Un groupe de fichiers est un conteneur logique, pas un disque physique.
- Les fichiers journaux `.ldf` n'appartiennent à aucun groupe de fichiers.
- Plusieurs fichiers placés sur le même volume n'améliorent pas automatiquement les performances.
- Les fichiers doivent être dimensionnés avant la mise en production.
- L'autogrowth doit utiliser une valeur fixe adaptée à la charge.
- Le changement du groupe par défaut ne déplace pas les objets existants.
- Les fichiers de base doivent rester accessibles uniquement au service SQL Server et aux administrateurs autorisés.

## 9. À retenir

- `PRIMARY` contient le fichier principal et les métadonnées système.
- Un groupe défini par l'utilisateur peut contenir un ou plusieurs fichiers `.ndf`.
- La clause `ON [FG_Application]` place explicitement une table ou un index.
- Le groupe marqué `DEFAULT` reçoit les futurs objets sans placement explicite.
- `sys.database_files`, `sys.filegroups` et `sys.indexes` permettent de contrôler la configuration.

## 10. Nettoyage final avec SSMS

À effectuer uniquement après toutes les vérifications et captures :

1. Fermer les fenêtres et concepteurs qui utilisent `FilegroupsLabDB`.
2. Dans l'Explorateur d'objets, cliquer avec le bouton droit sur `FilegroupsLabDB`.
3. Sélectionner **Delete**.
4. Cocher **Close existing connections**.
5. Vérifier que l'objet ciblé est bien `FilegroupsLabDB`.
6. Cliquer sur **OK**.
7. Actualiser le dossier **Databases**.

### Contrôle final attendu

- `FilegroupsLabDB` n'apparaît plus dans l'Explorateur d'objets.
- Les fichiers créés pour la base ont été supprimés par SQL Server.
- Les autres bases et fichiers de l'instance sont inchangés.

> **Capture à ajouter — Nettoyage terminé :** dossier **Databases** actualisé sans `FilegroupsLabDB`.

## Références Microsoft Learn

- [Fichiers et groupes de fichiers](https://learn.microsoft.com/fr-fr/sql/relational-databases/databases/database-files-and-filegroups?view=sql-server-ver16)
- [Ajouter des fichiers de données ou journaux](https://learn.microsoft.com/fr-fr/sql/relational-databases/databases/add-data-or-log-files-to-a-database?view=sql-server-ver16)
- [Options des fichiers et groupes de fichiers](https://learn.microsoft.com/fr-fr/sql/t-sql/statements/alter-database-transact-sql-file-and-filegroup-options?view=sql-server-ver16)
- [Initialisation instantanée des fichiers](https://learn.microsoft.com/fr-fr/sql/relational-databases/databases/database-instant-file-initialization?view=sql-server-ver16)
