# Atelier fil rouge — Administrer SQL Server 2022 avec PowerShell

## Fiche de l’atelier

| Élément | Valeur |
|---|---|
| Durée indicative | 2 h 30 à 3 h |
| Niveau | Débutant avancé à intermédiaire |
| Thème principal | Administration de SQL Server avec PowerShell |
| Instance | `DESKTOP-463V422\FIRST` |
| Base créée | `PowerShellLabDB` |
| Outils | Windows PowerShell 5.1, module `SqlServer`, SQL Server 2022 |
| Organisation | 10 missions guidées + 1 défi autonome + nettoyage |

## Situation professionnelle

Vous êtes administrateur SQL Server chez **Accessit**. L’équipe applicative doit livrer une application de gestion des commandes sur l’instance `FIRST`.

Le responsable vous demande :

1. d’inventorier l’instance avant le déploiement ;
2. de vérifier les services SQL Server sans provoquer d’interruption ;
3. de créer la base et charger un fichier CSV de commandes ;
4. de refuser entièrement un fichier incohérent ;
5. de sauvegarder la base et prouver qu’elle est restaurable ;
6. de récupérer une commande supprimée accidentellement ;
7. de donner un accès en lecture seule à un analyste ;
8. d’automatiser les sauvegardes et l’analyse du journal ;
9. de produire puis planifier un rapport quotidien ;
10. de remettre la machine à zéro après la démonstration.

La contrainte principale est claire : **toutes les actions d’administration sont pilotées par PowerShell**. Le T-SQL est la charge envoyée au moteur ; PowerShell gère les paramètres, objets, pipelines, boucles, fichiers, erreurs, sorties et automatisations.

## Compétences PowerShell travaillées

| Compétence | Application SQL Server |
|---|---|
| Variables et paramètres | instance, base, login, chemins et références |
| Objets et propriétés | services, résultats SQL, modules et fichiers |
| Pipeline | `Where-Object`, `Select-Object`, `Group-Object`, `Sort-Object` |
| Boucles | import CSV et sauvegarde de plusieurs bases |
| Fonctions | connexion centralisée dans `_Commun.ps1` |
| Gestion d’erreurs | `try/catch`, `throw`, `-ErrorAction Stop`, `-AbortOnError` |
| Fichiers | CSV d’entrée, CSV/JSON/texte de sortie, sauvegardes `.bak` |
| Automatisation | tâche planifiée Windows |
| Sécurité | lecture autorisée et écriture refusée |
| Rejouabilité | scripts idempotents et nettoyage complet |

---

# Mission 0 — Préparer la console d’administration

## Ticket reçu

> Avant toute intervention, confirmez l’environnement PowerShell, le module SQL Server et la version de l’instance. Refusez de continuer si ce n’est pas SQL Server 2022.

Ouvrir **Windows PowerShell en tant qu’administrateur**, puis :

```powershell
Set-Location 'C:\Users\DELL\Desktop\SQL SERVER 2022\Modules\Démo et TP\Démos\7.PowerShell'
Get-ExecutionPolicy -List
```

Si les scripts sont bloqués :

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

Explorer le module :

```powershell
Get-Module -ListAvailable SqlServer |
    Sort-Object Version -Descending |
    Select-Object -First 1 Name, Version, Path

Get-Command -Module SqlServer -Name '*Sqlcmd*', '*Backup*' |
    Select-Object Name, CommandType

Get-Help Invoke-Sqlcmd -Examples
```

À retenir : `Get-Module` retourne des objets ; le pipeline les transmet ; `Select-Object` choisit leurs propriétés.

Exécuter le contrôle bloquant :

```powershell
.\scripts\00_Verifier_Prerequis.ps1
```

Résultat attendu : module détecté, instance `FIRST`, version `16.x`, message `Prerequis valides`.

**Capture 01 :** version du module et version SQL Server.

**Question :** pourquoi utiliser `throw` si la version ne commence pas par `16.` ?

---

# Mission 1 — Réaliser l’inventaire de l’instance

## Ticket reçu

> Donnez la version du moteur, le mode d’authentification, l’état des bases et leur modèle de récupération dans un résultat lisible.

```powershell
.\scripts\01_Diagnostiquer_Instance.ps1
```

Refaire une analyse en conservant les objets dans une variable :

```powershell
. .\scripts\_Commun.ps1
Import-LabSqlServerModule | Out-Null

$bases = @(Invoke-LabSql -Query @"
SELECT name, state_desc, recovery_model_desc
FROM sys.databases
ORDER BY database_id;
"@)
```

Trouver les bases non disponibles :

