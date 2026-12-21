#!/usr/bin/env bash
set -euo pipefail

for env in dev prod; do
  k() { kubectl --context "kind-$env" "$@"; }

  # cluster-admin ไปก่อน จะลดสิทธิ์ใน Phase 10
  k apply -f - <<YAML
apiVersion: v1
kind: ServiceAccount
metadata: {name: argocd-manager, namespace: kube-system}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata: {name: argocd-manager}
roleRef: {apiGroup: rbac.authorization.k8s.io, kind: ClusterRole, name: cluster-admin}
subjects: [{kind: ServiceAccount, name: argocd-manager, namespace: kube-system}]
---
apiVersion: v1
kind: Secret
metadata:
  name: argocd-manager-token
  namespace: kube-system
  annotations: {kubernetes.io/service-account.name: argocd-manager}
type: kubernetes.io/service-account-token
YAML

  k -n kube-system wait --for=jsonpath='{.data.token}' secret/argocd-manager-token --timeout=60s
  token=$(k -n kube-system get secret argocd-manager-token -o jsonpath='{.data.token}' | base64 -d)
  ca=$(k -n kube-system get secret argocd-manager-token -o jsonpath='{.data.ca\.crt}')

  kubectl --context kind-devops apply --server-side -f - <<YAML
apiVersion: v1
kind: Secret
metadata:
  name: cluster-$env
  namespace: argocd
  labels: {argocd.argoproj.io/secret-type: cluster}
stringData:
  name: $env
  server: https://$env-control-plane:6443
  config: '{"bearerToken":"$token","tlsClientConfig":{"caData":"$ca"}}'
YAML
done
