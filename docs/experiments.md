# Experiments (8 GB laptop, kind x3, WSL2)

| # | Scenario | Result |
|---|---|---|
| 1 | Happy path | commit to deployed on dev about 5.5 min (CI 2m46s, Argo CD 2m45s) |
| 2 | Quality gate fail | coverage below 80% stopped the pipeline before build; dev unchanged |
| 3 | Drift / self-heal | dev reverted manual scale and image change in 2s |
| 4 | Promote to prod | PR + manual sync; manual drift on prod stays OutOfSync |
| 5 | Rollback | git revert of the CI bump; dev rolled back in about 30s |
| 6 | Hub down | dev and prod kept serving while hub was down; no self-heal or deploy during outage; Argo CD healed manual drift 1m43s after hub node was Ready |
