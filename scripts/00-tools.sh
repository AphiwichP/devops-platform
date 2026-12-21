#!/usr/bin/env bash
set -euo pipefail
source bootstrap/versions.env
sudo apt-get update && sudo apt-get install -y curl jq make git ca-certificates libnss3-tools openjdk-17-jre-headless
command -v docker >/dev/null || curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker "$USER"

bin() { sudo curl -fsSLo /usr/local/bin/$1 "$2" && sudo chmod +x /usr/local/bin/$1; }
bin kind    https://kind.sigs.k8s.io/dl/${KIND_VERSION}/kind-linux-amd64
bin kubectl https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl
bin argocd  https://github.com/argoproj/argo-cd/releases/download/${ARGOCD_VERSION}/argocd-linux-amd64
bin yq      https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64   # ควร pin เพิ่ม
bin mkcert  "https://dl.filippo.io/mkcert/latest?for=linux/amd64"

curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | DESIRED_VERSION=${HELM_VERSION} bash
curl -fsSL https://github.com/cilium/cilium-cli/releases/download/${CILIUM_CLI_VERSION}/cilium-linux-amd64.tar.gz | sudo tar xz -C /usr/local/bin cilium
curl -fsSL https://github.com/cilium/hubble/releases/download/${HUBBLE_VERSION}/hubble-linux-amd64.tar.gz | sudo tar xz -C /usr/local/bin hubble
curl -fsSL https://istio.io/downloadIstio | ISTIO_VERSION=${ISTIO_VERSION} TARGET_ARCH=x86_64 sh -
sudo install istio-${ISTIO_VERSION}/bin/istioctl /usr/local/bin/ && rm -rf istio-${ISTIO_VERSION}

# sysctl สำหรับ kind และ SonarQube
sudo tee /etc/sysctl.d/99-kind.conf >/dev/null <<SYSCTL
vm.max_map_count=524288
fs.inotify.max_user_watches=524288
fs.inotify.max_user_instances=512
SYSCTL
sudo sysctl --system >/dev/null
