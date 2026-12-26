.PHONY: help lint-shell lint-docker lint-compose lint-ansible scan-secrets scan-iac ci-local install-hooks

SHELL := /usr/bin/env bash

help:
	@echo "Available Local CI Parity targets:"
	@echo "  make lint-shell     - Run ShellCheck on scripts/*.sh"
	@echo "  make lint-docker    - Run Hadolint on docker/php/Dockerfile (via Docker)"
	@echo "  make lint-compose   - Validate docker-compose.yml syntax"
	@echo "  make lint-ansible   - Run ansible-playbook --syntax-check and ansible-lint"
	@echo "  make scan-secrets   - Run Gitleaks secret scan on full Git history (via Docker)"
	@echo "  make scan-iac       - Run Trivy IaC misconfiguration scan (Dockerfile & Compose)"
	@echo "  make ci-local       - Run ALL 6 local CI gates (exact parity with GitHub Actions)"
	@echo "  make install-hooks  - Install local .git/hooks/pre-push quality gate"

lint-shell:
	@echo "=== [1/6] ShellCheck (scripts/*.sh) ==="
	shellcheck scripts/*.sh

lint-docker:
	@echo "=== [2/6] Hadolint (docker/php/Dockerfile) ==="
	@if [ -f .hadolint.yaml ]; then \
		docker run --rm -i -v "$(CURDIR)/.hadolint.yaml:/.hadolint.yaml:ro" ghcr.io/hadolint/hadolint hadolint --config /.hadolint.yaml - < docker/php/Dockerfile; \
	else \
		docker run --rm -i ghcr.io/hadolint/hadolint hadolint --ignore DL3008 - < docker/php/Dockerfile; \
	fi

lint-compose:
	@echo "=== [3/6] Docker Compose Config Validation ==="
	docker compose config --quiet

lint-ansible:
	@echo "=== [4/6] Ansible Syntax Check & ansible-lint ==="
	cd ansible && ansible-playbook --syntax-check playbooks/site.yml && ansible-lint playbooks/site.yml

scan-secrets:
	@echo "=== [5/6] Gitleaks Secret Scan ==="
	docker run --rm -v "$(CURDIR):/repo:ro" ghcr.io/gitleaks/gitleaks:latest detect --source="/repo" --verbose --redact

scan-iac:
	@echo "=== [6/6] Trivy IaC Misconfiguration Scan ==="
	docker run --rm -v "$(CURDIR):/repo:ro" -v trivy-cache:/root/.cache/ aquasec/trivy:latest config --severity CRITICAL,HIGH --exit-code 1 --skip-dirs app --skip-dirs backups --skip-dirs database-dump /repo

ci-local: lint-shell lint-docker lint-compose lint-ansible scan-secrets scan-iac
	@echo ""
	@echo "PASS: All 6 local CI parity gates succeeded. Safe to push."

install-hooks:
	@echo "=== Installing .git/hooks/pre-push ==="
	@printf '#!/usr/bin/env bash\nset -euo pipefail\necho "[pre-push hook] Running local CI parity checks..."\nmake ci-local\n' > .git/hooks/pre-push
	@chmod +x .git/hooks/pre-push
	@echo "PASS: pre-push hook installed at .git/hooks/pre-push"
