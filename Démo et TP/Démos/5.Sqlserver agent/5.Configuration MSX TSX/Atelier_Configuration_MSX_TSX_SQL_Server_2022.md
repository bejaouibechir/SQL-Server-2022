# Atelier 5 — Configuration MSX/TSX

## Objectif

Configurer une administration multiserveur SQL Server Agent, distribuer un job depuis le serveur maître et vérifier son exécution sur le serveur cible.

```text
MSX : DESKTOP-463V422\FIRST
TSX : DESKTOP-463V422\SECOND
```

Les deux instances utilisent SQL Server 2022 et leurs services SQL Server Agent sont démarrés.

## 1. Préparer le canal TLS du laboratoire

Par défaut, MSX/TSX exige le chiffrement TLS avec validation complète du certificat. Le laboratoire ne disposant pas d’un certificat signé pour `FIRST`, conserver le chiffrement sans validation du certificat.

Sur `SECOND` uniquement, exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Exécute la procédure système ou applicative nécessaire à cette étape.
EXEC master.dbo.xp_instance_regwrite
    @rootkey    = N'HKEY_LOCAL_MACHINE',
    @key        = N'SOFTWARE\Microsoft\MSSQLServer\SQLServerAgent',
    @value_name = N'MsxEncryptChannelOptions',
    @type       = N'REG_DWORD',
    @value      = 1;
GO
```

Vérifier la valeur :

```sql
-- Affiche les données ou l'état attendu afin de valider l'étape.
DECLARE @Valeur int;

EXEC master.dbo.xp_instance_regread
    @rootkey    = N'HKEY_LOCAL_MACHINE',
    @key        = N'SOFTWARE\Microsoft\MSSQLServer\SQLServerAgent',
    @value_name = N'MsxEncryptChannelOptions',
    @value      = @Valeur OUTPUT;

SELECT @Valeur AS MsxEncryptChannelOptions;
GO
```

Le résultat attendu est `1`.

![Option TLS appliquée sur SECOND](captures/01-tls-cible.png)

Redémarrer ensuite uniquement **SQL Server Agent** sur `SECOND`.

> En production, conserver la valeur `2` et installer un certificat signé et correctement validé. La valeur `1` est utilisée ici uniquement pour le laboratoire local.

## 2. Démarrer l’assistant du serveur maître

Sur `FIRST`, faire un clic droit sur **SQL Server Agent**, puis choisir :

```text
Multi Server Administration > Make this a Master
```

![Ouverture de l’assistant MSX sur FIRST](captures/02-assistant-msx.png)

Vérifier que le titre indique `Master Server Wizard - DESKTOP-463V422\FIRST`.

## 3. Configurer l’opérateur MSX

Dans **Master Server Operator**, renseigner l’adresse utilisée pour les notifications multiserveurs.

![Configuration de l’opérateur MSX](captures/03-operateur-msx.png)

## 4. Ajouter le serveur cible

Dans **Target Servers** :

1. Cliquer sur **Add Connection**.
2. Se connecter avec l’authentification Windows à `DESKTOP-463V422\SECOND`.
3. Ajouter `SECOND` à la liste des serveurs cibles.

![SECOND sélectionné comme TSX](captures/04-selection-tsx.png)

Dans **Master Server Login Credentials**, conserver l’option suivante cochée :

```text
Create a new login if necessary and assign it rights to the MSX
```

![Attribution des droits nécessaires au TSX](captures/05-droits-tsx.png)

Terminer l’assistant. Les quatre opérations doivent réussir.

![Inscription réussie de SECOND dans FIRST](captures/06-inscription-reussie.png)

## 5. Vérifier l’inscription du serveur cible

Sur `FIRST`, exécuter :

```sql
-- Place l'exécution dans la base de données indiquée.
USE msdb;
GO

-- Exécute la procédure système ou applicative nécessaire à cette étape.
EXEC dbo.sp_help_targetserver;
GO
```

Le résultat doit contenir `DESKTOP-463V422\SECOND`, une date d’inscription, une date de dernier contact et un intervalle d’interrogation de 60 secondes.

![SECOND inscrit et en communication avec FIRST](captures/07-verification-tsx.png)

## 6. Créer un job multiserveur

Sur `FIRST`, sous **SQL Server Agent > Jobs**, créer un job :

```text
LAB - Job multiserveur MSX TSX
```

Créer une étape avec les paramètres suivants :

- **Step name** : `Identifier le serveur cible`
- **Type** : `Transact-SQL script (T-SQL)`
- **Database** : `master`
- **Command** :

```sql
-- Vérifie l'identité, la version ou les propriétés de l'instance SQL Server.
DECLARE @NomServeur sysname =
    CONVERT(sysname, SERVERPROPERTY(N'ServerName'));

RAISERROR
(
    N'Job multiserveur exécuté sur %s.',
    10,
    1,
    @NomServeur
) WITH NOWAIT;
```

![Étape du job multiserveur](captures/08-etape-job-msx.png)

Dans **Advanced** :

- conserver les actions de réussite et d’échec par défaut ;
- cocher **Include step output in history**.

![Conservation du message dans l’historique](captures/09-sortie-historique.png)

## 7. Affecter le job au TSX

Dans la page **Targets** de la boîte principale du job :

1. sélectionner **Target multiple servers** ;
2. cocher uniquement `DESKTOP-463V422\SECOND` ;
3. valider le job.

![SECOND défini comme cible du job](captures/10-cible-job.png)

Attendre environ une minute, puis actualiser **SQL Server Agent > Jobs** sur `SECOND`. Le job doit y apparaître.

![Job téléchargé sur SECOND](captures/11-job-telecharge-tsx.png)

## 8. Exécuter le job à distance

Sur `FIRST`, faire un clic droit sur le job, choisir **Start Job at Step**, puis lancer l’exécution.

Le résultat attendu sur le MSX est :

```text
Posted remote job execution request — Success
```

![Demande d’exécution distante publiée](captures/12-demande-distance.png)

## 9. Vérifier l’exécution sur SECOND

Attendre le prochain contact du TSX, puis sur `SECOND` :

1. faire un clic droit sur le job ;
2. choisir **View History** ;
3. développer la dernière exécution ;
4. sélectionner l’étape `Identifier le serveur cible`.

Le message doit contenir :

```text
Job multiserveur exécuté sur DESKTOP-463V422\SECOND.
```

![Historique du job exécuté sur SECOND](captures/13-historique-tsx.png)

## Résultat attendu

`FIRST` administre `SECOND` comme serveur cible. Le job est défini sur le MSX, téléchargé automatiquement sur le TSX, lancé à distance et exécuté avec succès sur `SECOND`.
