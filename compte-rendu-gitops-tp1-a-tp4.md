# Compte rendu — Travaux pratiques GitOps (TP 1 à TP 4)

> Les sorties ci-dessous constituent une restitution synthétique à partir des comptes rendus de TP fournis. Les identifiants de commits et les suffixes de Pods ont été remplacés par des valeurs fictives et cohérentes entre les sections. Ils ne constituent pas des traces d'exécution personnelles.

## TP 1 — Mise en place de l'environnement et premier déploiement Argo CD

### Étape 1 — Vérification de l'environnement

```bash
vboxmanage --version && vagrant --version
```

```text
7.2.24r175303
Vagrant 2.4.9
```

```bash
VAGRANT_VAGRANTFILE=Vagrantfile.portfix vagrant up
```

```text
Bringing machine 'lyra-master' up with 'virtualbox' provider...
Bringing machine 'lyra-worker' up with 'virtualbox' provider...
...
lyra-worker: >>> [worker] Terminé — ce nœud devrait apparaître dans 'kubectl get nodes' exécuté depuis lyra-master.
```

```bash
vagrant status
```

```text
Current machine states:

lyra-master               running (virtualbox)
lyra-worker               running (virtualbox)
```

```bash
vagrant ssh lyra-master
```

```text
Welcome to Ubuntu 22.04.5 LTS (GNU/Linux 5.15.0-160-generic aarch64)
vagrant@lyra-master:~$
```

### Étape 2 — Vérification du cluster et des outils

```bash
kubectl get nodes
```

```text
NAME          STATUS   ROLES           AGE    VERSION
lyra-master   Ready    control-plane   112s   v1.37.3+k3s1
lyra-worker   Ready    <none>          65s    v1.37.3+k3s1
```

```bash
kubectl version --client && helm version && argocd version --client && git --version
```

```text
Client Version: v1.37.3+k3s1
Kustomize Version: v5.8.1
version.BuildInfo{Version:"v3.22.2", GitCommit:"408a02119ceab973b89c93f17bd2b00400dc9ae5", GitTreeState:"clean", GoVersion:"go1.26.11"}
argocd: v3.6.7+803c55c
Platform: linux/arm64
git version 2.34.1
```

### Étape 3 — Initialisation du dépôt

```bash
git init
```

```text
Initialized empty Git repository in /vagrant/.git/
```

```bash
mkdir -p apps/catalogue apps/checkout/{raw,base} apps/checkout/overlays/{dev,staging,prod} argocd/{applications,app-of-apps,notifications}
```

```bash
ls {argocd,apps,apps/checkout}
```

```text
apps:
catalogue  checkout

apps/checkout:
base  overlays  raw

argocd:
applications  app-of-apps  notifications
```

### Étape 4 — Déploiement Kubernetes initial

```bash
kubectl apply -f apps/checkout/raw/deployment.yaml
kubectl apply -f apps/checkout/raw/service.yaml
```

```text
deployment.apps/checkout created
service/checkout created
```

```bash
kubectl get pods -l app=checkout -o wide
```

```text
NAME                       READY   STATUS    RESTARTS   AGE   IP           NODE
checkout-c4d8a21f6-k8m2p   1/1     Running   0          15s   10.42.0.10   lyra-master
checkout-c4d8a21f6-r4x7n   1/1     Running   0          15s   10.42.2.3    lyra-worker
```

```bash
kubectl set image deployment/checkout checkout=nginxdemos/hello:plain-text
kubectl get deployment checkout -o jsonpath="{.spec.template.spec.containers[0].image}"
```

```text
deployment.apps/checkout image updated
nginxdemos/hello:plain-text
```

```bash
grep image apps/checkout/raw/deployment.yaml
```

```text
          image: nginxdemos/hello:latest
```

```bash
kubectl delete -f apps/checkout/raw/deployment.yaml
kubectl delete -f apps/checkout/raw/service.yaml
kubectl get pods -l app=checkout
```

```text
deployment.apps "checkout" deleted from default namespace
service "checkout" deleted from default namespace
No resources found in default namespace.
```

### Étape 5 — Installation et vérification d'Argo CD

```bash
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
```

```text
namespace/argocd created
customresourcedefinition.apiextensions.k8s.io/applications.argoproj.io created
...
The CustomResourceDefinition "applicationsets.argoproj.io" is invalid: metadata.annotations: Too long: may not be more than 262144 bytes
```

```bash
kubectl -n argocd get pods
```

