# Atelier 3 — Création du premier opérateur SQL Server Agent

## Objectif

Créer un opérateur SQL Server Agent, lui associer une adresse électronique et vérifier l’envoi d’une notification avec Database Mail.

## Prérequis validé

Database Mail est opérationnel avec le profil suivant :

```text
Profil      : GmailProfile
Serveur SMTP : smtp.gmail.com
Port        : 587
TLS         : activé
```

## 1. Associer Database Mail à SQL Server Agent

Faire un clic droit sur **SQL Server Agent**, choisir **Properties**, puis ouvrir **Alert System**.

Configurer :

- **Enable mail profile** : coché
- **Mail system** : `Database Mail`
- **Mail profile** : `GmailProfile`
- **Include body of e-mail in notification message** : coché

![Profil Database Mail utilisé par SQL Server Agent](captures/01-profil-mail-agent.png)

Valider avec **OK**. Si cette configuration vient d’être modifiée, redémarrer **SQL Server Agent**.

## 2. Créer l’opérateur

Sous **SQL Server Agent > Operators**, choisir **New Operator** et renseigner :

- **Name** : `OP - Administration SQL`
- **Enabled** : coché
- **E-mail name** : `vadiamentreprise@gmail.com`

Laisser les options de pager inutilisées.

![Création de l’opérateur](captures/02-creation-operateur.png)

Valider avec **OK**.

## 3. Vérifier l’opérateur

Exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Affiche les données ou l'état attendu afin de valider l'étape.
SELECT
    name AS NomOperateur,
    enabled AS EstActif,
    email_address AS AdresseEmail
FROM dbo.sysoperators
WHERE name = N'OP - Administration SQL';
GO
```

Le résultat attendu est une ligne avec `EstActif = 1`.

![Opérateur actif dans msdb](captures/03-verification-operateur.png)

## 4. Envoyer une notification de test

Exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Exécute la procédure système ou applicative nécessaire à cette étape.
EXEC dbo.sp_notify_operator
    
    @name = N'OP - Administration SQL',
    @subject = N'Test opérateur SQL Server Agent',
    @body = N'Notification de test envoyée par SQL Server Agent sur l''instance FIRST.';
GO
```

Database Mail place le message dans sa file d’envoi.

![Notification placée dans la file](captures/04-notification-queue.png)

## 5. Vérifier l’envoi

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

Le message `Test opérateur SQL Server Agent` doit avoir le statut `sent`.

![Notification envoyée avec succès](captures/05-notification-envoyee.png)

## Résultat attendu

L’opérateur `OP - Administration SQL` est actif et SQL Server Agent peut lui transmettre une notification avec le profil `GmailProfile`. Cet opérateur sera associé à l’alerte créée dans l’atelier suivant.
