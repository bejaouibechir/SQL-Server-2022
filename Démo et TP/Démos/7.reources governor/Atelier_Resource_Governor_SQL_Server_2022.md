# Atelier - Configurer Resource Governor avec SSMS dans SQL Server 2022

## Fiche de l'atelier

| Élément | Description |
|---|---|
| Durée indicative | 45 à 60 minutes |
| Niveau | Initiation |
| Instance SQL Server | `DESKTOP-463V422\FIRST` |
| Base de démonstration | `RG_Atelier` |
| Outils | SQL Server 2022 et SQL Server Management Studio |
| Édition requise | Developer, Evaluation ou Enterprise |

## Positionnement

Resource Governor permet de contrôler les ressources utilisées par différentes catégories de connexions. Il repose sur trois éléments :

1. un **pool de ressources** définit les ressources disponibles ;
2. un **groupe de charge** contient les sessions soumises aux mêmes règles ;
3. une **fonction de classification** affecte chaque nouvelle connexion à un groupe.

Dans cet atelier, la configuration du pool, du groupe et de l'activation est réalisée principalement avec **SQL Server Management Studio**. Un script T-SQL court reste nécessaire pour créer la fonction de classification et produire la charge de test.

## Cas pratique

Une application de reporting exécute des requêtes coûteuses sur le même serveur que les autres applications. Nous allons :

- créer un pool réservé au reporting ;
- limiter sa part moyenne du processeur en période de concurrence ;
- limiter le parallélisme de ses requêtes ;
- reconnaître l'application grâce au nom transmis lors de la connexion ;
- vérifier que les autres connexions restent dans le groupe `default`.

## Objectifs

À la fin de l'atelier, vous saurez :

- localiser Resource Governor dans SSMS ;
- créer un pool de ressources avec l'interface graphique ;
- créer un groupe de charge dans ce pool ;
- créer et sélectionner une fonction de classification ;
- activer Resource Governor ;
- tester la classification d'une nouvelle connexion ;
- consulter les statistiques du groupe ;
- nettoyer la configuration du laboratoire.

## Architecture utilisée

```text
Nouvelle connexion
        |
        v
Fonction dbo.fn_RG_Classifier
        |
        +-- application RG_Reporting
        |          |
        |          v
        |   RG_Groupe_Reporting
        |          |
        |          v
        |    RG_Pool_Reporting
        |
        +-- autre application --> groupe default --> pool default
```

## Vocabulaire

| Terme | Définition brève |
|---|---|
| SSMS | SQL Server Management Studio, interface d'administration de SQL Server |
| Pool de ressources | Ensemble de ressources attribuées à une catégorie de charge |
| Groupe de charge | Ensemble de sessions auxquelles les mêmes règles sont appliquées |
| Fonction de classification | Fonction qui choisit le groupe d'une nouvelle connexion |
| CPU | Central Processing Unit, processeur utilisé pour exécuter les requêtes |
| MAX_DOP | Maximum Degree of Parallelism, nombre maximal de processeurs utilisés par une requête parallèle |
| DMV | Dynamic Management View, vue système exposant l'état courant de SQL Server |
| DAC | Dedicated Administrator Connection, connexion réservée aux interventions d'urgence |

## Prérequis et précautions

- Utilisez une instance de laboratoire.
- Connectez-vous avec un compte membre du rôle serveur `sysadmin` ou disposant de `CONTROL SERVER`.
- Utilisez le vrai nom de l'instance : `DESKTOP-463V422\FIRST`.
- Resource Governor est disponible dans SQL Server 2022 Enterprise. Les éditions Developer et Evaluation disposent des fonctionnalités Enterprise pour les tests.
- Gardez la connexion d'administration actuelle ouverte pendant la configuration.
- La classification s'applique uniquement aux nouvelles connexions.
- Une fonction de classification doit rester courte pour ne pas ralentir l'ouverture des connexions.

> En cas de problème provoqué par la fonction de classification, utilisez la DAC avec `ADMIN:DESKTOP-463V422\FIRST`, puis désactivez Resource Governor.

---

# Partie 1 - Vérifier l'environnement

## Étape 1 - Vérifier l'édition de SQL Server

Dans SSMS, ouvrez une nouvelle requête et exécutez :