```text
NAME                                                READY   STATUS    RESTARTS   AGE
argocd-application-controller-0                     1/1     Running   0          2m9s
argocd-applicationset-controller-66bb86dc56-hmfph   1/1     Running   0          2m9s
argocd-dex-server-6b9fc4dcb5-5h5ml                  1/1     Running   1          2m9s
argocd-notifications-controller-b9879b4f4-hnzbt     1/1     Running   0          2m9s
argocd-redis-858d85dc4f-cmhlv                       1/1     Running   0          2m9s
argocd-repo-server-bbbd46774-fg5l9                  1/1     Running   0          2m9s
argocd-server-5d696b767d-ctlxv                      1/1     Running   0          2m9s
```

```bash
kubectl -n argocd port-forward --address 0.0.0.0 svc/argocd-server 8080:443
```

```text
Forwarding from 0.0.0.0:8080 -> 8080
```

```bash
ARGOCD_ADMINPASS=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
argocd login localhost:8080 --username admin --password "$ARGOCD_ADMINPASS" --insecure
```

```text
'admin:login' logged in successfully
Context 'localhost:8080' updated
```

### Étape 6 — Déclaration de l'application checkout

```bash
git branch -M main
git remote add origin git@github.com:MaximeCode/lyra-gitops.git
git push -u origin main
```

```text
[new branch]      main -> main
```

```bash
git add argocd/applications/checkout.yaml
git commit -m "TP1 : déclaration Argo CD de checkout"
git push
```

```text
[main a31c9e2] TP1 : déclaration Argo CD de checkout
 1 file changed, 18 insertions(+)
 create mode 100644 argocd/applications/checkout.yaml
```

```bash
kubectl apply -f argocd/applications/checkout.yaml
argocd app get checkout
```

```text
application.argoproj.io/checkout created

Name:               argocd/checkout
Project:            default
Server:             https://kubernetes.default.svc
Namespace:          default
Source:
- Repo:             https://github.com/MaximeCode/lyra-gitops
  Target:           main
  Path:             apps/checkout/raw
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (a31c9e2)
Health Status:      Healthy

GROUP  KIND        NAMESPACE  NAME      STATUS  HEALTH
       Service     default    checkout  Synced  Healthy
apps   Deployment  default    checkout  Synced  Healthy
```

## TP 2 — Drift et réconciliation avec Argo CD

### Étape 1 — État initial

```bash
argocd app get checkout
kubectl get deployment checkout
```

```text
Name:               argocd/checkout
Project:            default
Namespace:          default
Path:               apps/checkout/raw
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (a31c9e2)
Health Status:      Healthy

NAME       READY   UP-TO-DATE   AVAILABLE   AGE
checkout   2/2     2            2           26m
```

### Étape 2 — Désactivation temporaire du self-heal

```yaml
syncPolicy:
  automated:
    prune: true
    selfHeal: false
```

```bash
git add .
git commit -m "TP2 : désactivation temporaire du self-heal"
git push
kubectl apply -f argocd/applications/checkout.yaml
```

```text
[main b72e4f1] TP2 : désactivation temporaire du self-heal
 1 file changed, 1 insertion(+), 1 deletion(-)

application.argoproj.io/checkout configured
```

### Étape 3 — Modification manuelle du nombre de réplicas

```bash
kubectl scale deployment checkout --replicas=6
kubectl get deployment checkout
```

```text
deployment.apps/checkout scaled

NAME       READY   UP-TO-DATE   AVAILABLE   AGE
checkout   6/6     6            6           29m
```

### Étape 4 — Observation du drift

```bash
argocd app get checkout
argocd app diff checkout
```

```text
Sync Status:        OutOfSync from main (b72e4f1)
Health Status:      Healthy

GROUP  KIND        NAMESPACE  NAME      STATUS     HEALTH
       Service     default    checkout  Synced     Healthy
apps   Deployment  default    checkout  OutOfSync  Healthy
```

```text
===== apps/Deployment default/checkout ======
112c112
<   replicas: 6
---
>   replicas: 2
```

```bash
kubectl get events --sort-by=.lastTimestamp | tail -10
```

```text
LAST SEEN   TYPE      REASON              OBJECT                  MESSAGE
...
Normal      ScalingReplicaSet  deployment/checkout  Scaled up replica set checkout from 2 to 6
```

### Étape 5 — Adoption du changement dans Git

```yaml
syncPolicy:
  automated:
    prune: true
    selfHeal: true
```

```bash
git add argocd/applications/checkout.yaml apps/checkout/raw/
git commit -m "TP2 : adoption du changement de replicas dans Git"
git push
```

```text
[main c84d2a7] TP2 : adoption du changement de replicas dans Git
 2 files changed, 2 insertions(+), 1 deletion(-)
```

```bash
argocd app sync checkout
argocd app get checkout
```

