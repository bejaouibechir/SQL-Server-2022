# Atelier - Configurer et exploiter Data Collector dans SQL Server 2022

## Fiche de l'atelier

| Élément | Description |
|---|---|
| Durée indicative | 45 à 60 minutes |
| Niveau | Intermédiaire |
| Instance SQL Server | `DESKTOP-463V422\FIRST` |
| Nom affiché dans SSMS | `ServeurFormation` |
| Base à créer | `MDW_DataCollector` |
| Outils | SQL Server 2022, SQL Server Agent et SSMS |

## Positionnement

Data Collector conserve un historique de l'activité d'une instance SQL Server dans une base appelée **Management Data Warehouse**, ou MDW. Il complète Query Store et Extended Events en fournissant une vue historique de l'activité du serveur, des requêtes et de l'espace disque.

## Objectifs

À la fin de l'atelier, vous saurez :

- créer et configurer un Management Data Warehouse ;
- activer les jeux de collecte système ;
- lancer une collecte et contrôler son chargement ;
- consulter les trois rapports principaux ;
- utiliser les journaux pour diagnostiquer une collecte vide.

## Point d'attention avant de commencer

Dans SSMS, `ServeurFormation` est un nom d'affichage. Pour la configuration interne du MDW, utilisez le vrai nom de l'instance :

```text
DESKTOP-463V422\FIRST
```

Pour ce lab local, cochez **Trust server certificate** lors de la connexion SSMS si le certificat SQL Server n'est pas approuvé. En production, utilisez un certificat délivré par une autorité approuvée.

## Étape 1 - Démarrer SQL Server Agent

> **Explication brève :** Cette étape permet de démarrer SQL Server Agent afin de rendre la fonctionnalité opérationnelle.

1. Connectez-vous à `DESKTOP-463V422\FIRST` avec l'authentification Windows.
2. Dans l'Explorateur d'objets, repérez **SQL Server Agent**.
3. Si le service est arrêté, cliquez avec le bouton droit puis sélectionnez **Start**.
4. Actualisez l'Explorateur d'objets.

> Data Collector utilise des travaux SQL Server Agent. La collecte ne fonctionne pas si ce service reste arrêté.

![Démarrage de SQL Server Agent](assets/01_sql_agent.png)

## Étape 2 - Ouvrir l'assistant du Management Data Warehouse

> **Explication brève :** Cette étape permet d'ouvrir l'assistant du Management Data Warehouse et précise le rôle de cette action dans le laboratoire.

1. Développez **Management**.
2. Cliquez avec le bouton droit sur **Data Collection**.
3. Sélectionnez **Tasks > Configure Management Data Warehouse**.
4. Dans la page d'accueil, cliquez sur **Next**.

