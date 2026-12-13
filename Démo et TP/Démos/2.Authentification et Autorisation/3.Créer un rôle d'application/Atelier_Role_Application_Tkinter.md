# Atelier — Sécuriser une application Tkinter avec un rôle d’application

## Fiche de l’atelier

| Élément              | Description                               |
| -------------------- | ----------------------------------------- |
| Durée indicative     | 35 à 45 minutes                           |
| Niveau               | Intermédiaire                             |
| Instance             | `DESKTOP-463V422\FIRST` — SQL Server 2022 |
| Base                 | `AdventureWorks2022`                      |
| Application          | Python 3 et Tkinter                       |
| Pilote               | ODBC Driver 18 for SQL Server             |
| Login de laboratoire | `LoginAtelierAppRole`                     |
| Rôle d’application   | `RoleApplicationVentes`                   |

## Objectifs

À la fin de cet atelier, vous saurez :

- créer un rôle d’application avec `CREATE APPLICATION ROLE` ;
- lui accorder des permissions sur des tables d’AdventureWorks2022 ;
- connecter une application Python avec un compte peu privilégié ;
- constater que l’accès direct aux tables est refusé ;
- activer le rôle avec `sp_setapprole` ;
- restaurer le contexte initial avec `sp_unsetapprole` et un cookie ;
- nettoyer tous les objets créés par l’atelier.

## Scénario

Une petite application permet de consulter les clients et les commandes. Le login utilisé par l’application peut ouvrir une connexion à SQL Server, mais il ne possède aucun droit direct sur les tables `Sales.Customer` et `Sales.SalesOrderHeader`.

L’application active `RoleApplicationVentes` avec un secret. Les lectures réussissent uniquement pendant cette activation.

```text
Connexion sans rôle  → SELECT refusé
Activation du rôle   → SELECT autorisé
Désactivation        → SELECT de nouveau refusé
```

> Un rôle d’application n’identifie pas réellement le programme utilisé. Toute connexion connaissant son nom et son secret peut l’activer.

## Prérequis

- SQL Server 2022 en mode d’authentification mixte ;
- base `AdventureWorks2022` ;
- Python 3 avec Tkinter ;
- ODBC Driver 18 for SQL Server ;
- paquet Python `pyodbc`.

Depuis PowerShell, placez-vous dans le dossier de l’atelier puis installez la dépendance :

```powershell
python -m pip install -r requirements.txt
```

Si la commande `python` pointe vers l’alias Microsoft Store, utilisez le chemin réel de votre installation Python.

## Étape 1 — Préparer SQL Server

> **Explication brève :** Cette étape permet de préparer SQL Server pour les manipulations suivantes.

Dans SSMS, exécutez intégralement :

```text
01_Preparer_Role_Application.sql
```

Le script crée :

- le login `LoginAtelierAppRole` ;
- le user `UserAtelierAppRole` dans `AdventureWorks2022` ;
- le rôle `RoleApplicationVentes` ;
- deux permissions `SELECT` accordées uniquement au rôle.

![Création des principaux et attribution des permissions](captures/01-preparation-principaux-permissions.png)

Les mots de passe utilisés sont réservés au laboratoire :

| Secret                | Valeur de laboratoire        |
| --------------------- | ---------------------------- |
| Mot de passe du login | `Lab-Sql#2026-AppRole!74`    |
| Secret du rôle        | `Lab-AppRole#2026-Ventes!93` |

> Ne réutilisez jamais ces valeurs dans un environnement réel.

## Étape 2 — Vérifier les principaux créés

> **Explication brève :** Cette étape permet de vérifier les principaux créés avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE AdventureWorks2022;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    type_desc,
    authentication_type_desc