```powershell
$bases |
    Where-Object state_desc -ne 'ONLINE' |
    Select-Object name, state_desc
```

Compter les bases par modèle de récupération :

```powershell
$bases |
    Group-Object recovery_model_desc |
    Sort-Object Count -Descending |
    Select-Object Name, Count
```

**Résultat attendu :** aucune base hors ligne ; un regroupement `SIMPLE`/`FULL`.

**Capture 02 :** regroupement par modèle de récupération.

**Question :** pourquoi faut-il utiliser `Select-Object`, et non `Format-Table`, avant un export CSV ?

---

# Mission 2 — Localiser l’instance et contrôler ses services

## Incident signalé

> Un développeur affirme que SQL Server est arrêté parce que la découverte réseau ne retourne rien. Vérifiez sans redémarrer le moteur.

Tester la découverte et une connexion explicite :

```powershell
.\scripts\02_Decouvrir_Instances.ps1
```

Une découverte vide peut provenir de SQL Server Browser, du pare-feu ou d’UDP 1434. La preuve fiable est la connexion au nom connu :

```powershell
$connectionString = 'Server=DESKTOP-463V422\FIRST;Database=master;Integrated Security=True;Encrypt=True;TrustServerCertificate=True;'

Invoke-Sqlcmd `
    -ConnectionString $connectionString `
    -Query 'SELECT @@SERVERNAME AS InstanceSQL;' `
    -AbortOnError
```

Contrôler les services comme objets PowerShell :

```powershell
.\scripts\02_Inspecter_Services.ps1
```

Le script utilise les chaînes littérales `'MSSQL$FIRST'` et `'SQLAgent$FIRST'`. Les apostrophes évitent que `$FIRST` soit interprété comme une variable.

Le redémarrage est seulement simulé :

```powershell
Restart-Service -Name 'MSSQL$FIRST' -WhatIf
```

Mini-défi : afficher les agents arrêtés :

```powershell
Get-Service -Name 'SQLAgent*' |
    Where-Object Status -eq 'Stopped' |
    Select-Object Name, Status, StartType
```

**Capture 03 :** services de `FIRST` et ligne `WhatIf`.

---

# Mission 3 — Déployer une base et importer un fichier métier

## Ticket reçu

> Créez la base, chargez `commandes.csv`, rendez l’opération rejouable et refusez tout fichier incohérent avant modification de SQL Server.

Créer la base et la table :

```powershell
.\scripts\03_Creer_Interroger_Base.ps1
```

Examiner le CSV sous forme d’objets PowerShell :

```powershell
$commandes = Import-Csv '.\donnees\commandes.csv' -Delimiter ';'
$commandes | Format-Table
$commandes | Measure-Object -Property Montant -Sum
```

Importer les commandes :

```powershell
.\scripts\03_Importer_Commandes_CSV.ps1
```

Résultat attendu : cinq commandes et un total de `15466.55`.

Relancer le script : le nombre reste à cinq grâce au contrôle de `ReferenceCommande`.

Provoquer maintenant une erreur contrôlée :

```powershell
.\scripts\03_Importer_Commandes_CSV.ps1 `
    -Path '.\donnees\commandes_invalides.csv'
```

Le script doit détecter une mauvaise référence, un client vide, un montant négatif et un montant texte, puis annuler l’import avant l’envoi à SQL Server.

Compétences PowerShell mises en œuvre : paramètre `-Path`, `Test-Path`, `Import-Csv`, `foreach`, expression régulière, `TryParse`, listes d’erreurs et `throw`.

**Capture 04 :** cinq commandes et total.

**Capture 05 :** messages détaillés du fichier invalide.

---

# Mission 4 — Sauvegarder et prouver la restauration

## Ticket reçu

> Avant le changement, créez une sauvegarde contrôlée. La présence d’un fichier `.bak` ne suffit pas : prouvez sa restauration.

```powershell
.\scripts\04_Sauvegarder_Restaurer.ps1
```

PowerShell orchestre :

1. les chemins par défaut de l’instance ;
2. le nom du fichier ;
3. `BACKUP DATABASE` avec `COPY_ONLY`, `COMPRESSION` et `CHECKSUM` ;
4. `RESTORE VERIFYONLY` ;
5. `RESTORE FILELISTONLY` ;
6. la construction dynamique des clauses `MOVE` ;
7. la restauration dans `PowerShellLabDB_Restore` ;
8. la comparaison du nombre de commandes.

Résultat attendu : deux bases `ONLINE`, cinq commandes chacune.

Examiner le fichier produit avec PowerShell :

