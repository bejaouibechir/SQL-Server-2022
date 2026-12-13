# Atelier — Créer et activer un audit SQL Server 2022

## Fiche de l’atelier

| Élément | Description |
|---|---|
| Durée indicative | 15 à 20 minutes |
| Niveau | Débutant à intermédiaire |
| Version | SQL Server 2022 |
| Base de travail | `master` |
| Audit créé | `Audit_Atelier_2022` |
| Destination | Fichiers d’audit |
| Dossier proposé | `C:\SQLAudit\` |

## Objectifs

À la fin de cet atelier, vous saurez :

- créer un audit au niveau de l’instance ;
- configurer une cible fichier avec une rétention maîtrisée ;
- activer l’audit ;
- vérifier sa configuration et son état réel avec T-SQL ;
- distinguer l’audit de ses spécifications ;
- remettre l’environnement dans son état initial.

## Scénario

L’entreprise souhaite centraliser les événements de sécurité de SQL Server dans des fichiers protégés. Dans ce premier atelier, nous créons uniquement le **conteneur d’audit** et sa destination.

Les événements à surveiller seront définis dans les ateliers suivants au moyen de :

- spécifications d’audit au niveau de la base de données ;
- spécifications d’audit au niveau du serveur.

> Un audit actif sans spécification ne collecte pas encore les actions métier ou de sécurité.

## Étape 0 — Vérifier la version de SQL Server

> **Explication brève :** Cette étape permet de vérifier la version de SQL Server avant de poursuivre l'atelier.

Dans SSMS, ouvrez une nouvelle fenêtre de requête et exécutez :

```sql
-- Vérifie l'identité, la version ou les propriétés de l'instance SQL Server.
SELECT
    SERVERPROPERTY('ServerName')      AS InstanceSQL,
    SERVERPROPERTY('ProductVersion')  AS VersionProduit,
    SERVERPROPERTY('ProductLevel')    AS NiveauMiseAJour,
    SERVERPROPERTY('Edition')         AS Edition;
GO
```

La version principale doit être `16.x` pour SQL Server 2022.

![Vérification de l’instance SQL Server 2022](captures/01-verification-version-sql-server-2022.png)

## Étape 1 — Préparer le dossier de destination

> **Explication brève :** Cette étape permet de préparer le dossier de destination pour les manipulations suivantes.

Créez le dossier suivant dans Windows :

```text
C:\SQLAudit
```

![Création du dossier de destination de l’audit](captures/02-dossier-sqlaudit.png)

Le compte de service du moteur SQL Server doit disposer de l’autorisation **Modifier** sur ce dossier.

Pour identifier le compte de service dans SSMS :

1. ouvrez **Gestionnaire de configuration SQL Server** ;
2. sélectionnez **Services SQL Server** ;
3. relevez le compte utilisé par le service de votre instance ;
4. accordez-lui l’autorisation **Modifier** sur `C:\SQLAudit`.

> Sans cette autorisation, SQL Server ne pourra pas créer les fichiers d’audit.

## Étape 2 — Nettoyer une ancienne exécution

> **Explication brève :** Cette étape retire les objets de test afin de remettre l'environnement en état.

Exécutez ce bloc seulement si `Audit_Atelier_2022` existe déjà et qu’aucune spécification des ateliers suivants ne l’utilise.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée, configure ou active l'audit chargé d'enregistrer les événements ciblés.
IF EXISTS
(
    SELECT 1
    FROM sys.server_audits
    WHERE name = N'Audit_Atelier_2022'
)
BEGIN
    ALTER SERVER AUDIT [Audit_Atelier_2022]
    WITH (STATE = OFF);

    DROP SERVER AUDIT [Audit_Atelier_2022];
END;
GO
```

Si la suppression échoue parce qu’une spécification dépend de l’audit, nettoyez d’abord les ateliers de spécification serveur et base de données.

## Étape 3 — Ouvrir la création d’un audit

> **Explication brève :** Cette étape permet d'ouvrir la création d’un audit et précise le rôle de cette action dans le laboratoire.

Dans l’Explorateur d’objets de SSMS :

1. développez **Sécurité** ;
2. cliquez avec le bouton droit sur **Audits** ;
3. sélectionnez **Nouvel audit…**.

![Ouverture de la fenêtre de création d’un audit](captures/03-menu-nouvel-audit.png)

## Étape 4 — Configurer l’audit

> **Explication brève :** Cette étape permet de configurer l’audit avec les paramètres nécessaires au laboratoire.

