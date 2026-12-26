# Security Posture & Hardening Audit (Phase 8)

This document records the baseline security audit, implemented hardening controls, residual risks, and verification results for the **Laravel DevOps Home Lab** stack.

## 1. Defense-in-Depth Architecture

1. **CI/CD & Supply Chain:** All GitHub Actions pinned to immutable 40-character commit SHAs; Gitleaks secret scanning; Hadolint; Trivy container image & IaC config scanning (`CRITICAL,HIGH` blocking); scoped `GITHUB_TOKEN`.
2. **Host Linux (Ansible `roles/security`):** Automated security updates (`unattended-upgrades`), strict `0600` permissions on host secret files (preserving `0640` on `app/sit3/.env` for `www-data`), and environment-aware SSH/UFW/sysctl hardening ready for public VPS hosts.
3. **Container Runtime (`docker-compose.yml` & `Dockerfile`):** Non-root execution across all services (`nginxinc/nginx-unprivileged:alpine`, numeric `USER 33:33` in PHP Dockerfile & Compose, `mysql` UID 999 in MariaDB), `read_only: true` root filesystems with `noexec,nosuid` `tmpfs` mounts, `cap_drop: [ALL]` (minimal `cap_add` on MariaDB only), `no-new-privileges:true`, and cgroup CPU/RAM/PID limits.
4. **Web & Application Layer:** Hidden server/PHP version banners (`server_tokens off`, `expose_php = Off`, `fastcgi_hide_header X-Powered-By`), HTTP security headers (`X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`, `Permissions-Policy`), `X-Forwarded-Prefix` spoofing mitigation, dotfile blocking (`403`), and `APP_ENV=production` / `APP_DEBUG=false` enforced via Ansible.

## 2. Security Baseline Findings & Remediation

| ID | Layer | Finding | Severity | Status & Remediation |
| :--- | :--- | :--- | :---: | :--- |
| **SEC-01** | Application | `APP_DEBUG=true` & `APP_ENV=local` in `app/sit3/.env` | HIGH | **Fixed** via Ansible `group_vars/all.yml` (`production` / `false`). |
| **SEC-02** | Container | Default Linux capabilities & missing `no-new-privileges` | HIGH | **Fixed** with `cap_drop: [ALL]` and `no-new-privileges:true` on all 3 containers. |
| **SEC-03** | Container | Writable rootfs, RW app mount in Nginx, root master in Nginx/PHP | MEDIUM | **Fixed** with `nginx-unprivileged`, numeric `USER 33:33`, `read_only: true` + `tmpfs`, and `./app:/var/www/html:ro` on Nginx. |
| **SEC-04** | Container | Unbounded CPU, RAM, and PIDs | MEDIUM | **Fixed** with `mem_limit`, `cpus`, and `pids_limit` on all 3 services. |
| **SEC-05** | Web / PHP | Version banners (`nginx/1.31.8`, `PHP/8.2.36`) & missing security headers | MEDIUM | **Fixed** in `docker/php/security.ini` and `docker/nginx/default.conf`. |
| **SEC-06** | CI/CD | Mutable GitHub Action tags (`@v3`–`@v6`) & no IaC config scan | MEDIUM | **Fixed** by pinning all 12 `uses:` entries to commit SHAs and adding `trivy config` to `ci.yml` and `Makefile`. |
| **SEC-07** | Host / Net | Nginx bound to `*:8080`, missing Ansible Linux hardening role | MEDIUM | **Fixed** by binding Nginx to `127.0.0.1:8080:8080` and adding `ansible/roles/security`. |
| **SEC-08** | App Deps | 127 advisories & 3 abandoned packages in legacy Laravel 8 `composer audit` | HIGH | **Documented (Accepted in Lab / Dev Ownership)** — Compensating controls applied (`APP_DEBUG=false`, cgroup limits, `X-Forwarded-Prefix` stripped). Upgrade path to supported Laravel/Symfony belongs to application development team. |
| **SEC-09** | Host `sudo` | Local WSL2 lab uses `NOPASSWD: ALL` in `/etc/sudoers.d/omid-ansible` | MEDIUM | **Documented (Lab-Only Tradeoff)** — Production hosts must replace with scoped `sudoers` commands or dedicated deploy keys. |

## 3. Negative Security Verification (Runtime Tests)

All 4 runtime attack simulations were executed against the live hardened stack:
- Write to PHP root filesystem (`touch /usr/local/bin/pwn`) -> **BLOCKED** (`Read-only file system`)
- Write Web Shell via Nginx (`touch /var/www/html/pwn.php`) -> **BLOCKED** (`Read-only file system`)
- Execute payload in PHP `/tmp` (`/tmp/exploit.sh`) -> **BLOCKED** (`Permission denied` via `noexec`)
- HTTP access to `/.env` and `/sit3/.env` -> **BLOCKED** (`HTTP 403`)
