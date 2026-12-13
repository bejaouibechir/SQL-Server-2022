# Fiche formateur — Atelier PowerShell pour SQL Server 2022

## Positionnement

Le sujet central est **l’administration de SQL Server avec PowerShell**. Ne pas transformer la séance en cours de T-SQL : faire verbaliser les objets, propriétés, pipelines, paramètres, boucles, fonctions, erreurs et fichiers employés par PowerShell pour piloter SQL Server.

## Déroulé conseillé

| Séquence | Durée | Point pédagogique |
|---|---:|---|
| Introduction et prérequis | 15 min | module, aide, objets et pipeline |
| Inventaire et services | 25 min | diagnostic sans action risquée |
| Base et import CSV | 35 min | validation et rejouabilité |
| Sauvegarde et incident | 35 min | orchestration et preuve de restauration |
| Sécurité | 20 min | test positif et test négatif |
| Journal, rapport, tâche | 30 min | automatisation et sorties |
| TP autonome | 25 min | réinvestissement |
| Nettoyage et synthèse | 10 min | environnement rejouable |

## Démonstrations à ne pas accélérer

1. Afficher les propriétés d’un service avec `Get-Member`.
2. Comparer `Select-Object` et `Format-Table`.
3. Exécuter deux fois l’import valide pour prouver l’idempotence.
4. Exécuter le CSV invalide et faire lire chaque erreur.
5. Montrer qu’une découverte vide peut coexister avec une connexion directe réussie.
6. Montrer le `.bak`, puis la restauration de preuve.
7. Faire constater le succès du SELECT et le refus de l’INSERT.
8. Ouvrir le CSV du journal et le JSON du Health Check.
9. Contrôler `LastTaskResult` après lancement de la tâche.
10. Exécuter deux fois le nettoyage.

## Questions à poser

- Pourquoi conserver les résultats sous forme d’objets ?
- Pourquoi `Format-Table` doit-il rester à la fin d’un pipeline ?
- Pourquoi une culture invariante pour un montant CSV ?
- Pourquoi arrêter tout l’import si une seule ligne est invalide ?
- Pourquoi restaurer réellement une sauvegarde ?
- Pourquoi un refus d’écriture est-il ici un test réussi ?
- Quelle différence entre automatiser une action et vérifier son résultat ?

## Erreurs attendues

| Erreur | Traitement pédagogique |
|---|---|
| CSV invalide | attendue ; corriger les données, pas la validation |
| INSERT refusé | attendu ; le `catch` doit le reconnaître |
| Découverte vide | acceptable ; expliquer les dépendances |
| Connexion directe impossible | bloquante ; vérifier instance et service |
| Tâche sans rapport | bloquante ; vérifier compte, action et chemin |

## Captures à intégrer

1. prérequis et version 16.x ;
2. bases regroupées par modèle de récupération ;
3. services et `WhatIf` ;
4. cinq commandes importées ;
5. rejet du CSV invalide ;
6. sauvegarde et restauration ;
7. récupération de `CMD-1005` ;
8. SELECT autorisé et INSERT refusé ;
9. sauvegarde prévisualisée puis exécutée ;
10. journal groupé ;
11. rapport texte et CSV ;
12. tâche et code retour zéro ;
13. JSON du Health Check ;
14. nettoyage final.

## Règles de sécurité

- ne jamais retirer `-WhatIf` du redémarrage pendant la séance ;
- ne pas sauvegarder toutes les bases si leur volume est inconnu ;
- rappeler que le mot de passe en clair est uniquement pédagogique ;
- ne pas présenter `TrustServerCertificate` comme modèle de production ;
- lancer le nettoyage avant et après chaque groupe.

