#!/usr/bin/env bash
# ตรวจสุขภาพทั้งระบบแบบอ่านอย่างเดียว คืนค่า non-zero ถ้ามีข้อใดล้ม
set -uo pipefail
pass=0
fail=0

check() {
  local desc=$1
  shift
  if "$@" >/dev/null 2>&1; then
    printf '  ok    %s\n' "$desc"
    pass=$((pass + 1))
  else
    printf '  FAIL  %s\n' "$desc"
    fail=$((fail + 1))
  fi
}

skip() { printf '  skip  %s\n' "$1"; }

jp() { kubectl --context kind-devops "$@"; }

running() {
  [ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null)" = true ]
}

nodes_ready() {
  local out
  out=$(kubectl --context "kind-$1" get nodes --no-headers 2>/dev/null) || return 1
  [ -n "$out" ] || return 1
  if echo "$out" | awk '$2 != "Ready" {bad=1} END {exit !bad}'; then
    return 1
  fi
}

cilium_kpr() {
  jp -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg status | grep -q 'KubeProxyReplacement: *True'
}

gateway_programmed() {
  local s
  s=$(jp -n istio-system get gateway devops-gateway -o json | jq -r '.status.conditions[] | select(.type == "Programmed") | .status')
  [ "$s" = True ]
}

argocd_ui() {
  local code
  code=$(curl -sk -m 10 -o /dev/null -w '%{http_code}' --resolve argocd.devops.local:443:127.0.0.1 https://argocd.devops.local/)
  [ "$code" = 200 ]
}

app_ok() {
  local s
  s=$(jp -n argocd get applications.argoproj.io "$1" -o json | jq -r '.status.sync.status + "/" + .status.health.status')
  [ "$s" = "Synced/Healthy" ]
}

no_conditions() {
  local n
  n=$(jp -n argocd get applications.argoproj.io "$1" -o json | jq '.status.conditions // [] | length')
  [ "$n" = 0 ]
}

sonar_up() {
  curl -sk -m 10 --resolve sonar.devops.local:443:127.0.0.1 https://sonar.devops.local/api/system/status | grep -q '"status":"UP"'
}

echo "== containers และ nodes"
for c in devops dev prod; do
  check "$c-control-plane running" running "$c-control-plane"
  check "$c nodes Ready" nodes_ready "$c"
done

echo "== hub"
check "Cilium kube-proxy replacement" cilium_kpr
check "Gateway Programmed" gateway_programmed
check "Argo CD UI ตอบ 200" argocd_ui

echo "== GitOps"
check "root Synced/Healthy" app_ok root
check "demo-api-dev Synced/Healthy" app_ok demo-api-dev
check "demo-api-dev ไม่มี condition error" no_conditions demo-api-dev
check "demo-api-prod ไม่มี condition error (OutOfSync ได้)" no_conditions demo-api-prod

echo "== SonarQube"
replicas=$(jp -n sonarqube get sts sonarqube-sonarqube -o jsonpath='{.spec.replicas}' 2>/dev/null || true)
if [ "${replicas:-0}" = 0 ]; then
  skip "SonarQube ปิดอยู่ (make sonar-on)"
else
  check "SonarQube status UP" sonar_up
fi

echo
echo "ผ่าน $pass / ล้ม $fail"
[ "$fail" -eq 0 ]
