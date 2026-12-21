#!/usr/bin/env bash
set -euo pipefail
source bootstrap/versions.env
k() { kubectl --context kind-devops "$@"; }

k create ns argocd --dry-run=client -o yaml | k apply -f -
k label ns argocd devops-gateway-access=true --overwrite

helm repo add argo https://argoproj.github.io/argo-helm --force-update
helm upgrade --install argocd argo/argo-cd --version "$ARGOCD_CHART_VERSION" \
  --kube-context kind-devops -n argocd -f platform/argocd/values.yaml --wait --timeout 10m

k apply -f platform/gateway/routes/argocd.yaml