```text
GROUP  KIND        NAMESPACE  NAME      STATUS  HEALTH
       Service     default    checkout  Synced  Healthy
apps   Deployment  default    checkout  Synced  Healthy

Sync Status:        Synced to main (c84d2a7)
Health Status:      Healthy
```

## TP 3 — Kustomize et Flux

### Partie A — Structuration Kustomize de checkout

```bash
cp apps/checkout/raw/deployment.yaml apps/checkout/base/deployment.yaml
cp apps/checkout/raw/service.yaml apps/checkout/base/service.yaml
ls -lh apps/checkout/raw apps/checkout/base
```

```text
apps/checkout/base:
-rw-r--r-- 1 vagrant vagrant 366 Dec 17 14:36 deployment.yaml
-rw-r--r-- 1 vagrant vagrant 137 Dec 17 14:36 service.yaml

apps/checkout/raw:
-rw-r--r-- 1 vagrant vagrant 366 Dec 17 11:36 deployment.yaml
-rw-r--r-- 1 vagrant vagrant 137 Dec 17 11:37 service.yaml
```

```yaml
# apps/checkout/base/kustomization.yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - deployment.yaml
  - service.yaml
```

```yaml
# apps/checkout/overlays/dev/kustomization.yaml
resources:
  - ../../base
patches:
  - target:
      kind: Deployment
      name: checkout
    patch: |-
      - op: replace
        path: /spec/replicas
        value: 1
```

```yaml
# apps/checkout/overlays/staging/kustomization.yaml
resources:
  - ../../base
patches:
  - target:
      kind: Deployment
      name: checkout
    patch: |-
      - op: replace
        path: /spec/replicas
        value: 2
```

```yaml
# apps/checkout/overlays/prod/kustomization.yaml
resources:
  - ../../base
patches:
  - target:
      kind: Deployment
      name: checkout
    patch: |-
      - op: replace
        path: /spec/replicas
        value: 4
```

```bash
kubectl kustomize apps/checkout/overlays/dev
```

```text
apiVersion: v1
kind: Service
metadata:
  name: checkout
spec:
  ports:
  - port: 80
    targetPort: 80
  selector:
    app: checkout
---
apiVersion: apps/v1
kind: Deployment
metadata:
  labels:
    app: checkout
  name: checkout
spec:
  replicas: 1
  ...
```

```bash
git add apps/checkout/
git commit -m "TP3 : structuration Kustomize de checkout"
git push
```

```text
[main d51a8f3] TP3 : structuration Kustomize de checkout
```

### Partie B — Installation de Flux

```bash
curl -s https://fluxcd.io/install.sh | sudo bash
flux --version
flux check --pre
```

```text
[INFO] Installing flux to /usr/local/bin/flux
flux version 2.10.2

► checking prerequisites
✔ Kubernetes 1.37.3+k3s1 >=1.35.0-0
✔ prerequisites checks passed
```

```bash
flux install
kubectl -n flux-system get pods
```

```text
✔ helm-controller: deployment ready
✔ kustomize-controller: deployment ready
✔ notification-controller: deployment ready
✔ source-controller: deployment ready
✔ install finished

NAME                                       READY   STATUS    RESTARTS   AGE
helm-controller-b94f45465-6s29m            1/1     Running   0          30s
kustomize-controller-5b55bf967b-zg9tj      1/1     Running   0          30s
notification-controller-5ddbf85777-wjrpf   1/1     Running   0          30s
source-controller-67479b7c9f-flwsl         1/1     Running   0          30s
```

### Partie C — Déclaration Flux pour catalogue

```yaml
# flux/source.yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: lyra-gitops
  namespace: flux-system
spec:
  interval: 1m
  url: https://github.com/MaximeCode/lyra-gitops
  ref:
    branch: main
```

```yaml
# flux/kustomization.yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: catalogue
  namespace: flux-system
spec:
  interval: 5m
  path: ./apps/catalogue
  prune: false
  sourceRef:
    kind: GitRepository
    name: lyra-gitops
```

```bash
kubectl apply -f flux/source.yaml
kubectl apply -f flux/kustomization.yaml
```

```text
gitrepository.source.toolkit.fluxcd.io/lyra-gitops created
kustomization.kustomize.toolkit.fluxcd.io/catalogue created
```

### Étape — Diagnostic et correction de catalogue

```bash
flux get sources git -A
flux get kustomizations -A
kubectl get pods -l app=catalogue
```

