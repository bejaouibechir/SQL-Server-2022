# Atelier 0 — Créer et exécuter un premier job SQL Server Agent

## Objectif

Créer un job SQL Server Agent qui ajoute une ligne de contrôle dans une table, l’exécuter manuellement et vérifier son historique.

## 1. Vérifier SQL Server Agent

Dans l’Explorateur d’objets, vérifier que **SQL Server Agent** est démarré. Lorsque le menu **Stop** est disponible, le service est actif.

![SQL Server Agent démarré](captures/01-agent-demarre.png)

## 2. Créer la base de démonstration

Créer une base nommée `AgentLabDB` depuis **Databases > New Database**.

![Création de la base AgentLabDB](captures/02-creation-agentlabdb.png)

Dans une nouvelle requête, créer le schéma et la table de journalisation :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AgentLabDB;
GO

-- Crée le schéma ou définit son propriétaire pour organiser et sécuriser les objets.
CREATE SCHEMA Lab AUTHORIZATION dbo;
GO

-- Crée ou adapte la table nécessaire aux essais de l'atelier.
CREATE TABLE Lab.JobExecutionLog
(
    ExecutionId   int IDENTITY(1,1) NOT NULL,
    ExecutionDate datetime2(0) NOT NULL
        CONSTRAINT DF_JobExecutionLog_Date DEFAULT SYSDATETIME(),
    Message       nvarchar(200) NOT NULL,

    CONSTRAINT PK_JobExecutionLog
        PRIMARY KEY CLUSTERED (ExecutionId)
);
GO
```

## 3. Créer le job

Sous **SQL Server Agent > Jobs**, choisir **New Job** puis renseigner :

- **Name** : `LAB - Journaliser une exécution`
- **Enabled** : coché

![Propriétés générales du job](captures/03-proprietes-job.png)

Dans **Steps**, créer une étape avec les paramètres suivants :

- **Step name** : `Insérer une ligne de contrôle`
- **Type** : `Transact-SQL script (T-SQL)`
- **Database** : `AgentLabDB`
- **Command** :

```sql
-- Insère les données de test nécessaires à la démonstration.
INSERT INTO Lab.JobExecutionLog (Message)
VALUES (N'Exécution réussie du job SQL Server Agent');
```

![Configuration de l’étape T-SQL](captures/04-etape-tsql.png)

Dans **Advanced**, conserver :

- **On success action** : `Quit the job reporting success`
- **On failure action** : `Quit the job reporting failure`

![Actions de réussite et d’échec](captures/05-actions-etape.png)

Valider l’étape, puis le job.

## 4. Exécuter le job

Faire un clic droit sur le job, choisir **Start Job at Step**, puis lancer l’exécution. Le résultat attendu est **Success**.

![Exécution réussie du job](captures/06-execution-reussie.png)

## 5. Contrôler le résultat

Exécuter la requête suivante :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AgentLabDB;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT ExecutionId, ExecutionDate, Message
FROM Lab.JobExecutionLog
ORDER BY ExecutionId;
GO
```

Une nouvelle ligne doit contenir le message `Exécution réussie du job SQL Server Agent`.

![Ligne ajoutée par le job](captures/07-controle-table.png)

## 6. Vérifier l’historique

Faire un clic droit sur le job, choisir **View History**, puis développer la dernière exécution. Le job et son étape doivent être marqués comme réussis.

![Historique du job et de son étape](captures/08-historique-job.png)

## Résultat attendu

Le job s’exécute avec succès, ajoute une ligne dans `Lab.JobExecutionLog` et laisse une trace exploitable dans l’historique de SQL Server Agent.
