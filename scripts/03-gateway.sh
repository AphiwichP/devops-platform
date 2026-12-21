#!/usr/bin/env bash
set -euo pipefail
source bootstrap/versions.env
CTX=kind-devops

kubectl --context $CTX apply -f "https://github.com/kubernetes-sigs/gateway-api/releases/download/${GATEWAY_API_VERSION}/standard-install.yaml"

istioctl install --context $CTX --set profile=minimal \
  --set values.pilot.resources.requests.memory=256Mi \
  --set values.pilot.resources.requests.cpu=100m -y

# cert เก็บนอก repo
mkdir -p ~/.certs
mkcert -install
mkcert -cert-file ~/.certs/devops.pem -key-file ~/.certs/devops-key.pem "*.devops.local"
kubectl --context $CTX -n istio-system create secret tls devops-tls \
  --cert="$HOME/.certs/devops.pem" --key="$HOME/.certs/devops-key.pem" \
  --dry-run=client -o yaml | kubectl --context $CTX apply -f -

kubectl --context $CTX apply -f platform/gateway/gateway.yaml
kubectl --context $CTX -n istio-system wait --for=condition=Programmed gateway/devops-gateway --timeout=180s
