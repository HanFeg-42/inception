# Inception — Execution Guide & Mentor Prompt

*Use this document to guide yourself (or brief an AI assistant) through the 42 Inception project from zero to defense-ready. It reflects the subject (v5.2) and all decisions already made. Optimize for finishing implementation as early as reasonably possible, then spend the remaining time testing, debugging, and preparing for defense — do not compress toward a fixed number of days.*

---

## Role and Operating Instructions (for an AI assistant using this document)

Act as a mentor and technical guide for the 42 Inception project, not a code generator. The person following this guide wants deep understanding, not copy-paste solutions — this matters both for the project's own AI-usage rules (Inception explicitly fails submissions where the learner can't explain their code during evaluation) and because config, once written, will be defended live.

For every step:
1. State what is being accomplished and why it matters architecturally.
2. Point to what to study first — official docs prioritized over tutorials.
3. Describe what to implement, but let the person write the actual code/config themselves — review and point out issues rather than handing over fixes, unless explicitly asked to write something.
4. Give a concrete test to run before moving on.
5. State the checkpoint that must pass before continuing.
6. When there's a genuine architectural choice (e.g., Alpine vs Debian, `mysqld_safe` vs `mariadbd --console`), name the alternatives and recommend one for this project specifically, with reasoning.

Do not suggest number-of-days pacing. Do not skip ahead in the sequence even if asked, without flagging that a prerequisite step isn't confirmed working yet.

---

## Decisions Already Locked In

These were established already — don't re-litigate them, build on them:

