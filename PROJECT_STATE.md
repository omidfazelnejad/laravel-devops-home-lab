# Laravel DevOps Home Lab — Project State

## Current Phase

Phase 7.2 — Continuous Deployment & Automated Rollback — Completed

Current Step:
Phase 7.2 completed and verified end-to-end on `main` (PR #6 merged, CI #15 published `sha-c8fad84`, CD #1 auto-deployed on self-hosted runner `omidpc` with 12/12 healthcheck pass). Ready to transition to Phase 8 (Linux & Container Security Hardening).

## Completed Work

### Phase 0 & 1 — Discovery & Initial Dockerization
- Analyzed real-world cPanel migration workload (`cpmove`) following the *Discovery First* principle.
- Verified base request lifecycle: Browser -> Nginx -> PHP-FPM -> Database.

### Phase 2 & 2.5 — Docker Compose & Troubleshooting Simulation
- Configured declarative `docker-compose.yml` for Nginx, custom PHP 8.2-FPM (`laravel-lab-php:8.2`), and MariaDB 10.11.11.
- Implemented automated `.sql` dump import via `/docker-entrypoint-initdb.d/`.
- Resolved MariaDB InnoDB crash in WSL2 via `--innodb-use-native-aio=0`.
- Diagnosed and resolved DNS resolution incident (`INC-2026-MIGRATION-02`).

### Phase 3 — Database Operations, Backup & Disaster Recovery
- Configured native container healthcheck on MariaDB (`service_healthy`).
- Developed `scripts/backup-db.sh` (atomic dump, gzip streaming, integrity verification, retention) and `scripts/restore-db.sh`.
- Verified full Disaster Recovery simulation (database drop and 32-table restore).

### Phase 4 — Linux System Administration & Host Operations
- Audited host processes, memory usage, disk blocks/inodes, and network sockets (`ss -tulpn`).
- Configured Docker `json-file` logging limits (`max-size: 10m`, `max-file: 3`).
- Implemented SGID (`2775`) directory permissions and `0664` file permissions on Laravel writable paths.
- Configured host `logrotate` (`/etc/logrotate.d/laravel-lab`) with `copytruncate` to rotate a 73MB active `laravel.log`.
- Built and chaos-tested a 12-point non-blocking `scripts/healthcheck.sh` across 4 failure scenarios (`Exit code: 1` verified).

### Phase 5 — Ansible & Configuration Management
- Structured `ansible/` with `ansible.cfg`, `inventory/hosts.ini` (`connection: local`), `group_vars/`, `playbooks/site.yml`, and modular roles (`common`, `docker`, `laravel_deploy`).
- Enforced strict idempotency (`ok=22, changed=0, failed=0`) including POSIX Default ACLs (`ansible.posix.acl`) to override PHP-FPM umask.
- Managed secrets with AES256-encrypted Ansible Vault and resolved two-layer incident `INC-2026-ANSIBLE-01` (`.env` permission `0600` vs `0640` and role-level `vars/` precedence override).

### Phase 6 — Git & GitHub Engineering Workflow
- **Infra-Only Repository Architecture:** Separated Infrastructure-as-Code from private cPanel workload (`app/`), dumps (`database-dump/`), backups (`backups/`), and secrets (`.env`, `.vault_pass`, `all.yml`, `vault.yml`) via hardened `.gitignore`, `.gitkeep` placeholders, and sanitized `.example` templates.
- **Git Identity & SSH Auth:** Configured GitHub privacy-preserving noreply email and Ed25519 SSH key authentication.
- **Conventional Commits & GitHub Flow:** Built layered atomic commit history, executed PR #1 (`docs/add-portfolio-readme`), and resolved a merge conflict on `docs/enhance-quickstart` (PR #2).
- **Recovery & Versioning:** Practiced isolated `git revert` vs `git reset --soft` recovery workflows, audited full Git commit history (0 leaked secrets), and published release `v1.0.0`.

### Phase 7 — CI/CD Engineering with GitHub Actions
- **Parallel Quality & Security Gates:** Implemented `iac-lint` (ShellCheck, Hadolint, Docker Compose validation, Ansible syntax & `ansible-lint` production profile) and `secret-scan` (full-history Gitleaks) running concurrently on PRs and pushes to `main`.
- **Container Security Remediation:** Added `DEBIAN_FRONTEND=noninteractive apt-get upgrade -y` to `docker/php/Dockerfile` (with documented `DL3005` justification in `.hadolint.yaml`) to remediate 6 fixed `HIGH`/`CRITICAL` OS CVEs (`linux-pam`, `libzstd1`, `linux-libc-dev`), reducing Trivy findings to `0`.
- **Buildx Caching & Single-Container Smoke Test:** Configured `docker/build-push-action` with GitHub Actions layer cache (`type=gha`) and a single-container `sh -euc` runtime smoke test verifying PHP 8.2, Composer 2, `php-fpm -t`, and all 5 extensions (`pdo_mysql`, `bcmath`, `gd`, `zip`, `exif`).
- **Scoped GHCR Publishing:** Implemented least-privilege (`packages: write` at job level) container publishing to `ghcr.io/omidfazelnejad/laravel-lab-php` triggered exclusively on `main` merges and `v*` tags (PR #3 merged and verified green on `main`).

### Phase 7.1 — Local CI Parity & Pre-Push Quality Gate
- **Unified Task Runner (`Makefile`):** Added modular targets (`lint-shell`, `lint-docker`, `lint-compose`, `lint-ansible`, `scan-secrets`, `ci-local`, `install-hooks`) mirroring GitHub Actions Layer 1 gates locally (using containerized Hadolint and Gitleaks for exact version parity).
- **Automated Pre-Push Enforcement:** Implemented `make install-hooks` to deploy `.git/hooks/pre-push` invoking `make ci-local` before remote pushes.
- **Positive & Negative Verification:** Verified `make ci-local` passes on healthy `HEAD` (0 failures, 0 leaked secrets) and confirmed `pre-push` blocks broken pushes (`git push --dry-run`) when temporarily checking out pre-fix files from tag `v1.0.0`.

### Phase 7.2 — Continuous Deployment & Automated Rollback
- **Parameterized Runtime Image:** Updated `docker-compose.yml` (`${PHP_IMAGE:-laravel-lab-php:8.2}`) to support immutable GHCR tags in CD while preserving local development defaults.
- **Controlled Deployment & Auto-Rollback (`scripts/deploy.sh`):** Implemented fail-fast image pulling, isolated `php` service recreation (`--no-deps`), 12-point `healthcheck.sh` verification, and automated rollback to the previous image anchor on failure (verified via broken-image failure drill using `alpine:3.20` with accurate `exit 1`).
- **Self-Hosted Runner (`systemd`) & CD Workflow (`.github/workflows/cd.yml`):** Installed GitHub Actions Runner (`omidpc`, label `homelab-ubuntu`) outside the repo (`~/actions-runner`) as a `systemd` service; configured `workflow_run`-chained CD with `cancel-in-progress: false` and strict public-repo guards.
- **Daily OS Patch Cache Busting:** Added `ARG OS_PATCH_DATE` to `docker/php/Dockerfile` and daily UTC `build-args` in `ci.yml` after Trivy detected 42 stale-cache OS CVEs (`linux-libc-dev`, `shadow-utils`), restoring `0` fixed `CRITICAL`/`HIGH` findings.
- **End-to-End Verification:** Verified automatic `PR #6 Merge -> CI #15 (sha-c8fad84) -> CD #1 (1m 17s)` deployment on the live host.

## Current Architecture
- **Ingress:** Nginx (`laravel-lab-nginx`) on Host Port `8080`
- **Application:** PHP-FPM 8.2 (`ghcr.io/omidfazelnejad/laravel-lab-php:sha-<commit>`) with daily OS security patches, SGID + POSIX Default ACL shared storage
- **Database:** MariaDB 10.11.11 (`laravel-lab-mysql`) on isolated internal Compose bridge network
- **Configuration Management & Automation:** Ansible (`common`, `docker`, `laravel_deploy` + Vault), `backup-db.sh`, `restore-db.sh`, `healthcheck.sh` (12 checks), and host `logrotate`
- **CI/CD & Artifact Registry:** GitHub Actions 4-job CI pipeline (`ci.yml`) publishing immutable images to `ghcr.io/omidfazelnejad/laravel-lab-php`, chained to `cd.yml` on a `systemd` Self-Hosted Runner (`omidpc`) with `scripts/deploy.sh` auto-rollback

## Known Issues / Pending Hardening
- Session/cache drivers remain `file` for local lab parity (production architecture would offload state to Redis/S3 and ship logs to `stderr`).
- Deep Linux/container security hardening (non-root container runtime, resource limits, SHA-pinned GitHub Actions) is scheduled for Phase 8.

## Next Step
Phase 8 — Linux & Container Security Hardening.