```sql
-- Vérifie l'identité, la version ou les propriétés de l'instance SQL Server.
SELECT
    @@SERVERNAME AS nom_instance,
    SERVERPROPERTY(N'Edition') AS edition,
    SERVERPROPERTY(N'ProductVersion') AS version_sql_server;
GO
```

### Résultat attendu

- le nom de l'instance correspond au serveur de laboratoire ;
- l'édition est Developer, Evaluation ou Enterprise ;
- la version principale est `16` pour SQL Server 2022.

![Vérification de l'instance, de l'édition et de la version](assets/01_verification_edition.png)

## Étape 2 - Vérifier l'état initial dans SSMS

1. Dans l'Explorateur d'objets, développez l'instance.
2. Développez **Management**.
3. Repérez **Resource Governor**.
4. Développez ce nœud.

Au départ, vous devez principalement retrouver :

```text
Resource Governor
  Resource Pools
    internal
    default
```

Si des pools personnalisés sont déjà présents, ne poursuivez pas sans vérifier leur utilité avec le formateur.

![Pools système de Resource Governor](assets/02_resource_governor_initial.png)

## Étape 3 - Ouvrir les propriétés

1. Cliquez avec le bouton droit sur **Resource Governor**.
2. Sélectionnez **Properties**.

La fenêtre contient notamment :

- la case **Enable Resource Governor** ;
- la liste **Classifier function name** ;
- la grille **Resource pools** ;
- la grille **Workload groups for resource pool**.

![Propriétés initiales de Resource Governor](assets/03_proprietes_initiales.png)

---

# Partie 2 - Configurer le pool et le groupe avec SSMS

## Étape 4 - Activer la modification graphique

Dans la fenêtre **Resource Governor Properties** :

1. cochez **Enable Resource Governor** ;
2. ne sélectionnez pas encore de fonction de classification ;
3. restez dans cette fenêtre pour créer le pool.

> À ce stade, ne cliquez pas encore sur **OK**.

## Étape 5 - Créer le pool de reporting

Dans la grille **Resource pools** :

1. repérez la ligne vide marquée par un astérisque `*` ;
2. saisissez les valeurs suivantes.

| Propriété SSMS | Valeur |
|---|---:|
| Name | `RG_Pool_Reporting` |
| Minimum CPU % | `0` |
| Maximum CPU % | `30` |
| Minimum Memory % | `0` |
| Maximum Memory % | `100` |

Conservez les autres valeurs proposées par défaut.

### Explication brève

Le pool ne réserve pas de CPU au reporting et limite sa bande passante moyenne à 30 % lorsqu'il existe une concurrence entre les pools.

## Étape 6 - Créer le groupe de charge

1. Dans la grille **Resource pools**, sélectionnez la ligne `RG_Pool_Reporting`.
2. Dans la grille **Workload groups for resource pool**, repérez la ligne vide `*`.
3. Saisissez les valeurs suivantes.

> Vérifiez que le titre de la grille inférieure affiche bien **Workload groups for resource pool: RG_Pool_Reporting**. Le nom du pool se saisit dans la grille supérieure et le nom du groupe dans la grille inférieure.

| Propriété SSMS | Valeur |
|---|---:|
| Name | `RG_Groupe_Reporting` |
| Importance | `Medium` |
| Maximum Requests | `0` |
| CPU Time (sec) | `0` |
| Memory Grant % | `25` |
| Grant Time-out (sec) | `0` |
| Degree of Parallelism | `2` |

### Explication brève

Le groupe conserve les limites par défaut, mais limite le parallélisme des requêtes de reporting à `MAX_DOP = 2`.

![Configuration du pool et du groupe de reporting](assets/04_pool_groupe_configures.png)

## Étape 7 - Enregistrer la première configuration

1. Vérifiez le nom du pool et celui du groupe.
2. Vérifiez que la case **Enable Resource Governor** est cochée.
3. Cliquez sur **OK**.
4. Actualisez **Resource Governor** dans l'Explorateur d'objets.

SSMS exécute automatiquement la reconfiguration nécessaire lors de l'enregistrement.

Développez ensuite :

```text
Resource Governor
  Resource Pools
    RG_Pool_Reporting
      Workload Groups
        RG_Groupe_Reporting
```

![Pool et groupe visibles dans l'Explorateur d'objets](assets/05_pool_groupe_explorateur.png)

---

# Partie 3 - Ajouter la fonction de classification

## Étape 8 - Créer la fonction dans la base master

