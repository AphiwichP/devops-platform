#!/usr/bin/env bash
set -euo pipefail
source bootstrap/versions.env
k() { kubectl --context kind-devops "$@"; }

k create ns sonarqube --dry-run=client -o yaml | k apply -f -
k label ns sonarqube devops-gateway-access=true --overwrite

# สุ่มรหัสครั้งเดียว ไม่เก็บใน repo
k -n sonarqube get secret sonarqube-db >/dev/null 2>&1 ||
  k -n sonarqube create secret generic sonarqube-db --from-literal=password="$(openssl rand -hex 16)"
k -n sonarqube get secret sonarqube-monitoring >/dev/null 2>&1 ||
  k -n sonarqube create secret generic sonarqube-monitoring --from-literal=passcode="$(openssl rand -hex 16)"

k apply -f platform/sonarqube/postgres.yaml
k -n sonarqube rollout status sts/postgres --timeout=5m

helm repo add sonarqube https://SonarSource.github.io/helm-chart-sonarqube --force-update
helm upgrade --install sonarqube sonarqube/sonarqube --version "$SONARQUBE_CHART_VERSION" \
  --kube-context kind-devops -n sonarqube -f platform/sonarqube/values.yaml --wait --timeout 15m

k apply -f platform/gateway/routes/sonarqube.yaml
