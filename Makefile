.RECIPEPREFIX := >
.DEFAULT_GOAL := help
.PHONY: help up up-lite down verify pause resume sonar-on sonar-off
SHELL := /usr/bin/env bash
CLUSTERS := devops-control-plane dev-control-plane prod-control-plane
K := kubectl --context kind-devops

help: ## แสดงคำสั่งทั้งหมด
> @grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "%-10s %s\n", $$1, $$2}'

up: ## สร้างทุกอย่างตั้งแต่ศูนย์ รวม SonarQube
> ./scripts/01-clusters.sh
> ./scripts/02-cilium.sh
> ./scripts/03-gateway.sh
> ./scripts/04-sonarqube.sh
> ./scripts/05-argocd.sh
> ./scripts/06-register-clusters.sh
> ./scripts/07-gitops.sh

up-lite: ## เหมือน up แต่ไม่ลง SonarQube (ประหยัด RAM)
> ./scripts/01-clusters.sh
> ./scripts/02-cilium.sh
> ./scripts/03-gateway.sh
> ./scripts/05-argocd.sh
> ./scripts/06-register-clusters.sh
> ./scripts/07-gitops.sh

down: ## ลบ cluster ทั้งสามถาวร ข้อมูลหายหมด
> @read -r -p "ลบ devops dev prod ถาวร? พิมพ์ yes: " a; [ "$$a" = yes ]
> kind delete cluster --name devops
> kind delete cluster --name dev
> kind delete cluster --name prod

verify: ## ตรวจสุขภาพทั้งระบบ
> ./scripts/verify.sh

sonar-off: ## ปิด SonarQube และ PostgreSQL (ข้อมูลยังอยู่)
> -$(K) -n sonarqube scale sts/sonarqube-sonarqube sts/postgres --replicas=0

sonar-on: ## เปิด SonarQube กลับ (ใช้เวลาหลายนาที)
> $(K) -n sonarqube scale sts/postgres --replicas=1
> $(K) -n sonarqube rollout status sts/postgres --timeout=3m
> $(K) -n sonarqube scale sts/sonarqube-sonarqube --replicas=1
> $(K) -n sonarqube rollout status sts/sonarqube-sonarqube --timeout=10m

pause: sonar-off ## หยุดทุก cluster (ข้อมูลอยู่ครบ)
> docker stop $(CLUSTERS)
> @echo "อย่าลืมกด Ctrl+C ที่ runner (./run.sh) ด้วย"

resume: ## เปิด cluster กลับ แล้วรอ hub พร้อม (SonarQube ไม่ถูกเปิด)
> docker start $(CLUSTERS)
> until $(K) get nodes 2>/dev/null | grep -q ' Ready'; do sleep 5; done
> $(K) -n argocd rollout status deploy/argocd-server --timeout=5m
> -./scripts/verify.sh