La création de la fonction nécessite un court script T-SQL. Ouvrez une nouvelle requête et exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la fonction utilisée par le scénario de l'atelier.
CREATE FUNCTION dbo.fn_RG_Classifier()
RETURNS sysname
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @Groupe sysname = N'default';

    IF APP_NAME() = N'RG_Reporting'
        SET @Groupe = N'RG_Groupe_Reporting';

    RETURN @Groupe;
END;
GO
```

### Explication brève

La fonction place les nouvelles connexions identifiées par `RG_Reporting` dans le groupe de reporting. Les autres connexions restent dans `default`.

![Création réussie de la fonction de classification](assets/06_creation_fonction.png)

## Étape 9 - Sélectionner la fonction dans SSMS

1. Cliquez avec le bouton droit sur **Resource Governor**.
2. Sélectionnez **Properties**.
3. Vérifiez que **Enable Resource Governor** reste cochée.
4. Dans **Classifier function name**, sélectionnez `dbo.fn_RG_Classifier`.
5. Cliquez sur **OK**.

SSMS enregistre la fonction et reconfigure Resource Governor.

![Sélection de la fonction de classification](assets/07_selection_fonction.png)

## Étape 10 - Contrôler l'activation

Exécutez cette requête :

```sql
-- Configure ou contrôle Resource Governor et l'affectation des charges de travail.
SELECT
    is_enabled,
    OBJECT_SCHEMA_NAME(
        classifier_function_id,
        DB_ID(N'master')
    ) AS schema_classificateur,
    OBJECT_NAME(
        classifier_function_id,
        DB_ID(N'master')
    ) AS fonction_classification
FROM sys.resource_governor_configuration;
GO
```

### Résultat attendu

| Colonne | Valeur attendue |
|---|---|
| `is_enabled` | `1` |
| `schema_classificateur` | `dbo` |
| `fonction_classification` | `fn_RG_Classifier` |

![Contrôle de l'activation et de la fonction](assets/08_controle_activation.png)

Contrôlez également les paramètres effectifs du pool et du groupe :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    rp.name AS pool_ressources,
    rp.min_cpu_percent,
    rp.max_cpu_percent,
    wg.name AS groupe_charge,
    wg.importance,
    wg.max_dop
FROM sys.resource_governor_resource_pools AS rp
JOIN sys.resource_governor_workload_groups AS wg
    ON wg.pool_id = rp.pool_id
WHERE rp.name = N'RG_Pool_Reporting';
GO
```

![Contrôle du pool et du groupe](assets/09_controle_pool_groupe.png)

---

# Partie 4 - Cas pratique : limiter une application de reporting

## Objectif du cas pratique

Nous allons ouvrir une nouvelle connexion SSMS identifiée comme une application de reporting, vérifier son classement, produire une charge courte et consulter les statistiques de son groupe.

## Étape 11 - Créer la base de démonstration

Dans la connexion d'administration, exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée la base de données nécessaire au scénario de l'atelier.
IF DB_ID(N'RG_Atelier') IS NULL
    CREATE DATABASE RG_Atelier;
GO

