# Rapport de validation — Atelier PowerShell SQL Server 2022

Date : 11 décembre 2026

## Environnement réel

- Instance : `DESKTOP-463V422\FIRST`
- SQL Server : `16.0.1000.6`, Developer Edition 64 bits
- Module : `SqlServer 22.3.0`
- Moteurs contrôlés : PowerShell 7.6.9 et Windows PowerShell 5.1.26100.10248

## Validation fonctionnelle

| Scénario | Résultat obtenu |
|---|---|
| Prérequis et connexion | version majeure 16 confirmée |
| Inventaire | instance, authentification et bases affichées |
| Découverte | liste vide acceptée ; connexion directe réussie |
| Services | moteur et agent lus ; redémarrage seulement simulé |
| Création de base | `PowerShellLabDB` et `dbo.Commande` créées |
| Import CSV valide | cinq commandes, total `15466.55` |
| Rejouabilité import | seconde exécution sans doublon |
| CSV invalide | quatre anomalies détectées ; aucune ligne envoyée |
| Sauvegarde | `COPY_ONLY`, compression, checksum et `VERIFYONLY` réussis |
| Restauration | `PowerShellLabDB_Restore`, cinq commandes |
| Incident | `CMD-1005` puis `CMD-1003` récupérées séparément |
| Moindre privilège | SELECT réussi ; INSERT refusé et reconnu par `catch` |
| Sauvegarde en boucle | prévisualisation puis sauvegarde réelle réussies |
| Journal | dix entrées exportées et regroupées par processus |
| Rapport | texte et CSV générés avec taille et dernière sauvegarde |
| Planification | tâche exécutée ; nouveau rapport ; code retour zéro |
| Health Check | rapport JSON produit ; quinze bases contrôlées |
| Nettoyage | exécuté deux fois sans erreur |

## Corrections issues des tests

1. Le chemin CSV par défaut a été calculé dans le corps du script, car `$PSScriptRoot` n’est pas utilisable dans une valeur de paramètre par défaut sous Windows PowerShell 5.1.
2. Le littéral décimal `0m` a été remplacé par `[decimal]$amount = 0` pour assurer la compatibilité 5.1.
3. Le test de tâche attend désormais jusqu’à 60 secondes, contrôle son état, son code retour et l’horodatage du rapport produit.
4. Les scripts sont enregistrés avec du texte ASCII pour éviter les problèmes de lecture UTF-8 sans BOM sous PowerShell 5.1.

## Contrôle après nettoyage

- `PowerShellLabDB` : absente ;
- `PowerShellLabDB_Restore` : absente ;
- `PS_Lab_Login` : absent ;
- `SQL2022_Lab_PowerShell_Report` : absente ;
- `PowerShellLabDB_*.bak` : aucun fichier ;
- dossier `sortie` : absent.

