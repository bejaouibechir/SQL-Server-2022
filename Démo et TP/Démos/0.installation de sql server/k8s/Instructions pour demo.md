Voici uniquement la succession des commandes qui ont mené au succès, dans l'ordre chronologique, sous PowerShell.

## **1. Vérifier Kubernetes**

```
# Vérifier le fonctionnement du cluster
kubectl get nodes -o wide

# Vérifier la classe de stockage
kubectl get storageclass
```

## **2. Déployer SQL Server**

```
# Créer le Secret
kubectl apply -f secret.yaml

# Créer les services Headless et NodePort
kubectl apply -f service.yaml

# Créer le StatefulSet
kubectl apply -f statefulset.yaml

# Vérifier les pods
kubectl get pods
```

## **3. Diagnostiquer l'erreur ImagePullBackOff**

```
# Identifier la cause de l'échec
kubectl describe pod mssql-0
```

L'image `2022-CU28-ubuntu-22.04` était introuvable.

```
# Récupérer les tags disponibles dans le registre Microsoft
$images = Invoke-RestMethod "https://mcr.microsoft.com/v2/mssql/server/tags/list"

# Filtrer les images SQL Server 2022
$images.tags | Where-Object { $_ -like "2022-*ubuntu-22.04" }
```

Après correction de l'image dans `statefulset.yaml` :

```
# Appliquer le manifeste corrigé
kubectl apply -f statefulset.yaml

# Recréer le pod en échec
kubectl delete pod mssql-0

# Observer le démarrage des pods
kubectl get pods -w
```

Résultat obtenu :

```
NAME      READY   STATUS    RESTARTS
mssql-0   1/1     Running   0
mssql-1   1/1     Running   0
```

```
# Identifier le tag exact de l'image finalement utilisée
kubectl get statefulset mssql -o jsonpath='{.spec.template.spec.containers[0].image}'
```

La version SQL confirmée est CU27-GDR, build `16.0.4305.5`. Le tag exact finalement utilisé reste à confirmer avec cette dernière commande.

## **4. Vérifier SQL Server depuis le pod**

```
# Se connecter directement à SQL Server dans le pod
kubectl exec -it mssql-0 -- /opt/mssql-tools18/bin/sqlcmd -S 127.0.0.1,1433 -U sa -C
```

Saisir le mot de passe `SqlServer2022@Lab`.

```
-- Vérifier la version et le nom du serveur
SELECT @@VERSION, @@SERVERNAME;
GO

EXIT
```

## **5. Diagnostiquer le problème réseau**

```
# Vérifier les services Kubernetes
kubectl get svc

# Vérifier l'accessibilité du NodePort
Test-NetConnection 172.17.0.2 -Port 30330
```

Le test a échoué, car l'adresse interne du nœud n'était pas accessible directement depuis Windows.

## **6. Créer les tunnels port-forward**

**Terminal PowerShell 1 :**

```
# Exposer la première instance SQL Server
kubectl port-forward --address 127.0.0.1 pod/mssql-0 15330:1433
```

**Terminal PowerShell 2 :**

```
# Exposer la deuxième instance SQL Server
kubectl port-forward --address 127.0.0.1 pod/mssql-1 15331:1433
```

## **7. Vérifier les tunnels**

**Terminal PowerShell 3 :**

```
# Vérifier que les ports sont en écoute
Get-NetTCPConnection -LocalPort 15330 -State Listen
Get-NetTCPConnection -LocalPort 15331 -State Listen

# Vérifier la connectivité TCP
Test-NetConnection 127.0.0.1 -Port 15330
Test-NetConnection 127.0.0.1 -Port 15331
```

Résultat attendu :

```
TcpTestSucceeded : True
```

## **8. Se connecter depuis SSMS**

| Paramètre                | Instance 1                | Instance 2                |
| ------------------------ | ------------------------- | ------------------------- |
| Server name              | `127.0.0.1,15330`         | `127.0.0.1,15331`         |
| Authentication           | SQL Server Authentication | SQL Server Authentication |
| Login                    | `sa`                      | `sa`                      |
| Password                 | `SqlServer2022@Lab`       | `SqlServer2022@Lab`       |
| Encryption               | Optional                  | Optional                  |
| Trust server certificate | Coché                     | Coché                     |

## **9. Conclusion**

Les trois corrections déterminantes ont été :

- Remplacer le tag Docker introuvable par une image SQL Server 2022 valide.
- Utiliser `kubectl port-forward` directement sur les pods.
- Utiliser l'adresse `127.0.0.1` avec les ports `15330` et `15331`, et les paramètres de connexion SSMS indiqués ci-dessus.

Aucune utilisation de `socat`, de `netsh portproxy` ou de LoadBalancer n'a été nécessaire.