```powershell
Get-ChildItem 'C:\Program Files\Microsoft SQL Server\MSSQL16.FIRST\MSSQL\Backup\PowerShellLabDB_Atelier.bak' |
    Select-Object Name,
                  @{Name='TailleMo'; Expression={[math]::Round($_.Length / 1MB, 2)}},
                  LastWriteTime
```

**Capture 06 :** deux bases, état et nombre de commandes.

**Question :** pourquoi `RESTORE VERIFYONLY` ne remplace-t-il pas une restauration de preuve ?

---

# Mission 5 — Récupérer une donnée supprimée

## Incident

> La commande `CMD-1005`, montant 9 800, a été supprimée. La copie restaurée existe. Récupérez uniquement cette ligne.

```powershell
.\scripts\04_Recuperer_Apres_Incident.ps1 -Reference 'CMD-1005'
```

Le script vérifie la commande, simule sa suppression, affiche le compteur, puis recopie seulement la ligne manquante depuis `PowerShellLabDB_Restore`.

Refaire le scénario avec une autre valeur de paramètre :

```powershell
.\scripts\04_Recuperer_Apres_Incident.ps1 -Reference 'CMD-1003'
```

**Capture 07 :** avant incident, compteur après suppression et ligne récupérée.

**Question :** quel avantage apporte le paramètre `-Reference` par rapport à une valeur codée en dur ?

---

# Mission 6 — Créer et tester un accès en lecture seule

## Ticket reçu

> L’analyste doit lire les commandes, mais ne doit jamais écrire. Prouvez les deux comportements.

```powershell
.\scripts\05_Creer_Login_Utilisateur.ps1
```

Le script crée le login et le user, ajoute `db_datareader`, ouvre une connexion SQL avec ce login, exécute un `SELECT`, puis tente un `INSERT` qui doit échouer. Le `try/catch` transforme ce refus attendu en test réussi.

Résultat attendu :

```text
CommandesVisibles : 5
Controle valide : SELECT autorise, INSERT refuse.
```

Le mot de passe en clair est exclusivement pédagogique. Un secret réel doit provenir d’un coffre ou d’une saisie sécurisée.

**Capture 08 :** lecture réussie et écriture refusée.

---

# Mission 7 — Automatiser les sauvegardes avec prévisualisation

## Ticket reçu

> Créez une commande réutilisable pour une ou plusieurs bases. Elle doit prévisualiser avant toute écriture.

Prévisualiser :

```powershell
.\scripts\06_Sauvegarder_Bases_Utilisateur.ps1
```

Exécuter sur la base du laboratoire :

```powershell
.\scripts\06_Sauvegarder_Bases_Utilisateur.ps1 -Executer
```

Le cœur du traitement est une boucle PowerShell :

```powershell
foreach ($database in $databases) {
    $name = [string]$database.name
    $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    # composer le chemin puis appeler Invoke-LabSql
}
```

L’option suivante couvrirait toutes les bases utilisateur en ligne :

```powershell
.\scripts\06_Sauvegarder_Bases_Utilisateur.ps1 `
    -ToutesLesBases `
    -Executer
```

Ne pas la lancer en classe si le volume des autres bases est inconnu.

**Capture 09 :** prévisualisation puis sauvegarde réelle.

---

# Mission 8 — Analyser le journal d’erreurs avec le pipeline

## Ticket reçu

> Extrayez dix erreurs récentes, exportez-les et regroupez-les par processus.

```powershell
.\scripts\07_Lire_Journal_Erreurs.ps1
```

Le script combine `Invoke-Sqlcmd`, `Select-Object -First 10`, `Export-Csv`, `Group-Object` et `Sort-Object`.

Réimporter le CSV :

```powershell
Import-Csv '.\sortie\10_dernieres_lignes_erreur.csv' |
    Format-Table -Wrap
```

Rechercher les échecs de connexion :

```powershell
Import-Csv '.\sortie\10_dernieres_lignes_erreur.csv' |
    Where-Object Text -match '18456|Login failed'
```

**Capture 10 :** une erreur significative et le regroupement par processus.

---

# Mission 9 — Produire un rapport d’exploitation

## Ticket reçu

> Chaque matin, l’exploitation veut l’état, le modèle de récupération, la taille et la dernière sauvegarde complète de chaque base, en texte et CSV.

```powershell
.\scripts\08_Generer_Rapport_SQL.ps1
```

Examiner les fichiers :

```powershell
Get-ChildItem '.\sortie\Rapport_SQL_*' |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 2 Name, Length, LastWriteTime
```

Trouver les bases sans sauvegarde complète connue :