![Accès à l'assistant du Management Data Warehouse](assets/02_menu_configurer_mdw.png)

## Étape 3 - Créer la base MDW

> **Explication brève :** Cette étape permet de créer la base MDW afin de disposer de l'objet nécessaire au laboratoire.

1. Sélectionnez l'instance qui hébergera le MDW.
2. Cliquez sur **New** et créez la base `MDW_DataCollector`.
3. Conservez les valeurs de stockage proposées pour le lab.
4. Sélectionnez ensuite `MDW_DataCollector` dans la liste.

![Sélection de la base MDW_DataCollector](assets/03_selection_base_mdw.png)

## Étape 4 - Associer les comptes aux rôles MDW

> **Explication brève :** Cette étape présente « associer les comptes aux rôles MDW » et explique son utilité dans le laboratoire.

Configurez les associations suivantes :

| Login | Rôle MDW |
|---|---|
| `DESKTOP-463V422\director` | `mdw_admin` |
| `NT SERVICE\SQLAgent$FIRST` | `mdw_writer` |

`mdw_admin` dispose aussi des droits de lecture et d'écriture. Le compte SQL Server Agent reçoit seulement `mdw_writer`, car il charge les données dans le MDW.

Si le compte administrateur du poste porte un autre nom, attribuez `mdw_admin` au compte Windows utilisé par le formateur.

![Récapitulatif des comptes et des rôles MDW](assets/04_recapitulatif_roles_mdw.png)

1. Vérifiez le récapitulatif.
2. Cliquez sur **Finish**.
3. Contrôlez que les trois actions se terminent avec le statut **Success**.

![Création réussie du Management Data Warehouse](assets/05_creation_mdw_succes.png)

## Étape 5 - Configurer les jeux de collecte

> **Explication brève :** Cette étape permet de configurer les jeux de collecte avec les paramètres nécessaires au laboratoire.

1. Cliquez de nouveau avec le bouton droit sur **Data Collection**.
2. Sélectionnez **Tasks > Configure Data Collection**.
3. Utilisez le serveur `DESKTOP-463V422\FIRST` et la base `MDW_DataCollector`.
4. Laissez **Cache directory** vide. SQL Server utilisera le répertoire temporaire du processus de collecte.
5. Cochez **System Data Collection Sets**.
6. Ne cochez pas le proxy : le MDW se trouve sur la même instance.

Terminez ensuite l'assistant et vérifiez que les trois actions indiquent **Success**.

![Activation réussie de Data Collector](assets/07_activation_collecte_succes.png)

## Étape 6 - Vérifier les jeux installés

> **Explication brève :** Cette étape permet de vérifier les jeux installés avant de poursuivre l'atelier.

Actualisez puis développez :

```text
Management
  Data Collection
    System Data Collection Sets
```

Les trois jeux utilisés dans cet atelier sont :

- **Disk Usage** ;
- **Query Statistics** ;
- **Server Activity**.

`Utility Information` peut apparaître sur l'instance. Il ne fait pas partie du périmètre de cet atelier.

![Jeux de collecte disponibles](assets/08_jeux_collecte_visibles.png)

## Étape 7 - Produire une activité et charger les données

> **Explication brève :** Cette étape permet de produire une activité et charger les données afin d'observer son effet dans SQL Server.

1. Dans `AdventureWorks2022`, cliquez avec le bouton droit sur une table contenant des données, par exemple `Sales.SalesOrderDetail`.
2. Sélectionnez **Select Top 1000 Rows** et exécutez plusieurs fois la requête générée par SSMS.
3. Cliquez avec le bouton droit sur **Query Statistics**.
4. Sélectionnez **Collect and Upload Now**.
5. Ouvrez **View Logs** pour contrôler le chargement.

### Diagnostic rencontré pendant le lab

Un chargement peut échouer avec **Failed to connect to the management data warehouse server** si le nom convivial `ServeurFormation` a été enregistré dans les propriétés.

![Échec de connexion au MDW avec le nom convivial](assets/09_erreur_connexion_mdw.png)

Pour corriger l'erreur :

1. ouvrez **Data Collection > Properties** ;
2. remplacez le serveur par `DESKTOP-463V422\FIRST` ;
3. conservez la base `MDW_DataCollector` ;
4. enregistrez sans utiliser le bouton **Test Connection** si celui-ci refuse le certificat local ;
5. relancez **Collect and Upload Now**.

Le journal doit ensuite afficher **Success** pour les opérations d'upload.

![Chargement réussi après correction du nom de l'instance](assets/10_upload_mdw_succes.png)

## Étape 8 - Consulter Query Statistics History

> **Explication brève :** Cette étape permet de consulter Query Statistics History afin de vérifier le résultat obtenu.

Ouvrez :

```text
Data Collection
  Reports
    Management Data Warehouse
      Query Statistics History
```

Le rapport classe les requêtes selon le CPU, la durée et les entrées-sorties.

![Rapport Query Statistics History](assets/11_query_statistics_history.png)

### Lecture rapide

Les requêtes affichées consomment très peu de ressources. La collecte fonctionne et aucun problème de performance important n'apparaît sur cette courte période.

## Étape 9 - Consulter Server Activity History

> **Explication brève :** Cette étape permet de consulter Server Activity History afin de vérifier le résultat obtenu.

1. Cliquez avec le bouton droit sur **Server Activity** puis sélectionnez **Collect and Upload Now**.
2. Ouvrez **Reports > Management Data Warehouse > Server Activity History**.

![Rapport Server Activity History](assets/12_server_activity_history.png)

### Lecture rapide

Le rapport montre un pic ponctuel du processeur et des E/S. Le système consomme davantage de CPU que SQL Server et aucun ralentissement durable n'apparaît sur la période affichée.

## Étape 10 - Consulter Disk Usage Summary

> **Explication brève :** Cette étape permet de consulter Disk Usage Summary afin de vérifier le résultat obtenu.

1. Cliquez avec le bouton droit sur **Disk Usage** puis sélectionnez **Collect and Upload Now**.
2. Ouvrez **Reports > Management Data Warehouse > Disk Usage Summary**.

![Rapport Disk Usage Summary](assets/13_disk_usage_summary.png)

### Lecture rapide

La taille des bases reste globalement stable. Le journal de `MDW_DataCollector` est passé de 10 à 30 Mo pendant les chargements ; sa croissance doit être surveillée lors d'une collecte prolongée.

## Étape 11 - Examiner la planification et la conservation

> **Explication brève :** Cette étape permet d'examiner la planification et la conservation afin de vérifier le résultat obtenu.

1. Ouvrez les propriétés d'un jeu de collecte.
2. Repérez le mode, la fréquence, la planification du chargement et la durée de conservation.
3. Ne modifiez pas les valeurs sans consigne du formateur.

Une fréquence courte produit davantage de détails, mais augmente le volume du MDW. Une conservation longue facilite l'analyse des tendances, mais exige plus d'espace disque.

## Validation de l'atelier

| Contrôle | Résultat attendu | Validé |
|---|---|---|
| SQL Server Agent | Service démarré | ☐ |
| Management Data Warehouse | Base `MDW_DataCollector` visible | ☐ |
| Jeux système | Disk Usage, Query Statistics et Server Activity visibles | ☐ |
| Chargement | Lignes **Success** dans View Logs | ☐ |
| Query Statistics | Requêtes visibles dans le rapport | ☐ |
| Server Activity | Graphiques CPU, mémoire, E/S et attentes visibles | ☐ |
| Disk Usage | Bases et tailles visibles | ☐ |

## Nettoyage

1. Rétablissez toute valeur de conservation modifiée.
2. Arrêtez les jeux de collecte seulement si le formateur le demande.
3. Ne supprimez pas `MDW_DataCollector` sans validation du formateur.

## Points à retenir

- SQL Server Agent exécute les collectes et les chargements.
- Le MDW centralise l'historique et alimente les rapports SSMS.
- Le vrai nom de l'instance doit être utilisé par le service SQL Server Agent.
- Les journaux permettent d'expliquer un rapport vide avant de modifier la configuration.
- Les trois rapports répondent à des questions différentes sur les requêtes, l'activité et la capacité.

## Références

- Microsoft Learn, [Data collection](https://learn.microsoft.com/en-us/sql/relational-databases/data-collection/data-collection)
- Microsoft Learn, [Configure the management data warehouse](https://learn.microsoft.com/en-us/sql/relational-databases/data-collection/configure-the-management-data-warehouse-sql-server-management-studio)
- Microsoft Learn, [System data collection set reports](https://learn.microsoft.com/en-us/sql/relational-databases/data-collection/system-data-collection-set-reports)
- Microsoft Learn, [Data collector security](https://learn.microsoft.com/en-us/sql/relational-databases/data-collection/data-collector-security)