FROM sys.database_principals
WHERE name IN
(
    N'UserAtelierAppRole',
    N'RoleApplicationVentes'
);
```

Résultats attendus :

- `UserAtelierAppRole` est de type `SQL_USER` ;
- `RoleApplicationVentes` est de type `APPLICATION_ROLE` ;
- le rôle d’application ne contient aucun membre.

## Étape 3 — Lancer l’application Tkinter

> **Explication brève :** Cette étape permet de lancer l’application Tkinter afin de rendre la fonctionnalité opérationnelle.

```powershell
python app_role_ventes.py
```

L’interface demande :

- le serveur et la base ;
- le login SQL et son mot de passe ;
- le nom du rôle d’application et son secret.

Les mots de passe sont saisis dans l’interface et ne sont pas enregistrés dans le code Python.

## Étape 4 — Se connecter sans activer le rôle

> **Explication brève :** Cette étape permet de se connecter sans activer le rôle et précise le rôle de cette action dans le laboratoire.

Renseignez les valeurs de laboratoire, puis cliquez sur **1. Connecter**.

Le contexte initial doit afficher :

- login : `LoginAtelierAppRole` ;
- user : `UserAtelierAppRole` ;
- rôle d’application inactif.

![Connexion établie avec le rôle d’application inactif](captures/02-connexion-role-inactif.png)

Cliquez ensuite sur **2. Tester l’accès direct**.

Résultat attendu :

```text
The SELECT permission was denied on the object 'Customer'...
```

La connexion est valide, mais le user ne possède aucune permission de lecture sur la table.

![Refus de la lecture directe avant activation](captures/03-acces-direct-refuse.png)

## Étape 5 — Activer le rôle d’application

> **Explication brève :** Cette étape permet d'activer le rôle d’application afin de rendre la fonctionnalité opérationnelle.

Cliquez sur **3. Activer le rôle**.

L’application exécute :

```sql
-- Exécute la procédure système ou applicative nécessaire à cette étape.
DECLARE @cookie varbinary(8000);

EXEC sys.sp_setapprole
    @rolename = N'RoleApplicationVentes',
    @password = N'<secret du rôle>',
    @fCreateCookie = 1,
    @cookie = @cookie OUTPUT;