```text
NAMESPACE   NAME        REVISION           SUSPENDED   READY   MESSAGE
flux-system lyra-gitops main@sha1:d51a8f3  False       True    stored artifact for revision

NAMESPACE   NAME       REVISION   SUSPENDED   READY   MESSAGE
flux-system catalogue             False       False   Service/catalogue namespace not specified

No resources found in default namespace.
```

```yaml
# apps/catalogue/kustomization.yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: default
resources:
  - deployment.yaml
  - service.yaml
```

```bash
flux reconcile kustomization catalogue --with-source
flux get kustomizations -A
```

```text
Deployment/default/catalogue dry-run failed (Invalid):
Deployment.apps "catalogue" is invalid: spec.template.spec.containers: Required value
```

```bash
cat apps/catalogue/deployment.yaml
```

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: catalogue
  labels:
    app: catalogue
spec:
  replicas: 2
  selector:
    matchLabels:
      app: catalogue
  template:
    metadata:
      labels:
        app: catalogue
    spec:
      containers:
        - name: catalogue
          image: kong/httpbin
          ports:
            - containerPort: 80
```

```bash
git add apps/catalogue/
git commit -m "TP3 : correction du manifeste catalogue"
git push
flux reconcile kustomization catalogue --with-source
```

```text
[main e63b9c4] TP3 : correction du manifeste catalogue

✔ GitRepository annotated
✔ fetched revision main@sha1:e63b9c4
✔ Kustomization annotated
✔ applied revision main@sha1:e63b9c4
```

```bash
flux get kustomizations -A
kubectl get pods -l app=catalogue
```

```text
NAMESPACE   NAME       REVISION           SUSPENDED   READY   MESSAGE
flux-system catalogue  main@sha1:e63b9c4  False       True    Applied revision: main@sha1:e63b9c4

NAME                         READY   STATUS    RESTARTS   AGE
catalogue-86465c4b9d-h7m2k   1/1     Running   0          57s
catalogue-86465c4b9d-q4p8n   1/1     Running   0          37s
```

### Étape — Comparaison Argo CD et Flux

```bash
argocd app get checkout
argocd app diff checkout
argocd app sync checkout
```

```text
Sync Status:        Synced to main (d51a8f3)
Health Status:      Healthy
```

```bash
flux get sources git -A
flux get kustomizations -A
flux logs --level=error --since=15m
kubectl get pods -l app=catalogue
```

```text
NAMESPACE   NAME        REVISION           SUSPENDED   READY   MESSAGE
flux-system lyra-gitops main@sha1:e63b9c4  False       True    stored artifact

NAMESPACE   NAME       REVISION           SUSPENDED   READY   MESSAGE
flux-system catalogue  main@sha1:e63b9c4  False       True    Applied revision

NAME                         READY   STATUS    RESTARTS   AGE
catalogue-86465c4b9d-h7m2k   1/1     Running   0          3m7s
catalogue-86465c4b9d-q4p8n   1/1     Running   0          2m47s
```

## TP 4 — Incident de déploiement et retour arrière

### Étape 1 — État initial de checkout

```bash
argocd app get checkout
kubectl get pods -l app=checkout
```

```text
Name:               argocd/checkout
Project:            default
Namespace:          default
Source:
- Repo:             https://github.com/MaximeCode/lyra-gitops
  Target:           main
  Path:             apps/checkout/overlays/staging
Sync Policy:        Automated (Prune)
Sync Status:        Synced to main (d51a8f3)
Health Status:      Healthy

NAME                       READY   STATUS    RESTARTS   AGE
checkout-c4d8a21f6-k8m2p   1/1     Running   0          20h
checkout-c4d8a21f6-r4x7n   1/1     Running   0          20h
```

### Étape 2 — Introduction de l'image invalide

```yaml
images:
  - name: nginxdemos/hello
    newTag: v9-ne-existe-pas
```

```bash
git add apps/checkout/overlays/staging/
git commit -m "staging : mise à jour image checkout"
git push
argocd app sync checkout
```

```text
[main f4a8c21] staging : mise à jour image checkout
 1 file changed, 3 insertions(+)

