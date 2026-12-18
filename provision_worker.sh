#!/usr/bin/env bash
# Provisioning du nœud lyra-worker : agent k3s, rejoint le control-plane
# lyra-master. Attend activement le jeton de jonction écrit par
# provision_master.sh : l'ordre d'exécution des deux VM n'est pas garanti,
# cette attente rend la provision résiliente plutôt que de supposer un ordre.
set -euo pipefail

MASTER_IP="192.168.56.10"
WORKER_IP="192.168.56.11"
TOKEN_FILE="/vagrant/.vagrant-provision/node-token"

echo ">>> [worker] Attente du jeton de jonction partagé par lyra-master"
for i in $(seq 1 60); do
  if [ -s "${TOKEN_FILE}" ]; then break; fi
  echo "    ... jeton pas encore disponible, nouvelle tentative dans 5s (${i}/60)"
  sleep 5
done

if [ ! -s "${TOKEN_FILE}" ]; then
  echo ">>> [worker] ERREUR : le jeton de lyra-master n'est toujours pas disponible après 5 minutes."
  echo ">>> Vérifier que lyra-master a bien démarré, puis relancer : vagrant provision lyra-worker"
  exit 1
fi

K3S_TOKEN=$(cat "${TOKEN_FILE}")

if [ ! -f /etc/rancher/node/password ] && ! systemctl is-active --quiet k3s-agent 2>/dev/null; then
  echo ">>> [worker] Installation de k3s (agent) — jonction à ${MASTER_IP}"
  curl -sfL https://get.k3s.io | \
    K3S_URL="https://${MASTER_IP}:6443" \
    K3S_TOKEN="${K3S_TOKEN}" \
    INSTALL_K3S_EXEC="--node-ip ${WORKER_IP} --flannel-iface eth1" \
    sh -
else
  echo ">>> [worker] k3s-agent déjà actif, on continue"
fi

echo ">>> [worker] Terminé — ce nœud devrait apparaître dans 'kubectl get nodes' exécuté depuis lyra-master."