```powershell
$rapportCsv = Get-ChildItem '.\sortie\Rapport_SQL_*.csv' |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

Import-Csv $rapportCsv.FullName |
    Where-Object { [string]::IsNullOrWhiteSpace($_.DerniereSauvegardeComplete) } |
    Select-Object BaseDeDonnees, Etat, TailleMo
```

**Capture 11 :** rapport texte ou objets réimportés du CSV.

---

# Mission 10 — Planifier et contrôler l’exécution

## Ticket reçu

> Produisez le rapport chaque jour à 03:00, lancez la tâche immédiatement pour la recette et prouvez la création d’un nouveau fichier.

```powershell
.\scripts\09_Planifier_Rapport.ps1 -TesterMaintenant
```

Contrôler les objets de la tâche :

```powershell
Get-ScheduledTask -TaskName 'SQL2022_Lab_PowerShell_Report' |
    Select-Object TaskName, State, Author

Get-ScheduledTaskInfo -TaskName 'SQL2022_Lab_PowerShell_Report' |
    Select-Object LastRunTime, LastTaskResult, NextRunTime
```

`LastTaskResult = 0` indique une exécution réussie.

Pour une production centrée SQL Server, SQL Server Agent est généralement préférable. La tâche Windows sert ici à travailler l’automatisation PowerShell du support.

**Capture 12 :** tâche, dernier résultat et nouveau rapport.

---

# Défi autonome — Construire un Health Check PowerShell

Réaliser :

```text
exercices\TP_Autonome_HealthCheck.md
```

La correction, à consulter après la tentative, est :

```text
scripts\10_Correction_HealthCheck.ps1
```

---

# Nettoyage — Remettre le laboratoire à zéro

```powershell
.\scripts\99_Nettoyer_Atelier.ps1
```

Le nettoyage supprime uniquement les deux bases du labo, le login, la tâche, les sauvegardes `PowerShellLabDB_*.bak` et le dossier `sortie`.

Résultat attendu :

```text
Nettoyage termine : environnement remis a zero.
```

Relancer immédiatement le nettoyage : il doit réussir une seconde fois, ce qui démontre sa rejouabilité.

---

# Diagnostic des problèmes fréquents

| Symptôme | Vérification PowerShell | Correction |
|---|---|---|
| `Invoke-Sqlcmd` introuvable | `Get-Module -ListAvailable SqlServer` | installer le module pour `CurrentUser` |
| Erreur 26 | connexion directe au nom connu | utiliser `DESKTOP-463V422\FIRST` |
| Découverte vide | lancer `02_Decouvrir_Instances.ps1` | distinguer découverte et disponibilité |
| Accès au service refusé | `Get-Service 'MSSQL$FIRST'` | ouvrir PowerShell en administrateur |
| Script bloqué | `Get-ExecutionPolicy -List` | appliquer `RemoteSigned` à `CurrentUser` |
| CSV rejeté | lire les erreurs et numéros de lignes | corriger le fichier, puis relancer |
| Sauvegarde refusée | contrôler le chemin retourné par SQL | utiliser le dossier de l’instance |
| Restauration impossible | `RESTORE FILELISTONLY` | construire les clauses `MOVE` |
| INSERT refusé | comportement attendu du lecteur | conserver `db_datareader` |
| Tâche sans rapport | `Get-ScheduledTaskInfo` | contrôler identité, action et chemin |

# Grille de réussite

| Critère | Points |
|---|---:|
| Prérequis et inventaire interprétés | 2 |
| Services contrôlés sans interruption | 2 |
| CSV valide importé et fichier invalide rejeté | 4 |
| Sauvegarde et restauration prouvées | 4 |
| Donnée supprimée récupérée | 2 |
| Lecture autorisée et écriture refusée | 3 |
| Journal analysé avec le pipeline | 2 |
| Rapport et tâche planifiée validés | 3 |
| Health Check autonome fonctionnel | 4 |
| Nettoyage complet et rejouable | 2 |
| **Total** | **28** |

# Messages clés

1. PowerShell administre SQL Server en manipulant des objets, pas seulement du texte.
2. `-AbortOnError` et `-ErrorAction Stop` rendent les erreurs exploitables.
3. Une découverte vide n’est pas une preuve d’indisponibilité.
4. Une sauvegarde est crédible après contrôle et restauration de preuve.
5. Les scripts valident les entrées avant de modifier SQL Server.
6. Les paramètres rendent un script réutilisable.
7. `try/catch` distingue une erreur attendue d’une panne réelle.
8. L’automatisation inclut les preuves, codes retour et contrôles.
9. Le nettoyage fait partie du scénario.