```

Le cookie représente le contexte de sécurité précédent. Il permettra de restaurer le user initial.

`sp_setapprole` doit être exécutée comme une instruction T-SQL directe. Elle
refuse les appels préparés de type RPC. L’application échappe donc les
apostrophes avant de construire les deux littéraux Unicode nécessaires ; aucune
autre requête de l’application ne doit reprendre cette technique.

Résultat attendu dans l’interface :

```text
User : RoleApplicationVentes
```

La connexion utilise maintenant les permissions du rôle, et non celles de `UserAtelierAppRole`.

![Contexte du rôle d’application après activation](captures/04-role-application-actif.png)

## Étape 6 — Consulter les données autorisées

> **Explication brève :** Cette étape permet de consulter les données autorisées afin de vérifier le résultat obtenu.

Cliquez successivement sur :

- **Afficher 10 clients** ;
- **Afficher 10 commandes**.

Les données des tables suivantes doivent apparaître dans la grille :

- `Sales.Customer` ;
- `Sales.SalesOrderHeader`.

Le rôle ne possède que `SELECT`. Il ne peut ni modifier, ni supprimer les données.

![Lecture des clients autorisée par le rôle](captures/05-lecture-clients-autorisee.png)

![Lecture des commandes autorisée par le rôle](captures/06-lecture-commandes-autorisee.png)

## Étape 7 — Désactiver le rôle

> **Explication brève :** Cette étape permet de désactiver le rôle pour observer ou sécuriser le comportement attendu.

Cliquez sur **4. Désactiver le rôle**.

L’application exécute l’équivalent de :

```sql
-- Exécute la procédure système ou applicative nécessaire à cette étape.
EXEC sys.sp_unsetapprole @cookie = @cookie;
```

Résultat attendu :

- le contexte redevient `UserAtelierAppRole` ;
- les permissions du rôle disparaissent ;
- une nouvelle tentative de lecture est refusée.

![Restauration du contexte initial avec sp_unsetapprole](captures/07-contexte-initial-restaure.png)

![Accès de nouveau refusé après désactivation](captures/08-acces-refuse-apres-desactivation.png)

## Étape 8 — Comprendre la protection du secret

> **Explication brève :** Cette étape permet de comprendre la protection du secret et précise le rôle de cette action dans le laboratoire.

Dans SQL Server 2022 :

- l’application doit disposer du mot de passe du rôle ;
- SQL Server stocke une empreinte SHA-512 avec un sel aléatoire unique ;
- l’algorithme de stockage n’est pas configurable ;
- la connexion doit être chiffrée avec TLS ;
- le secret applicatif doit être placé dans un coffre de secrets en production.

L’application de laboratoire utilise `Encrypt=yes`. `TrustServerCertificate=yes` facilite uniquement l’exécution locale ; en production, utilisez un certificat serveur approuvé.

## Étape 9 — Point d’attention sur le pooling

> **Explication brève :** Cette étape présente « point d’attention sur le pooling » et explique son utilité dans le laboratoire.

L’activation modifie l’état de la connexion. Une connexion remise dans un pool alors que le rôle reste actif peut produire des erreurs ou exposer un contexte inattendu.

Pour cet atelier :

- le pooling `pyodbc` est désactivé ;
- le rôle est désactivé avant la fermeture ;
- la connexion est ensuite fermée explicitement.

Pour une nouvelle application, préférez généralement une identité applicative dédiée et un rôle de base de données. Utilisez un rôle d’application uniquement lorsqu’une permission doit être disponible après une activation explicite par l’application.

## Étape 10 — Test automatisé facultatif

> **Explication brève :** Cette étape présente « test automatisé facultatif » et explique son utilité dans le laboratoire.

Le programme propose un test sans interface. Dans PowerShell :

```powershell
$env:LAB_SQL_PASSWORD = 'Lab-Sql#2026-AppRole!74'
$env:LAB_APPROLE_PASSWORD = 'Lab-AppRole#2026-Ventes!93'
python app_role_ventes.py --smoke-test
```

Résultat attendu :

```text
Accès direct : REFUSÉ (attendu)
Lecture avec rôle : 2 ligne(s)
Accès après désactivation : REFUSÉ (attendu)
SMOKE_TEST=OK
```

Supprimez ensuite les variables de la session PowerShell :

```powershell
Remove-Item Env:LAB_SQL_PASSWORD
Remove-Item Env:LAB_APPROLE_PASSWORD
```

## Nettoyage de l’atelier

Fermez d’abord l’application Python, puis exécutez dans SSMS :

```text
02_Nettoyer_Role_Application.sql
```

![Application déconnectée avant le nettoyage](captures/09-application-deconnectee.png)

Le script refuse de continuer si `LoginAtelierAppRole` possède encore une session active. Il supprime ensuite :

1. `RoleApplicationVentes` ;
2. `UserAtelierAppRole` ;
3. `LoginAtelierAppRole`.

Les deux requêtes finales ne doivent retourner aucune ligne.

![Vérification de la suppression des objets de l’atelier](captures/10-nettoyage-objets.png)

## Captures intégrées

Les captures ont été réalisées sur SQL Server 2022 et suivent tout le parcours :

1. création des principaux et des permissions ;
2. connexion avec le rôle inactif ;
3. refus de l’accès direct ;
4. activation de `RoleApplicationVentes` ;
5. lecture des clients et des commandes ;
6. restauration du contexte initial ;
7. nouveau refus après désactivation ;
8. déconnexion et nettoyage.

## Synthèse

| Élément                 | Fonction                                            |
| ----------------------- | --------------------------------------------------- |
| `UserAtelierAppRole`    | Ouvre la connexion sans droit direct sur les tables |
| `RoleApplicationVentes` | Porte les permissions applicatives                  |
| `sp_setapprole`         | Active le rôle sur la connexion courante            |
| Cookie                  | Conserve le contexte précédent                      |
| `sp_unsetapprole`       | Restaure le contexte initial                        |
| TLS                     | Protège le secret pendant son transport             |

**Message clé : le rôle d’application n’est utile que lorsque les permissions doivent être activées explicitement par l’application.**

## Références

- Microsoft Learn — Application Roles : https://learn.microsoft.com/sql/relational-databases/security/authentication-access/application-roles
- Microsoft Learn — `sp_setapprole` : https://learn.microsoft.com/sql/relational-databases/system-stored-procedures/sp-setapprole-transact-sql
- Microsoft Learn — Connection pooling : https://learn.microsoft.com/sql/connect/ado-net/sql-server-connection-pooling
