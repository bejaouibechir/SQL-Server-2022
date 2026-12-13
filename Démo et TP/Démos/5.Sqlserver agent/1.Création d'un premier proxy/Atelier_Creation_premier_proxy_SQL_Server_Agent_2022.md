# Atelier 1 — Création d’un premier proxy SQL Server Agent

## Objectif

Créer un proxy pour le sous-système **CmdExec**, exécuter un job sous une identité Windows dédiée et vérifier l’identité réellement utilisée.

```text
Compte Windows → Credential → Proxy → Étape CmdExec → Fichier de preuve
```

## 1. Créer le compte Windows

Dans **Paramètres > Comptes > Autres utilisateurs**, créer le compte local suivant avec un mot de passe :

```text
SQLAgentProxyLab
```

Ne pas ajouter ce compte au groupe Administrateurs et ne pas afficher son mot de passe dans les captures.

![Compte Windows local créé](captures/01-compte-windows.png)

## 2. Préparer le dossier de sortie

Créer le dossier :

```text
C:\SQLAgentProxyLab
```

Dans **Propriétés > Sécurité**, ajouter `SQLAgentProxyLab` et lui accorder l’autorisation **Modification**.

![Autorisation Modification sur le dossier](captures/02-droits-dossier.png)

## 3. Créer le credential

Dans SSMS, développer **Security > Credentials**, puis choisir **New Credential**.

Renseigner :

- **Credential name** : `CRED_SQLAgent_CmdExec`
- **Identity** : `DESKTOP-463V422\SQLAgentProxyLab`
- **Password** : mot de passe du compte Windows
- **Confirm password** : confirmation du mot de passe

![Création du credential](captures/03-credential.png)

Valider avec **OK**.

## 4. Créer le proxy CmdExec

Sous **SQL Server Agent > Proxies**, choisir **New Proxy** et renseigner :

- **Proxy name** : `PROXY_CmdExec_Lab`
- **Credential name** : `CRED_SQLAgent_CmdExec`
- **Active to the following subsystems** : `Operating system (CmdExec)`

![Configuration du proxy CmdExec](captures/04-proxy-cmdexec.png)

Valider avec **OK**. Le proxy apparaît sous **Operating System (CmdExec)**.

![Proxy CmdExec créé](captures/05-proxy-cree.png)

## 5. Créer le job de test

Sous **SQL Server Agent > Jobs**, créer un job avec les paramètres suivants :

- **Name** : `LAB - Tester le proxy CmdExec`
- **Owner** : compte Windows actuel
- **Enabled** : coché

Dans **Steps**, créer une étape :

- **Step name** : `Écrire l’identité du proxy`
- **Type** : `Operating system (CmdExec)`
- **Run as** : `PROXY_CmdExec_Lab`
- **Process exit code of a successful command** : `0`
- **Command** :

```cmd
cmd.exe /c "whoami.exe > C:\SQLAgentProxyLab\proxy_identity.txt"
```

![Étape CmdExec exécutée par le proxy](captures/06-etape-cmdexec.png)

Dans **Advanced**, conserver :

- **On success action** : `Quit the job reporting success`
- **On failure action** : `Quit the job reporting failure`

![Actions de réussite et d’échec](captures/07-actions-etape.png)

Valider l’étape, puis le job.

## 6. Exécuter le job

Faire un clic droit sur `LAB - Tester le proxy CmdExec`, choisir **Start Job at Step**, puis lancer l’exécution.

Le job et son étape doivent se terminer avec l’état **Success**.

![Exécution réussie du job](captures/08-job-reussi.png)

## 7. Vérifier l’identité utilisée

Ouvrir le fichier :

```text
C:\SQLAgentProxyLab\proxy_identity.txt
```

Le contenu attendu est :

```text
desktop-463v422\sqlagentproxylab
```

![Identité Windows utilisée par le proxy](captures/09-identite-proxy.png)

## Résultat attendu

Le job s’exécute avec succès sous l’identité Windows associée au proxy. Le fichier généré prouve que l’étape CmdExec n’a pas utilisé directement le compte de service SQL Server Agent.
