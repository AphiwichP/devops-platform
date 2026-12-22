#!/usr/bin/env bash
set -euo pipefail
kubectl --context kind-devops apply -f gitops/root-app.yaml
