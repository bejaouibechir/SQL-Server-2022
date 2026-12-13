# Atelier — Diagnostiquer et résoudre un conflit de permissions

## Fiche de l'atelier

| Élément | Description |
| --- | --- |
| Durée | 35 à 45 minutes |
| Niveau | Intermédiaire |
| Instance | SQL Server 2022 |
| Base | `AdventureWorks2022` |
| Schéma isolé | `ConflitLab` |
| User de test | `UserApplicationVentes` |

Cet atelier ne nécessite aucune capture d'écran.

## Objectifs

- reproduire un incident avec `EXECUTE AS` sans utiliser un vrai compte métier ;
- distinguer permission effective et source explicite de la permission ;
- inventorier les rôles directs et imbriqués ;
- retrouver un `DENY` responsable dans les vues de catalogue ;
- mesurer le rayon d'impact avant toute correction ;
- appliquer la modification la plus ciblée dans une transaction ;
- valider le parcours métier et le moindre privilège ;
- nettoyer complètement l'environnement.

## Incident simulé

L'application de ventes doit consulter les clients et les commandes. Son user possède le rôle métier adéquat, mais il a été ajouté par erreur à un rôle restrictif.

```text
UserApplicationVentes
    ├── RoleMetierLecture
    │      └── GRANT SELECT ON SCHEMA::ConflitLab
    └── RoleRestrictionCommandes      ← appartenance fautive
           └── DENY SELECT ON ConflitLab.Commandes
```

Conséquence : la consultation des clients réussit, mais celle des commandes échoue.

## Parcours de l'atelier

### 1. Préparer le conflit

Exécuter intégralement :

```text
01_Preparer_Conflit.sql
```

Le script crée un schéma isolé, deux tables, un user sans login et deux rôles contradictoires. Il refuse de continuer si des objets de l'atelier existent déjà.

### 2. Reproduire avant de corriger

Exécuter :

```text
02_Diagnostiquer_Conflit.sql
```

Le premier test doit montrer :

- lecture de `ConflitLab.Clients` réussie ;
- lecture de `ConflitLab.Commandes` refusée avec l'erreur 229 ;
- restauration du contexte par `REVERT`.

Ne jamais modifier les permissions avant d'avoir reproduit précisément le parcours métier défaillant.

### 3. Mesurer les droits effectifs

Le script utilise :

```sql
-- Exécute ce lot T-SQL pour réaliser l'action décrite dans cette étape.
HAS_PERMS_BY_NAME(
    N'ConflitLab.Commandes', N'OBJECT', N'SELECT'
)
```

Résultat attendu :

| Test | Valeur |
| --- | ---: |
| `PeutLireClients` | 1 |
| `PeutLireCommandes` | 0 |
| `PeutModifierCommandes` | 0 |

`sys.fn_my_permissions` affiche les permissions effectives accordées, mais n'explique pas à lui seul l'origine du refus.

### 4. Cerner la source du conflit

Le diagnostic associe trois informations :

1. les rôles directs et imbriqués de l'utilisateur ;
2. les `GRANT` et `DENY` explicites de chaque principal ;
3. les membres du rôle que l'on envisage de modifier.

Le résultat doit faire apparaître :

| Source | État | Portée |
| --- | --- | --- |
| `RoleMetierLecture` | `GRANT SELECT` | schéma `ConflitLab` |
| `RoleRestrictionCommandes` | `DENY SELECT` | objet `ConflitLab.Commandes` |

Le `DENY` hérité du second rôle explique le refus.

### 5. Choisir la correction la moins risquée

Trois corrections seraient techniquement possibles :

| Action | Risque |
| --- | --- |
| `REVOKE` du `DENY` sur le rôle | ouvre l'accès à tous les membres du rôle |
| nouveau `GRANT` direct au user | inefficace face au `DENY` |
| retrait de l'appartenance fautive | correction ciblée, sans modifier le rôle partagé |

La troisième solution est retenue :

```sql
-- Crée le rôle ou gère ses membres afin de regrouper les autorisations.
ALTER ROLE RoleRestrictionCommandes
DROP MEMBER UserApplicationVentes;
```

### 6. Corriger et valider dans une transaction

Exécuter :

```text
03_Resoudre_Conflit_Sans_Impact.sql
```

Le script :

1. ouvre une transaction ;
2. retire uniquement l'appartenance fautive ;
3. rejoue les lectures métier ;
4. vérifie que `UPDATE` reste interdit ;
5. valide par `COMMIT` si tous les tests réussissent ;
6. exécute `ROLLBACK` en cas d'erreur.

Résultat attendu après correction :

| Test | Valeur |
| --- | ---: |
| `PeutLireClients` | 1 |
| `PeutLireCommandes` | 1 |
| `PeutModifierCommandes` | 0 |

Le `DENY` reste attaché à `RoleRestrictionCommandes` pour ses autres membres éventuels : le processus métier concerné est restauré sans élargissement global des droits.

## Méthode opérationnelle en cas d'incident réel

### Détecter

- relever l'identité, la base, l'objet, l'action et l'erreur exacte ;
- reproduire avec `EXECUTE AS` sur une session dédiée ;
- contrôler le droit effectif avec `HAS_PERMS_BY_NAME`.

### Déterminer

- inventorier les rôles directs, imbriqués et groupes Windows ;
- rechercher les permissions dans `sys.database_permissions` ;
- vérifier les portées base, schéma, objet et colonne ;
- identifier précisément le `GRANT` ou le `DENY` responsable.

### Cerner l'impact

- lister tous les membres du rôle concerné ;
- vérifier les autres objets couverts par la permission ;
- identifier les parcours métier dépendants ;
- préparer un retour arrière avant la modification.

### Résoudre sans affecter le métier

- préférer la correction la plus étroite ;
- éviter un `GRANT` large accordé dans l'urgence ;
- tester lecture et écriture, y compris les actions qui doivent rester interdites ;
- effectuer la correction dans une transaction lorsque c'est possible ;
- documenter la cause, la modification et les contrôles réalisés.

## Bonnes pratiques préventives

- attribuer les permissions à des rôles métier, pas directement aux users ;
- séparer les rôles d'autorisation des rôles de restriction ;
- limiter et documenter les `DENY` ;
- nommer les rôles selon leur intention fonctionnelle ;
- surveiller les changements d'appartenance aux rôles ;
- maintenir des tests automatisés des parcours critiques ;
- ne jamais tester avec `sysadmin`, qui contourne les contrôles habituels.

## Nettoyage et retour à l'état initial

Exécuter avec un compte administrateur :

```text
04_Nettoyer_Atelier.sql
```

Le nettoyage supprime :

1. les appartenances aux rôles ;
2. le user et les deux rôles ;
3. les deux tables ;
4. le schéma `ConflitLab`.

Les trois requêtes finales doivent retourner zéro ligne. Aucun objet initial d'AdventureWorks2022 n'est modifié.

## Message clé

**Un conflit se résout en identifiant sa source et son rayon d'impact, puis en appliquant la correction la plus ciblée tout en retestant les opérations autorisées et interdites.**
