# TP autonome — Health Check SQL Server avec PowerShell

## Contexte

Le responsable d’exploitation souhaite lancer un contrôle rapide avant une maintenance. Il veut un script PowerShell réutilisable et un fichier JSON exploitable par un autre outil.

## Travail demandé

Créer `Mon_HealthCheck.ps1` avec ce paramètre :

```powershell
param(
    [string]$ServerInstance = 'DESKTOP-463V422\FIRST'
)
```

Le script doit :

1. importer le module `SqlServer` avec arrêt sur erreur ;
2. dériver le nom du service moteur à partir du nom d’instance ;
3. récupérer l’état et le type de démarrage du service ;
4. interroger les bases avec `Invoke-Sqlcmd` ;
5. identifier celles dont l’état diffère de `ONLINE` ;
6. construire un objet contenant date, instance, service et bases ;
7. afficher un résumé ;
8. exporter l’objet en JSON avec une profondeur suffisante ;
9. arrêter proprement le script si la connexion échoue.

## Contraintes

- ne pas utiliser de fichier texte intermédiaire ;
- conserver les objets jusqu’à l’affichage ou l’export ;
- utiliser `-AbortOnError` et `-ErrorAction Stop` ;
- ne modifier aucun service ni aucune base ;
- produire le JSON dans `sortie`.

## Recette

```powershell
.\Mon_HealthCheck.ps1
```

Puis :

```powershell
$rapport = Get-ChildItem '..\sortie\HealthCheck_*.json' |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

$controle = Get-Content $rapport.FullName -Raw | ConvertFrom-Json
$controle.InstanceSQL
$controle.ServiceMoteur
$controle.BasesNonOnline
```

Résultats attendus : instance `FIRST`, service `MSSQL$FIRST` en cours d’exécution, bases présentes et aucune modification SQL.

## Bonus

Ajouter `Verdict` :

- `OK` si le service est démarré et toutes les bases sont en ligne ;
- `A_CONTROLER` sinon.

La correction est `scripts\10_Correction_HealthCheck.ps1`.