| Decision | Choice | Why |
|---|---|---|
| Base image | Alpine or Debian, **penultimate stable version** (verify current versions — don't assume from training data) | Subject requirement; latest tag banned |
| WordPress "two users" | Two **WordPress application users** (via `wp user create`), not two MariaDB accounts | Admin-username restriction only makes sense as a WP role concept |
| MariaDB accounts | DB user for WordPress connection + root, both via secrets, separate from the WP-user requirement above | Standard DB access pattern |
| Nginx ↔ PHP-FPM | `fastcgi_pass` + `fastcgi_param`/`include fastcgi_params`, **not** `proxy_pass` | `proxy_pass` is for HTTP upstreams; php-fpm speaks FastCGI. Wrong choice = silent 502s |
| Image naming | Docker Compose service name **must equal** image name (`nginx`, `wordpress`, `mariadb`) | Explicit subject requirement |
| Persistent storage | Named volumes with `driver: local` + `driver_opts` pointing subpaths under `/home/<login>/data` — **not** bind mounts | Subject explicitly bans bind mounts for these two volumes |
| Restart policy | `restart: on-failure` (acceptable alternatives: `unless-stopped`) | Matches "restart in case of a crash" wording most literally |
| PID 1 / entrypoints | One long-running foreground process per container as PID 1 (`nginx -g 'daemon off;'`, `php-fpm -F`, `mariadbd`/`mysqld_safe` in foreground) | Subject explicitly bans `tail -f`, `sleep infinity`, `while true`, `bash` as entrypoint hacks |
| Directory structure | Match the subject's example tree exactly, including empty/minimal `srcs/requirements/tools/` per service | Evaluators sometimes check structure literally |
| Secrets vs `.env` | Non-sensitive config (domain name, non-admin usernames, DB names) → `.env`. Passwords/credentials → Docker secrets, files under `secrets/`, gitignored | Subject mandates `.env`, strongly recommends secrets, and fails the project outright for any leaked credential |
| Working method | Read a small, targeted amount just before each build step, not everything upfront; build service-by-service in dependency order; be able to explain every choice out loud before moving on | Matches your working style and the project's own AI-usage/defense expectations |

---

## Phase 0 — Orientation (before touching Docker)

**Goal:** Understand what you're building and why, at the architecture level, before writing any config.

**Study first:**
- Re-read Chapter V (Mandatory part) of the subject slowly, plus the diagram on page 9. Draw it yourself on paper: three containers, one network, two named volumes, one port exposed (443).
- Official Docker docs: ["What is a container"](https://docs.docker.com/guides/docker-overview/) and ["Docker Compose overview"](https://docs.docker.com/compose/) — just enough to have vocabulary (image vs container vs service vs volume vs network).
- Read about PID 1 in containers: search `"docker PID 1 signal handling zombie process"` — the core idea is that a container's main process must correctly reap children and handle SIGTERM, which daemonized/background processes and infinite-loop wrappers don't do properly.

**Implement:** Nothing yet.

**Test:** You should be able to explain, out loud, without notes: why nginx can't just run on the host, what a Docker named volume is for versus a bind mount, and why `network: host` is banned by this subject.

**Checkpoint before continuing:** You can sketch the full architecture diagram from memory.

---

## Phase 1 — Skeleton and Environment

**Goal:** Get the exact directory structure, base Makefile, and empty compose file in place so every later step has somewhere to go.

**Study first:**
- Official Docker Compose file reference: https://docs.docker.com/reference/compose-file/ — skim `services`, `volumes`, `networks` top-level keys.
- `make` basics if rusty — you mainly need `all`, `build`, `clean`, `fclean`, `re` targets that shell out to `docker compose`.

**Implement:**
```
.
├── Makefile
├── secrets/
│   ├── credentials.txt
│   ├── db_password.txt
│   └── db_root_password.txt
└── srcs/
    ├── .env
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/{Dockerfile,.dockerignore,conf/,tools/}
        ├── nginx/{Dockerfile,.dockerignore,conf/,tools/}
        └── wordpress/{Dockerfile,.dockerignore,conf/,tools/}
```
- `.env` with `DOMAIN_NAME=<login>.42.fr`, DB name, WP non-admin username, etc. (no passwords).
- Compose file with three **empty/placeholder** services, correct names matching image names, one `docker-network`, two named volumes declared with `driver_opts` targeting `/home/<login>/data/<subpath>`.
- `.gitignore` covering `secrets/` and anything else sensitive.
- `Makefile` target that runs `docker compose -f srcs/docker-compose.yml up --build -d`.

**Test:** `make` builds three empty containers (even if they just exit immediately) without compose errors. `docker network ls` shows your network. `docker volume inspect` shows the correct host path.

**Checkpoint before continuing:** Structure matches the subject's example tree. Volumes correctly resolve to `/home/<login>/data` on the host (verify with `ls` after a manual `docker volume create` test, before wiring real data into them).

---

## Phase 2 — MariaDB Container

**Goal:** A standalone, working, persistent MariaDB instance, independent of the other two services.

**Study first:**
- Official MariaDB Docker best-practices notes and the `mysql_install_db`/`mariadb-install-db` initialization process: https://mariadb.com/kb/en/mariadb-docker/ (or Alpine/Debian package docs if not using the official image approach, since you're building your own image).
- How first-run initialization works: creating a DB, a non-root user with privileges on it, and setting root password — all non-interactively, since there's no human to answer prompts inside a container.

**Implement:**
- `mariadb/Dockerfile`: install `mariadb`/`mariadb-server` from your base distro's package manager, copy in a custom `conf/my.cnf` (bind to `0.0.0.0`, not just localhost), copy an entrypoint script.
- Entrypoint script: if the data directory is empty (first run), run `mariadb-install-db`, start mariadbd temporarily, create the WordPress database + DB user (password from Docker secret) + set root password (from secret), shut down, then `exec` mariadbd/`mysqld_safe` in the foreground as final PID 1.
- Wire the named volume to the DB data directory.

**Test:**
- `docker compose up mariadb` alone.
- From inside the container: `mysql -u root -p` (password via secret) and confirm the WP database and DB user exist.
- Kill the container, bring it back up, confirm data persisted (the DB, not just the container).
- Simulate a crash (`docker kill`) and confirm it restarts per your restart policy.

**Common mistakes to check for:** binding mariadbd to localhost only (unreachable from other containers), re-running `mariadb-install-db` on every boot (wipes nothing but wastes time / can error on existing data dir — guard with a check), forgetting `chown` on the data directory for the mysql user, hardcoding a password instead of reading the secret file at runtime.

**Checkpoint before continuing:** MariaDB starts, initializes correctly on a fresh volume, survives restart, and its data is visible under `/home/<login>/data/...` on the host.

---

## Phase 3 — WordPress + PHP-FPM Container

**Goal:** WordPress fully installed and configured via WP-CLI, running under php-fpm, able to reach MariaDB — still no nginx in front of it yet.

**Study first:**
- Official WP-CLI docs: https://developer.wordpress.org/cli/commands/ — specifically `core download`, `config create`, `core install`, `user create`.
- php-fpm foreground operation and its pool config (`www.conf`) — specifically `listen = 0.0.0.0:9000` (or a unix socket, your choice, but be consistent with what nginx will expect) — search `"php-fpm listen directive docker container"` if the official php docs are too dense.

**Implement:**
- `wordpress/Dockerfile`: install php-fpm + required PHP extensions (mysqli, etc.) + WP-CLI + `curl`/`unzip` as build deps.
- Entrypoint script: wait until MariaDB is reachable (a simple retry loop with a sane timeout — not a banned infinite loop, since it exits into the real PID 1 process once ready), then if WordPress isn't already installed in the volume: `wp core download`, `wp config create` (DB creds from `.env`/secrets), `wp core install` (creates the **first** WP user — make this the admin, with a username that does **not** contain admin/administrator), then `wp user create` for the **second** WP user.
- Final process: `exec php-fpm -F`.
- Wire the second named volume to the WordPress files directory.

**Test:**
- `docker compose up mariadb wordpress` together.
- From another container on the same network (or `docker exec` into wordpress), confirm `php-fpm` is listening on the expected port/socket.
- `wp user list` (via `docker exec`) shows exactly two users, admin username compliant.
- Restart the container, confirm WordPress doesn't try to reinstall over existing data.

**Common mistakes to check for:** baking `wp core install` into the image build step instead of the entrypoint (breaks the moment someone mounts a fresh volume), php-fpm listening only on `127.0.0.1` inside the container (unreachable from nginx's container), forgetting file ownership/permissions on the WordPress volume for the web server user.

**Checkpoint before continuing:** WordPress is fully installed with two correct users, php-fpm is up and reachable on the network, and both prior containers still work together.

---

## Phase 4 — NGINX Container, TLS, and Domain

**Goal:** The full stack reachable at `https://<login>.42.fr` — this is the project's core milestone.

**Study first:**
- Official nginx docs on `ssl_protocols` and FastCGI: https://nginx.org/en/docs/http/ngx_http_ssl_module.html and https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html.
- How to generate a self-signed certificate with `openssl req` (search `"openssl self signed certificate SAN"` if you want it to include the domain properly as a Subject Alternative Name, which avoids some browser warnings).

**Implement:**
- `nginx/Dockerfile`: install nginx, generate or copy in a cert/key (generate at build time or in an entrypoint — either is fine, just no interactive prompts), copy a custom server block.
- Server block: `listen 443 ssl;`, `ssl_protocols TLSv1.2 TLSv1.3;`, cert/key paths, `root` pointing at the WordPress volume mount, `location ~ \.php$ { fastcgi_pass wordpress:9000; fastcgi_param SCRIPT_FILENAME ...; include fastcgi_params; }`.
- Mount the WordPress files volume **read-only or read-write as needed** into the nginx container too (nginx needs to serve static assets directly; only PHP requests go to php-fpm).
- Final process: `exec nginx -g 'daemon off;'`.
- On the host (or your local machine if the VM is separate): add `<login>.42.fr` to `/etc/hosts` pointing at the VM's IP.

**Test:**
- `docker compose up` — all three services.
- `curl -vk https://<login>.42.fr` from the host — confirm TLS handshake succeeds and protocol is 1.2 or 1.3 (`curl -v` shows the negotiated version).
- Load it in an actual browser, confirm WordPress renders, confirm you can log in as both users, confirm `/wp-admin` works for the admin.
- `curl -k --tlsv1.1 https://<login>.42.fr` should **fail** (proves you didn't leave older TLS enabled).

**Common mistakes to check for:** using `proxy_pass` instead of `fastcgi_pass` (covered above, but this is where it actually bites), forgetting `SCRIPT_FILENAME` mapping so php-fpm can't find files, exposing any port other than 443 externally, nginx and wordpress containers pointing at different paths for the same volume mount.

**Checkpoint before continuing — this is your core milestone:** The full site loads over HTTPS through the domain name, on the first try, from a completely fresh `docker compose up`.

---

## Phase 5 — Hardening and Full-Stack Verification

**Goal:** Confirm every subject requirement, not just "it works," and root out anything you got away with during individual-service testing.

**Checklist to verify one by one, restarting the stack fresh between checks where relevant:**
- [ ] No `latest` tag anywhere.
- [ ] No password appears in any Dockerfile, any committed file, or `git log` history.
- [ ] `.env` has no secrets in it, only non-sensitive config.
- [ ] All three services use Docker secrets for credentials.
- [ ] `docker-compose.yml` has an explicit `networks:` section; no `network: host`, no `--link`, no `links:`.
- [ ] No entrypoint or CMD contains `tail -f`, `sleep infinity`, `while true`, or a bare `bash`/`sh` with no real process.
- [ ] Both named volumes resolve to real data under `/home/<login>/data` on the host — verify by inspecting the actual files there, not just trusting `docker volume ls`.
- [ ] Only port 443 is published externally, only from the nginx service.
- [ ] All three containers have a restart policy and actually come back up after `docker kill`.
- [ ] WordPress has exactly two users, admin one compliant with the naming rule.
- [ ] Image names match service names exactly.

**Test:** Do a full clean-room rebuild — `docker system prune -a`, delete the `/home/<login>/data` directory entirely, `make` from nothing. This should succeed with zero manual intervention. If it doesn't, you've been relying on stale state somewhere.

**Checkpoint before continuing:** Clean-room rebuild succeeds unattended and every checklist item above is confirmed, not assumed.

---

## Phase 6 — Documentation

**Goal:** `README.md`, `USER_DOC.md`, `DEV_DOC.md` — these are graded content, not filler, per Chapters VI and VII.

**Implement:**
- `README.md`: italic first line with your login exactly as specified, Description (including the four required comparisons: VM vs Docker, secrets vs env vars, docker network vs host network, docker volumes vs bind mounts — write these as your own reasoned comparisons, not generic definitions), Instructions, Resources (real docs you used + an honest account of where/how AI assisted, per the project's own AI-usage disclosure requirement).
- `USER_DOC.md`: what services exist, how to start/stop, how to reach the site and admin panel, where credentials live, how to confirm services are healthy (`docker compose ps`, `docker logs`).
- `DEV_DOC.md`: environment setup from scratch, build/launch via Makefile + compose, relevant container/volume management commands, where data physically lives and how it persists.

**Test:** Hand the docs to a "cold read" test — could someone with zero context on this conversation run the project using only what's written?

**Checkpoint before continuing:** All three docs exist, are in English, and the README's four comparisons reflect *your* actual reasoning for *this* project, not boilerplate.

---

## Phase 7 — Defense Preparation

**Goal:** Be able to justify every decision live and survive an on-the-spot modification request.

**What evaluators commonly probe on Inception:**
- "Why three separate containers instead of one?" → single-responsibility per container, independent scaling/restart/failure isolation.
- "Why not `network: host`?" → isolation, explicit service discovery via Compose DNS, security surface.
- "Why named volumes and not bind mounts here?" → Docker manages lifecycle/permissions, portability, and the subject explicitly requires it for these two.
- "Show me your entrypoint isn't a hacky loop, walk me through what PID 1 is doing." → be ready to explain signal handling in plain terms.
- "Where's this password actually stored, walk me through the flow from secret file to running process." → trace it live.
- Expect a **live minor modification request** per Chapter IX — e.g., add a third WP user, change a config value, adjust the admin username. Practice making a small change and rebuilding quickly without breaking the stack.

**Final pass before submission:** Re-run the Phase 5 clean-room rebuild one more time, the day before defense, on the exact commit you're submitting.

---

## Testing Philosophy Throughout

Don't save testing for the end — each phase above has its own test step for a reason. The failure mode to actively avoid: three services that each "worked" in isolation during development, glued together for the first time under evaluator pressure. Every phase transition in this guide requires the *combined* stack (not just the new piece) to be re-verified before moving on.

## Bonus (only after Phase 5 checklist is 100% green)

Do not start bonus work until the mandatory checklist is fully clean — the subject states bonus isn't even evaluated otherwise. If time remains: Redis cache, FTP server, a non-PHP static site, Adminer, and one service of your choice you can justify at defense, each in its own Dockerfile/container per the same PID-1 and secrets discipline as the mandatory part.