Renseignez les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Nom de l’audit | `Audit_Atelier_2022` |
| Délai de mise en file | `1000` millisecondes |
| En cas d’échec du journal | `Continuer` |
| Destination | `Fichier` |
| Chemin | `C:\SQLAudit\` |
| Nombre maximal de fichiers de substitution | `10` |
| Taille maximale d’un fichier | `100 MB` |
| Réserver de l’espace disque | Désactivé |

Pour cet atelier, `CONTINUE` évite qu’un problème de destination interrompe l’activité métier. Dans un environnement soumis à de fortes exigences de conformité, le choix entre `CONTINUE`, `FAIL_OPERATION` et `SHUTDOWN` doit être validé avec les responsables du risque et de la continuité de service.

![Configuration de la destination et de la rotation des fichiers](captures/04-configuration-audit-fichier.png)

Cliquez sur **OK**.

## Étape 5 — Observer l’état initial

> **Explication brève :** Cette étape permet d'observer l’état initial afin de vérifier le résultat obtenu.

Actualisez le dossier **Audits**.

L’audit doit apparaître avec une croix rouge : il est créé, mais pas encore activé.

![Audit créé mais encore désactivé](captures/05-audit-cree-desactive.png)

Cette séparation permet de terminer la configuration avant le début de la collecte.

## Étape 6 — Activer l’audit

> **Explication brève :** Cette étape permet d'activer l’audit afin de rendre la fonctionnalité opérationnelle.

1. cliquez avec le bouton droit sur `Audit_Atelier_2022` ;
2. sélectionnez **Activer l’audit** ;
3. confirmez l’opération ;
4. actualisez le dossier **Audits**.

![Activation de l’audit depuis le menu contextuel](captures/06-menu-activer-audit.png)

Après activation, la vérification T-SQL de l’étape suivante doit retourner `is_state_enabled = 1`.

## Étape 7 — Vérifier la configuration

> **Explication brève :** Cette étape permet de vérifier la configuration avant de poursuivre l'atelier.

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    type_desc,
    on_failure_desc,
    queue_delay,
    is_state_enabled
FROM sys.server_audits
WHERE name = N'Audit_Atelier_2022';
GO
```

Résultat attendu :

- `type_desc` indique une cible fichier ;
- `on_failure_desc` indique `CONTINUE` ;
- `queue_delay` vaut `1000` ;
- `is_state_enabled` vaut `1`.

![Vérification de la configuration et de l’activation de l’audit](captures/07-verification-configuration.png)

## Étape 8 — Vérifier l’état d’exécution réel

> **Explication brève :** Cette étape permet de vérifier l’état d’exécution réel avant de poursuivre l'atelier.

```sql
-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT
    name,
    status_desc,
    status_time,
    audit_file_path
FROM sys.dm_server_audit_status
WHERE name = N'Audit_Atelier_2022';
GO
```

Résultat attendu :

- `status_desc` vaut `STARTED` ;
- `audit_file_path` pointe vers `C:\SQLAudit\`.

![Vérification de l’état réel et du chemin du fichier d’audit](captures/08-verification-etat-execution.png)

## Étape 9 — Comprendre ce qui vient d’être créé

> **Explication brève :** Cette étape permet de comprendre ce qui vient d’être créé et précise le rôle de cette action dans le laboratoire.

| Élément | Fonction |
|---|---|
| Audit | Définit la destination et le comportement d’écriture |
| Spécification serveur | Sélectionne les actions à surveiller au niveau de l’instance |
| Spécification base | Sélectionne les actions à surveiller dans une base |
| Fichier `.sqlaudit` | Contient les événements collectés |

À ce stade, l’audit est prêt, mais il faut encore lui associer au moins une spécification pour collecter des événements utiles.

## Nettoyage de l’atelier

### Si vous continuez vers les ateliers 1 et 2

**N’exécutez pas le nettoyage.** Conservez `Audit_Atelier_2022` actif : les prochaines spécifications l’utiliseront.

### Si vous arrêtez la démonstration ici

```sql
-- Place l'exécution dans la base de données indiquée.
USE master;
GO

-- Crée, configure ou active l'audit chargé d'enregistrer les événements ciblés.
IF EXISTS
(
    SELECT 1
    FROM sys.server_audits
    WHERE name = N'Audit_Atelier_2022'
)
BEGIN
    ALTER SERVER AUDIT [Audit_Atelier_2022]
    WITH (STATE = OFF);

    DROP SERVER AUDIT [Audit_Atelier_2022];
END;
GO

-- Interroge les vues système afin de vérifier la configuration ou l'état obtenu.
SELECT name, type_desc
FROM sys.server_audits
WHERE name = N'Audit_Atelier_2022';
GO
```

La dernière requête ne doit retourner aucune ligne.

Les fichiers déjà créés dans `C:\SQLAudit\` ne sont pas supprimés automatiquement. Conservez-les si une preuve d’audit est nécessaire ; sinon, supprimez-les manuellement après avoir vérifié qu’ils ne sont plus requis.

## Synthèse

| Élément | Valeur de l’atelier |
|---|---|
| Audit | `Audit_Atelier_2022` |
| Destination | `C:\SQLAudit\` |
| Rotation | 10 fichiers de 100 MB |
| État attendu | `STARTED` |
| Collecte effective | Après création d’une spécification |

**Message clé : l’audit définit où et comment écrire ; la spécification définit quelles actions collecter.**
