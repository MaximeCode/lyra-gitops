#!/usr/bin/env bash
# Provisioning commun aux deux nœuds (lyra-master et lyra-worker) :
# paquets de base, Git, et préparation du dossier d'échange de jeton.
set -euo pipefail

echo ">>> [commun] Mise à jour des paquets et installation des outils de base"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl git jq apt-transport-https ca-certificates

echo ">>> [commun] Configuration de l'identité Git par défaut de la VM (modifiable ensuite par l'étudiant)"
git config --system user.name "Etudiant NOVARIS"
git config --system user.email "etudiant@lyra.local"

mkdir -p /vagrant/.vagrant-provision
chmod 777 /vagrant/.vagrant-provision

echo ">>> [commun] Terminé"
