# Troubleshooting log

## Argo CD sync failed: no such host (dev-control-plane)
- Cause: kind node resolv.conf pointed to a LAN DNS (192.168.1.66) that timed out
- Workaround: CoreDNS hosts block (temporary; container IPs change after restart, so never hard-code them)
- Verified later: DNS worked again without workaround

## Sonar scanner: HTTP connect timed out
- Cause: low RAM (SonarQube + 3 clusters), scanner default connect timeout too short
- Fix: -Dsonar.scanner.connectTimeout=60, stop unused clusters during scans

## CI: Bad credentials when checking out devops-platform
- Cause: fine-grained PAT incomplete (Contents read/write on devops-platform needed)
