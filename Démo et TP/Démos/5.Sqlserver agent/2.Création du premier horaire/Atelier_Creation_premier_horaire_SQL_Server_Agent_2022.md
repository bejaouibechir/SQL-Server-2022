# Atelier 2 — Création du premier horaire SQL Server Agent

## Objectif

Créer un job déclenché automatiquement toutes les minutes, vérifier ses exécutions puis désactiver son horaire.

Cet atelier réutilise :

```text
Base  : AgentLabDB
Table : Lab.JobExecutionLog
```

## 1. Créer le job planifié

Sous **SQL Server Agent > Jobs**, créer un job avec les paramètres suivants :

- **Name** : `LAB - Exécution planifiée`
- **Enabled** : coché

## 2. Créer l’étape T-SQL

Dans **Steps**, créer une étape :

- **Step name** : `Journaliser l’exécution planifiée`
- **Type** : `Transact-SQL script (T-SQL)`
- **Database** : `AgentLabDB`
- **Command** :

```sql
-- Insère les données de test nécessaires à la démonstration.
INSERT INTO Lab.JobExecutionLog (Message)
VALUES (N'Exécution déclenchée par un horaire SQL Server Agent');
```

![Étape T-SQL du job planifié](captures/01-etape-tsql.png)

Dans **Advanced**, conserver :

- **On success action** : `Quit the job reporting success`
- **On failure action** : `Quit the job reporting failure`

![Actions de réussite et d’échec](captures/02-actions-etape.png)

Valider l’étape.

## 3. Créer l’horaire

Dans **Schedules**, cliquer sur **New** et renseigner :

- **Name** : `SCH - Démo chaque minute`
- **Schedule type** : `Recurring`
- **Enabled** : coché
- **Occurs** : `Daily`
- **Recurs every** : `1 day`
- **Occurs every** : `1 minute`
- **Starting at** : `00:00:00`
- **Ending at** : `23:59:59`
- **Start date** : date du jour
- **No end date** : sélectionné

![Horaire récurrent actif](captures/03-horaire-actif.png)

Valider l’horaire, puis le job.

## 4. Contrôler les exécutions automatiques

Attendre au moins une minute, puis exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AgentLabDB;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT ExecutionId, ExecutionDate, Message
FROM Lab.JobExecutionLog
WHERE Message = N'Exécution déclenchée par un horaire SQL Server Agent'
ORDER BY ExecutionId DESC;
GO
```

Les lignes apparaissent sans lancement manuel du job.

![Lignes créées par l’horaire](captures/04-executions-planifiees.png)

## 5. Désactiver l’horaire

Pour arrêter les insertions répétées :

1. Ouvrir les propriétés du job.
2. Sélectionner **Schedules**.
3. Modifier `SCH - Démo chaque minute`.
4. Décocher **Enabled**.
5. Valider.

L’horaire est conservé pour la démonstration, mais il ne déclenche plus le job.

![Horaire désactivé](captures/05-horaire-desactive.png)

## 6. Vérifier l’historique

Faire un clic droit sur `LAB - Exécution planifiée`, puis choisir **View History**.

Les exécutions planifiées doivent apparaître avec l’état de réussite. Le message du résumé indique que le job a été invoqué par un horaire.

![Historique des exécutions planifiées](captures/06-historique.png)

## Résultat attendu

Le job est exécuté automatiquement chaque minute, les lignes sont ajoutées dans `Lab.JobExecutionLog`, l’historique confirme les réussites et l’horaire est finalement désactivé.
