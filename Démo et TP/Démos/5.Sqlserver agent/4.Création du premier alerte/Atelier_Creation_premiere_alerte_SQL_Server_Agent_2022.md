# Atelier 4 — Création de la première alerte SQL Server Agent

## Objectif

Créer une erreur contrôlée, configurer une alerte SQL Server Agent sur son numéro et notifier l’opérateur `OP - Administration SQL`.

## 1. Créer le message d’erreur contrôlé

Exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
IF NOT EXISTS
(
    SELECT 1
    FROM sys.messages
    WHERE message_id = 50001
      AND language_id = 1033
)
BEGIN
    EXEC sys.sp_addmessage
        @msgnum = 50001,
        @severity = 16,
        @msgtext = N'Erreur de démonstration SQL Server Agent.',
        @lang = N'us_english',
        @with_log = N'true';
END;
GO
```

Vérifier sa création :

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    message_id,
    severity,
    is_event_logged,
    text
FROM sys.messages
WHERE message_id = 50001
  AND language_id = 1033;
GO
```

Le message doit avoir la sévérité `16` et `is_event_logged = 1`.

![Message d’erreur 50001 enregistré](captures/01-message-50001.png)

## 2. Créer l’alerte

Sous **SQL Server Agent > Alerts**, choisir **New Alert**.

Dans **General**, renseigner :

- **Name** : `ALT - Erreur applicative 50001`
- **Enabled** : coché
- **Type** : `SQL Server event alert`
- **Database name** : `(all databases)`
- **Error number** : `50001`
- **Message text** : vide, afin de ne pas ajouter de filtre

![Configuration générale de l’alerte](captures/02-alerte-general.png)

## 3. Associer l’opérateur

Dans **Response** :

- ne pas sélectionner de job ;
- cocher **Notify operators** ;
- sélectionner `OP - Administration SQL` ;
- cocher **E-mail**.

![Notification de l’opérateur par courriel](captures/03-notification-operateur.png)

## 4. Configurer le contenu de la notification

Dans **Options** :

- cocher **E-mail** dans **Include alert error text in** ;
- conserver un délai de `0 minute` et `0 seconde` ;
- saisir le message complémentaire :

```text
Alerte de démonstration déclenchée sur l’instance FIRST.
```

![Options de la notification](captures/04-options-alerte.png)

Valider avec **OK**.

## 5. Déclencher l’alerte

Exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE AgentLabDB;
GO

-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
RAISERROR (50001, 16, 1) WITH LOG;
GO
```

L’erreur rouge est attendue : elle constitue le déclencheur de la démonstration.

![Déclenchement contrôlé de l’erreur](captures/05-declenchement-erreur.png)

## 6. Vérifier le déclenchement

Attendre quelques secondes, puis exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    name AS NomAlerte,
    occurrence_count AS NombreOccurrences,
    last_occurrence_date AS DerniereDate,
    last_occurrence_time AS DerniereHeure
FROM dbo.sysalerts
WHERE name = N'ALT - Erreur applicative 50001';
GO
```

`NombreOccurrences` doit être supérieur ou égal à `1`.

![Occurrence enregistrée par SQL Server Agent](captures/06-occurrence-alerte.png)

## 7. Vérifier l’envoi de la notification

Exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT TOP (5)
    sent_status AS Statut,
    subject AS Objet,
    send_request_date AS DateDemande,
    sent_date AS DateEnvoi
FROM dbo.sysmail_allitems
ORDER BY mailitem_id DESC;
GO
```

La notification relative à `ALT - Erreur applicative 50001` doit avoir le statut `sent`.

![Notification d’alerte envoyée](captures/07-notification-envoyee.png)

## Résultat attendu

L’erreur `50001` est enregistrée dans le journal, SQL Server Agent la détecte, l’alerte comptabilise une occurrence et l’opérateur reçoit une notification par Database Mail.