-- Place l'exécution dans la base de données indiquée.
USE RG_Atelier;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
IF OBJECT_ID(N'dbo.ChargeCPU', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChargeCPU
    (
        Id      int           NOT NULL PRIMARY KEY,
        Payload nvarchar(100) NOT NULL
    );

    INSERT dbo.ChargeCPU (Id, Payload)
    SELECT TOP (50000)
        CONVERT(
            int,
            ROW_NUMBER() OVER (ORDER BY (SELECT NULL))
        ),
        CONCAT(
            N'Ligne-',
            ROW_NUMBER() OVER (ORDER BY (SELECT NULL))
        )
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b;
END;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT COUNT(*) AS nombre_lignes
FROM dbo.ChargeCPU;
GO
```

### Résultat attendu

La table contient `50000` lignes.

![Création des données de démonstration](assets/10_creation_donnees.png)

## Étape 12 - Ouvrir une connexion identifiée comme Reporting

1. Dans SSMS, sélectionnez **File > New > Database Engine Query**.
2. Indiquez le serveur `DESKTOP-463V422\FIRST`.
3. Utilisez l'authentification Windows.
4. Cliquez sur **Options**.
5. Cochez **Trust server certificate** si le certificat local n'est pas approuvé.
6. Ouvrez **Additional Connection Parameters**.
7. Saisissez :

```text
App=RG_Reporting
```

Si la case de confiance du certificat n'est pas disponible, utilisez :

```text
App=RG_Reporting;TrustServerCertificate=True
```

8. Cliquez sur **Connect**.

![Ouverture d'une nouvelle connexion au moteur](assets/11_nouvelle_connexion.png)

![Paramètre App utilisé pour la classification](assets/12_parametre_application.png)

## Étape 13 - Vérifier la classification

Dans la nouvelle fenêtre Reporting, exécutez :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    @@SPID AS session_id,
    APP_NAME() AS application_name,
    SUSER_SNAME() AS login_name,
    wg.name AS groupe_charge,
    rp.name AS pool_ressources,
    wg.max_dop
FROM sys.dm_exec_sessions AS s
JOIN sys.dm_resource_governor_workload_groups AS wg
    ON wg.group_id = s.group_id
JOIN sys.dm_resource_governor_resource_pools AS rp
    ON rp.pool_id = wg.pool_id
WHERE s.session_id = @@SPID;
GO
```

### Résultat attendu

| Colonne | Valeur attendue |
|---|---|
| `application_name` | `RG_Reporting` |
| `groupe_charge` | `RG_Groupe_Reporting` |
| `pool_ressources` | `RG_Pool_Reporting` |
| `max_dop` | `2` |

### Explication brève

Le paramètre `App=RG_Reporting` identifie la nouvelle connexion comme une application de reporting. Resource Governor lui applique alors les règles de `RG_Groupe_Reporting` et de `RG_Pool_Reporting`.

![Résultat de la classification de la session Reporting](assets/13_resultat_classification.png)

## Étape 14 - Comparer avec une connexion SSMS normale

Dans la connexion d'administration ouverte sans le paramètre `App=RG_Reporting`, exécutez la même requête. Vérifiez que vous avez sélectionné l'onglet de la connexion administrative et non celui de la session Reporting.

### Résultat attendu

La connexion administrative affiche le groupe `default` et le pool `default`.

### Explication brève

La fonction ne limite que les connexions identifiées comme `RG_Reporting`. Les autres sessions restent dans la configuration normale.

## Étape 15 - Produire une charge courte

Dans la fenêtre Reporting, exécutez le script suivant :

```sql
-- Place l'exécution dans la base de données indiquée.
USE RG_Atelier;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
DECLARE @Fin datetime2(0);
DECLARE @Calcul bigint;

SET @Fin = DATEADD(
    SECOND,
    20,
    SYSDATETIME()
);

WHILE SYSDATETIME() < @Fin
BEGIN
    SELECT @Calcul =
        SUM(
            CONVERT(
                bigint,
                CHECKSUM(a.Payload, b.Payload)
            )
        )
    FROM dbo.ChargeCPU AS a
    CROSS JOIN dbo.ChargeCPU AS b
    WHERE a.Id <= 500
      AND b.Id <= 500;
END;

SELECT @Calcul AS dernier_calcul;
GO
```

### Explication brève

Ce script produit une charge CPU pendant environ 20 secondes dans le groupe de reporting. La variable évite d'afficher un résultat à chaque passage de la boucle.

## Étape 16 - Superviser le groupe

Pendant ou après la charge, exécutez cette requête dans la fenêtre d'administration :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    rp.name AS pool_ressources,
    wg.name AS groupe_charge,
    wg.active_request_count,
    wg.total_request_count,
    wg.total_cpu_usage_ms,
    wg.max_dop
FROM sys.dm_resource_governor_workload_groups AS wg
JOIN sys.dm_resource_governor_resource_pools AS rp
    ON rp.pool_id = wg.pool_id
WHERE wg.name = N'RG_Groupe_Reporting';
GO
```

### Explication brève

Les compteurs confirment que la charge a été exécutée dans `RG_Groupe_Reporting`. `active_request_count = 0` indique qu'elle est terminée et `max_dop = 2` confirme la limite de parallélisme.

![Statistiques du groupe après la charge](assets/15_statistiques_groupe.png)

> Ce cas valide la classification, l'activité du groupe et `MAX_DOP`. La limite CPU de 30 % devient surtout observable lorsqu'un autre pool produit simultanément une charge CPU concurrente.

## Étape 17 - Revoir la configuration dans SSMS

> **Explication brève :** Cette étape permet de revoir la configuration dans SSMS et précise le rôle de cette action dans le laboratoire.

1. Dans l'Explorateur d'objets, cliquez avec le bouton droit sur `RG_Pool_Reporting`.
2. Sélectionnez **Properties**.
3. Vérifiez `Maximum CPU % = 30`.
4. Sélectionnez ensuite `RG_Groupe_Reporting` dans la grille.
5. Vérifiez `Degree of Parallelism = 2`.
6. Fermez la fenêtre avec **Cancel** pour ne rien modifier.

Cette dernière vérification relie les résultats observés à la configuration graphique.

![Vérification finale de la configuration dans SSMS](assets/16_verification_finale_ssms.png)

---

# Partie 5 - Diagnostic rapide

| Symptôme | Cause probable | Action |
|---|---|---|
| La session reste dans `default` | La connexion existait avant l'activation | Fermer la fenêtre et créer une nouvelle connexion |
| `APP_NAME()` n'affiche pas `RG_Reporting` | Paramètre `App` absent ou incorrect | Vérifier les paramètres supplémentaires |
| La fonction n'apparaît pas dans la liste | Fonction créée dans une autre base ou erreur de création | Vérifier qu'elle existe dans `master` |
| Le pool apparaît, mais pas le groupe | Mauvais pool sélectionné dans la grille | Sélectionner `RG_Pool_Reporting` et vérifier sa grille |
| La différence CPU est peu visible | Le serveur n'est pas en situation de concurrence | Interpréter d'abord la classification et les statistiques |
| Une connexion échoue après activation | Erreur dans la fonction de classification | Utiliser la DAC et désactiver Resource Governor |
| Erreur `10904` pendant le nettoyage | Une session utilise encore le groupe supprimé | Fermer la session, vérifier que la liste est vide, puis relancer `RECONFIGURE` |
| Erreur de certificat | Certificat local non approuvé | Cocher la confiance du certificat uniquement pour le laboratoire |

---

# Partie 6 - Validation de l'atelier

| Contrôle | Résultat attendu | Validé |
|---|---|---|
| Édition SQL Server | Developer, Evaluation ou Enterprise | ☐ |
| Pool | `RG_Pool_Reporting` visible | ☐ |
| Groupe | `RG_Groupe_Reporting` associé au pool | ☐ |
| Fonction | `dbo.fn_RG_Classifier` sélectionnée | ☐ |
| Resource Governor | Activé | ☐ |
| Application Reporting | Affectée au groupe Reporting | ☐ |
| Connexion normale | Conservée dans `default` | ☐ |
| Limite de parallélisme | `max_dop = 2` | ☐ |
| Supervision | Compteurs du groupe visibles | ☐ |

---

# Partie 7 - Nettoyage

## Étape 18 - Fermer la connexion Reporting

> **Explication brève :** Cette étape permet de fermer la connexion Reporting et précise le rôle de cette action dans le laboratoire.

Fermez toutes les fenêtres ouvertes avec le paramètre `App=RG_Reporting`.

Un groupe de charge ne peut pas toujours être supprimé tant que des sessions l'utilisent.

Vérifiez qu'aucune session n'utilise encore le groupe :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    s.session_id,
    s.login_name,
    s.program_name,
    s.status,
    wg.name AS groupe_charge,
    rp.name AS pool_ressources
FROM sys.dm_exec_sessions AS s
JOIN sys.dm_resource_governor_workload_groups AS wg
    ON wg.group_id = s.group_id
JOIN sys.dm_resource_governor_resource_pools AS rp
    ON rp.pool_id = wg.pool_id
WHERE wg.name = N'RG_Groupe_Reporting'
   OR rp.name = N'RG_Pool_Reporting';
GO
```

Le résultat doit être vide avant de poursuivre.

## Étape 19 - Retirer la fonction avec SSMS

> **Explication brève :** Cette étape permet de retirer la fonction avec SSMS et précise le rôle de cette action dans le laboratoire.

1. Cliquez avec le bouton droit sur **Resource Governor**.
2. Sélectionnez **Properties**.
3. Dans **Classifier function name**, retirez `dbo.fn_RG_Classifier` en sélectionnant la valeur vide.
4. Cliquez sur **OK**.

## Étape 20 - Supprimer le groupe et le pool avec SSMS

> **Explication brève :** Cette étape retire les objets de test afin de remettre l'environnement en état.

1. Ouvrez de nouveau **Resource Governor Properties**.
2. Sélectionnez le pool `RG_Pool_Reporting`.
3. Dans la grille des groupes, sélectionnez `RG_Groupe_Reporting`.
4. Supprimez sa ligne avec la touche **Delete**.
5. Sélectionnez ensuite la ligne `RG_Pool_Reporting`.
6. Supprimez sa ligne avec la touche **Delete**.
7. Cliquez sur **OK**.
8. Actualisez l'Explorateur d'objets.

> Si SSMS refuse la suppression, vérifiez que toutes les connexions Reporting sont fermées.

Si l'erreur `10904` apparaît après la suppression, fermez les dernières sessions Reporting puis exécutez :

```sql
-- Configure ou contrôle Resource Governor et l'affectation des charges de travail.
ALTER RESOURCE GOVERNOR RECONFIGURE;
GO

-- Configure ou contrôle Resource Governor et l'affectation des charges de travail.
ALTER RESOURCE GOVERNOR DISABLE;
GO
```

## Étape 21 - Désactiver Resource Governor

> **Explication brève :** Cette étape permet de désactiver Resource Governor pour observer ou sécuriser le comportement attendu.

1. Cliquez avec le bouton droit sur **Resource Governor**.
2. Sélectionnez **Disable**.
3. Confirmez si SSMS le demande.

## Étape 22 - Supprimer les objets du laboratoire

> **Explication brève :** Cette étape retire les objets de test afin de remettre l'environnement en état.

Dans la connexion d'administration, exécutez :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
DROP FUNCTION IF EXISTS dbo.fn_RG_Classifier;
GO

-- Supprime les objets de laboratoire afin de nettoyer l'environnement.
DROP DATABASE IF EXISTS RG_Atelier;
GO
```

## Étape 23 - Contrôler le nettoyage

> **Explication brève :** Cette étape permet de contrôler le nettoyage avant de poursuivre l'atelier.

```sql
-- Configure ou contrôle Resource Governor et l'affectation des charges de travail.
SELECT
    is_enabled,
    classifier_function_id
FROM sys.resource_governor_configuration;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.resource_governor_resource_pools
WHERE name LIKE N'RG[_]%';
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name
FROM sys.resource_governor_workload_groups
WHERE name LIKE N'RG[_]%';
GO
```

### Résultat attendu

- `is_enabled` vaut `0` ;
- `classifier_function_id` vaut `0` ;
- aucun pool commençant par `RG_` n'est retourné ;
- aucun groupe commençant par `RG_` n'est retourné.

---

# Points à retenir

- SSMS permet de créer les pools et les groupes sans écrire les commandes correspondantes.
- La fonction de classification est créée en T-SQL dans la base `master`.
- SSMS permet ensuite de sélectionner cette fonction et d'activer Resource Governor.
- La classification intervient uniquement lors de l'ouverture d'une nouvelle connexion.
- `Maximum CPU %` agit surtout lorsque plusieurs pools se disputent le processeur.
- Le groupe peut imposer sa propre limite `MAX_DOP`.
- Les DMV permettent de confirmer l'affectation et l'activité des sessions.
- La DAC reste disponible pour corriger une fonction de classification défaillante.

# Références

- Microsoft Learn, [Afficher et modifier les propriétés de Resource Governor](https://learn.microsoft.com/en-us/sql/relational-databases/resource-governor/view-resource-governor-properties)
- Microsoft Learn, [Créer un pool de ressources](https://learn.microsoft.com/en-us/sql/relational-databases/resource-governor/create-a-resource-pool)
- Microsoft Learn, [Créer un groupe de charge](https://learn.microsoft.com/en-us/sql/relational-databases/resource-governor/create-a-workload-group)
- Microsoft Learn, [Fonction de classification Resource Governor](https://learn.microsoft.com/en-us/sql/relational-databases/resource-governor/resource-governor-classifier-function)
- Microsoft Learn, [Activer Resource Governor](https://learn.microsoft.com/en-us/sql/relational-databases/resource-governor/enable-resource-governor)
- Microsoft Learn, [Éditions et fonctionnalités de SQL Server 2022](https://learn.microsoft.com/en-us/sql/sql-server/editions-and-components-of-sql-server-2022)