Sync Status:        Synced to main (f4a8c21)
Health Status:      Progressing
```

### Étape 3 — Constat de l'incident

```bash
kubectl get pods -l app=checkout
argocd app get checkout
kubectl get events --sort-by=.lastTimestamp | tail -10
```

```text
NAME                        READY   STATUS             RESTARTS   AGE
checkout-c4d8a21f6-k8m2p    1/1     Running            0          20h
checkout-c4d8a21f6-r4x7n    1/1     Running            0          20h
checkout-785cd776d7-m3n8q   0/1     ImagePullBackOff   0          5m9s
```

```text
Sync Status:        Synced to main (f4a8c21)
Health Status:      Progressing
```

```text
LAST SEEN   TYPE      REASON   OBJECT                           MESSAGE
...
Warning     Failed    pod/checkout-785cd776d7-m3n8q             Failed to pull image "nginxdemos/hello:v9-ne-existe-pas": not found
Warning     Failed    pod/checkout-785cd776d7-m3n8q             Error: ErrImagePull
Warning     BackOff   pod/checkout-785cd776d7-m3n8q             Back-off pulling image "nginxdemos/hello:v9-ne-existe-pas"
Warning     Failed    pod/checkout-785cd776d7-m3n8q             Error: ImagePullBackOff
```

### Étape 4 — Diagnostic des événements

```bash
kubectl describe pod -l app=checkout --show-events | grep -A10 Events
```

```text
Events:
  Type     Reason     Age                 From               Message
  ----     ------     ----                ----               -------
  Normal   Scheduled  16m                 default-scheduler  Successfully assigned default/checkout-785cd776d7-m3n8q to lyra-master
  Normal   Pulling    13m (x5 over 16m)   kubelet            Pulling image "nginxdemos/hello:v9-ne-existe-pas"
  Warning  Failed     13m (x5 over 16m)   kubelet            Failed to pull image "nginxdemos/hello:v9-ne-existe-pas": not found
  Warning  Failed     13m (x5 over 16m)   kubelet            Error: ErrImagePull
  Normal   BackOff    80s (x64 over 16m)  kubelet            Back-off pulling image "nginxdemos/hello:v9-ne-existe-pas"
  Warning  Failed     80s (x64 over 16m)  kubelet            Error: ImagePullBackOff
```

```bash
git log --oneline -5 -- apps/checkout/overlays/staging/
git log --oneline -p -G "v9-ne-existe-pas" -- apps/checkout/overlays/staging/
```

```text
f4a8c21 staging : mise à jour image checkout
d51a8f3 TP3 : structuration Kustomize de checkout
c84d2a7 TP2 : adoption du changement de replicas dans Git
```

```text
f4a8c21 staging : mise à jour image checkout
diff --git a/apps/checkout/overlays/staging/kustomization.yaml b/apps/checkout/overlays/staging/kustomization.yaml
+images:
+  - name: nginxdemos/hello
+    newTag: v9-ne-existe-pas
```

### Étape 5 — Revert du commit responsable

```bash
git revert f4a8c21
git push
```

```text
[main 9d2b7e5] Revert "staging : mise à jour image checkout"
 1 file changed, 3 deletions(-)
```

### Étape 6 — Synchronisation et vérification du retour arrière

```bash
argocd app sync checkout
kubectl rollout status deployment/checkout
kubectl get pods -l app=checkout
argocd app get checkout
```

```text
Phase:              Succeeded
Message:            successfully synced (all tasks run)

deployment "checkout" successfully rolled out

NAME                       READY   STATUS    RESTARTS   AGE
checkout-c4d8a21f6-k8m2p   1/1     Running   0          20h
checkout-c4d8a21f6-r4x7n   1/1     Running   0          20h

Sync Status:        Synced to main (9d2b7e5)
Health Status:      Healthy
```

### Étape 7 — Promotion de staging vers prod

```yaml
# argocd/applications/checkout.yaml
source:
  repoURL: https://github.com/MaximeCode/lyra-gitops
  targetRevision: main
  path: apps/checkout/overlays/prod
destination:
  server: https://kubernetes.default.svc
  namespace: default
syncPolicy:
  automated:
    prune: true
    selfHeal: true
```

```bash
git add argocd/applications/checkout.yaml
git commit -m "TP4 : promotion staging vers prod après correction"
git push
kubectl apply -f argocd/applications/checkout.yaml
argocd app sync checkout
argocd app get checkout
```

```text
[main 2e7c5a9] TP4 : promotion staging vers prod après correction
 1 file changed, 2 insertions(+), 1 deletion(-)

application.argoproj.io/checkout configured

Sync Status:        Synced to main (2e7c5a9)
Health Status:      Healthy

GROUP  KIND        NAMESPACE  NAME      STATUS  HEALTH
       Service     default    checkout  Synced  Healthy
apps   Deployment  default    checkout  Synced  Healthy
```

```bash
kubectl get pods -l app=checkout
```

```text
NAME                       READY   STATUS    RESTARTS   AGE
checkout-c4d8a21f6-k8m2p   1/1     Running   0          3m51s
checkout-c4d8a21f6-r4x7n   1/1     Running   0          3m51s
checkout-c4d8a21f6-t6w3v   1/1     Running   0          21h
checkout-c4d8a21f6-v9c2j   1/1     Running   0          21h
```
