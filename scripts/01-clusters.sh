#!/usr/bin/env bash
set -euo pipefail
for c in devops dev prod; do
  kind get clusters | grep -qx "$c" || kind create cluster --config "bootstrap/kind/$c.yaml"   # ห้ามใส่ --wait กับ devops
done
