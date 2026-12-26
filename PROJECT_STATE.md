# Laravel DevOps Home Lab — Project State

## Current Phase
Phase 8 — Linux & Container Security Hardening — Completed

Current Step:
Phase 8 completed and verified across all 4 defense layers (CI/CD Supply Chain, Host Linux Ansible role, Container Runtime Hardening, and Web/PHP/App Hardening) with 4/4 negative security tests blocked, 12/12 healthcheck passing, and 6/6 Local CI Parity gates green. Ready to merge Phase 8 PR and transition to Phase 9 (Monitoring, Alerting & Logging).

## Completed Work

### Phase 0 & 1 — Discovery & Initial Dockerization
- Analyzed real-world cPanel migration workload (`cpmove`) following the *Discovery First* principle.
- Verified base request lifecycle: Browser -> Nginx -> PHP-FPM -> Database.

### Phase 2 & 2.5 — Docker Compose & Troubleshooting Simulation
- Configured declarative `docker-compose.yml` for Nginx, custom PHP 8.2-FPM, and MariaDB 10.11.11.
- Implemented automated `.sql` dump import via `/docker-entrypoint-initdb.d/` and resolved WSL2 InnoDB AIO crash (`--innodb-use-native-aio=0`).
- Diagnosed and resolved DNS resolution incident (`INC-2026-MIGRATION-02`).

### Phase 3 — Database Operations, Backup & Disaster Recovery
- Configured native container healthcheck on MariaDB (`service_healthy`).
- Developed `scripts/backup-db.sh` and `scripts/restore-db.sh` and verified full Disaster Recovery simulation (32 tables restored).

### Phase 4 — Linux System Administration & Host Operations
- Audited host processes, memory, disk blocks/inodes, and network namespace socket isolation (`ss -tulpn`).
- Configured Docker `json-file` logging limits (`max-size: 10m`, `max-file: 3`), SGID (`2775`) + `0664` permissions, host `logrotate` (`copytruncate`), and 12-point non-blocking `scripts/healthcheck.sh` verified across 4 chaos scenarios.

### Phase 5 — Ansible & Configuration Management
- Built modular, strictly idempotent Ansible roles (`common`, `docker`, `laravel_deploy`) with POSIX Default ACLs and AES256-encrypted Ansible Vault.
- Resolved two-layer incident `INC-2026-ANSIBLE-01` (`.env` mode `0600` vs `0640` and role `vars/` precedence).

### Phase 6 — Git & GitHub Engineering Workflow
- Published sanitized Infra-Only public repository (`omidfazelnejad/laravel-devops-home-lab`) with SSH auth, Conventional Commits, PR workflow, conflict resolution, and `v1.0.0` release tag.

### Phase 7, 7.1 & 7.2 — CI/CD Engineering, Local CI Parity & Automated CD/Rollback
- Built GitHub Actions CI pipeline (ShellCheck, Hadolint, Compose validation, Ansible syntax/lint, Gitleaks, Docker build + smoke test + Trivy image scan, GHCR publish).
- Implemented `Makefile` Local CI Parity and `.git/hooks/pre-push` quality gate.
- Deployed self-hosted GitHub Actions runner (`systemd`) with `cd.yml` and `scripts/deploy.sh` supporting automated rollback on healthcheck failure.

### Phase 8 — Linux & Container Security Hardening
- Conducted baseline security audit (`SEC-01` through `SEC-09`) documented in `SECURITY.md`.
- **Container Hardening:** Migrated Nginx to `nginxinc/nginx-unprivileged:alpine` (port `8080`, loopback-only host bind `127.0.0.1:8080:8080`, `:ro` app mount), enforced numeric `USER 33:33` in PHP Dockerfile & Compose, applied `read_only: true` + `noexec,nosuid` `tmpfs`, `cap_drop: [ALL]`, `no-new-privileges:true`, and cgroup CPU/RAM/PID limits on all 3 containers.
- **Web, PHP & App Hardening:** Added `docker/php/security.ini` (`expose_php = Off`, `display_errors = Off`), hardened `docker/nginx/default.conf` (`server_tokens off`, security headers, `X-Forwarded-Prefix` stripping), enforced `APP_ENV=production` / `APP_DEBUG=false` via Ansible, and audited PHP dependencies (`composer audit`).
- **CI/CD Supply Chain:** Pinned all 12 GitHub Actions references in `.github/workflows/ci.yml` to immutable 40-char commit SHAs and added `trivy config` IaC scanning to both `ci.yml` and `Makefile` (6/6 Local CI gates).
- **Host Linux Hardening:** Added environment-aware, idempotent `ansible/roles/security` (`ok=27, changed=0, failed=0` on re-run) enforcing `unattended-upgrades`, strict `0600` secret file permissions, and production-ready SSH/UFW/sysctl hardening.
- **Verification:** Confirmed 4/4 negative security tests blocked and `scripts/healthcheck.sh` 12/12 PASS.

## Current Architecture
- **Ingress:** Hardened unprivileged Nginx (`nginxinc/nginx-unprivileged:alpine`) on `127.0.0.1:8080`, read-only FS + `:ro` app mount
- **Application:** Hardened non-root PHP-FPM 8.2 (`USER 33:33`, `read_only: true`, `cap_drop: [ALL]`, `APP_DEBUG=false`)
- **Database:** Hardened MariaDB 10.11.11 (`read_only: true`, minimal capabilities, isolated internal bridge network)
- **Automation & CI/CD:** Ansible (`common`, `security`, `docker`, `laravel_deploy` + Vault), 6-gate `Makefile` Local CI Parity, SHA-pinned GitHub Actions CI + GHCR + Self-Hosted CD with automated rollback

## Known Issues / Residual Risks
- Legacy Laravel 8 workload carries upstream Composer advisories (`SEC-08`); mitigated via infrastructure compensating controls pending developer framework upgrade.
- Local WSL2 host retains `NOPASSWD: ALL` for lab automation (`SEC-09`); production hosts require scoped `sudoers`.
- TLS/HTTPS termination and centralized observability are deferred to Production edge / Phase 9.

## Next Step
Phase 9 — Monitoring, Alerting & Logging (Observability stack for host, Docker, MariaDB, and Laravel).
