# -----------------------------------------------------------------------------
# NOVARIS — Lab GitOps (module GOP, Coda Orléans)
# Un cluster Kubernetes (k3s) à 2 nœuds : lyra-master (control-plane) et
# lyra-worker (agent), reliés par un réseau privé VirtualBox. Même esprit
# "cluster d'entreprise" qu'un vrai cluster on-prem : les rôles sont séparés,
# le réseau est isolé, la provision est automatisée et reproductible.
# -----------------------------------------------------------------------------
K3S_TOKEN_PATH = "/vagrant/.vagrant-provision/node-token"

Vagrant.configure("2") do |config|
  config.vm.box = "bento/ubuntu-22.04"

  # ---------------------------------------------------------------------------
  # lyra-master — control-plane (k3s server) + ArgoCD + Helm + CLI
  # ---------------------------------------------------------------------------
  config.vm.define "lyra-master" do |master|
    master.vm.hostname = "lyra-master"
    master.vm.network "private_network", ip: "192.168.56.10"
    # Expose l'UI ArgoCD (port-forward fait DANS la VM, exposé sur l'hôte) :
    master.vm.network "forwarded_port", guest: 8080, host: 8080

    master.vm.provider "virtualbox" do |vb|
      vb.name = "lyra-master"
      vb.cpus = 2
      vb.memory = 3072
    end

    master.vm.provision "shell", path: "provision_common.sh"
    master.vm.provision "shell", path: "provision_master.sh"
  end

  # ---------------------------------------------------------------------------
  # lyra-worker — agent k3s (exécute les charges de travail)
  # ---------------------------------------------------------------------------
  config.vm.define "lyra-worker" do |worker|
    worker.vm.hostname = "lyra-worker"
    worker.vm.network "private_network", ip: "192.168.56.11"

    worker.vm.provider "virtualbox" do |vb|
      vb.name = "lyra-worker"
      vb.cpus = 2
      vb.memory = 2048
    end

    worker.vm.provision "shell", path: "provision_common.sh"
    worker.vm.provision "shell", path: "provision_worker.sh"
  end
end
