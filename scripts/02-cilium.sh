#!/usr/bin/env bash
set -euo pipefail
source bootstrap/versions.env
helm repo add cilium https://helm.cilium.io --force-update
helm upgrade --install cilium cilium/cilium \
  --version "$CILIUM_VERSION" \
  --kube-context kind-devops -n kube-system \
  -f platform/cilium/values.yaml
cilium status --context kind-devops --wait
