#!/usr/bin/env bash
# Provisioning du nœud lyra-master : control-plane k3s + Helm + CLI ArgoCD.
# ArgoCD lui-même n'est PAS installé ici : son installation dans le cluster
# est le contenu pédagogique du TP2 — la provision ne fait que préparer les
# outils nécessaires pour l'exécuter.
set -euo pipefail

MASTER_IP="192.168.56.10"
TOKEN_FILE="/vagrant/.vagrant-provision/node-token"

if [ ! -f /etc/rancher/k3s/k3s.yaml ]; then
  echo ">>> [master] Installation de k3s (control-plane)"
  curl -sfL https://get.k3s.io | \
    INSTALL_K3S_EXEC="--write-kubeconfig-mode 644 --node-ip ${MASTER_IP} --tls-san ${MASTER_IP} --flannel-iface eth1" \
    sh -
else
  echo ">>> [master] k3s déjà installé, on continue"
fi

echo ">>> [master] Attente que le nœud control-plane soit prêt"
for i in $(seq 1 30); do
  if k3s kubectl get nodes >/dev/null 2>&1; then break; fi
  sleep 2
done

echo ">>> [master] Partage du jeton de jonction pour lyra-worker"
cp /var/lib/rancher/k3s/server/node-token "${TOKEN_FILE}"
chmod 644 "${TOKEN_FILE}"

echo ">>> [master] Exposer KUBECONFIG pour l'utilisateur vagrant"
echo 'export KUBECONFIG=/etc/rancher/k3s/k3s.yaml' >> /home/vagrant/.bashrc

echo ">>> [master] Installation de Helm"
if ! command -v helm >/dev/null 2>&1; then
  curl -s https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

echo ">>> [master] Installation du CLI ArgoCD"
if ! command -v argocd >/dev/null 2>&1; then
  ARGOCD_VERSION=$(curl -s https://api.github.com/repos/argoproj/argo-cd/releases/latest | jq -r .tag_name)
  curl -sSL -o /usr/local/bin/argocd "https://github.com/argoproj/argo-cd/releases/download/${ARGOCD_VERSION}/argocd-linux-$(dpkg --print-architecture)"
  chmod +x /usr/local/bin/argocd
fi

echo ">>> [master] Terminé — kubectl, helm et argocd (CLI) sont prêts. kubectl get nodes affichera lyra-worker dès qu'il aura rejoint le cluster."
