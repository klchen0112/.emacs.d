# Reliability

## Integration-Point Audit
| Dependency | Timeout | Circuit breaker | Bulkhead | Retry policy | Status |
|---|---|---|---|---|---|
| **LSP servers (`eglot` + `rassumfrassum`)** | `eglot-sync-connect nil` (async connect) + `eglot-connect-timeout 15`s | `eglot-autoshutdown t` tears down idle server when last buffer closes | Per-project JSONRPC process + bounded `eglot-events-buffer-config` (`:size 0` normally, `200000` in `--debug-init`) | Manual reconnect (`M-x eglot-reconnect`); no startup blocking | hardened (Phase 7) |
| **`org-wiki` / `qmd` (`~/.npm-global/bin/qmd`)** | Subprocess per search call; manual `qmd setup`/`sync` only | Automatic fallback chain via `org-wiki-search-backend 'auto` (`qmd` → literal match when missing/unindexed) | XDG-isolated cache `$XDG_CACHE_HOME/org-wiki/qmd/` | None (stateless fallback avoids stale retries) | verified |
| **`org-wiki-memory` (`mcp-server-lib`)** | Registered on 1s `after-init-hook` idle timer (skipped in `--batch`) | Per-workspace `condition-case` isolation in `kl/org-wiki-memory-register-workspaces` logs `:warning` without halting startup | Separate named server ID per workspace in `kl/org-wiki-memory-workspaces` | Manual retry via `M-x kl/org-wiki-memory-register-workspaces` | hardened (Phase 7) |
| **`org-wiki-digest` (`agent-shell` / Pi ACP)** | Upstream `org-wiki-digest-agent-timeout 180`s; `org-wiki-digest-interval 86400`s | `org-wiki-digest-last-error` records failures asynchronously; skipped in `--batch` (`(unless noninteractive ...)`) | Isolated async ACP process, capped to `org-wiki-digest-related-limit 5` candidates | 24h interval + debounced save timer; manual `C-c n w r` | verified |
| **`gptel` (OpenAI / DeepSeek HTTPS)** | `url.el` / `curl` stream request timeout | Interactive-only (`(:when-loaded ...)`), never invoked during startup | Credentials loaded lazily via `~/.authinfo` (`gptel-api-key-from-auth-source`), no plaintext keys | User-driven re-send | verified |
| **`tramp-rpc` (remote SSH)** | Interactive-only (`recentf-auto-cleanup 'never` prevents remote file stats on startup) | Lazy-loaded on TRAMP path access | Dedicated SSH/RPC connection per remote host | Standard SSH reconnect | verified |
| **`envrc` + `pet` (direnv / Python venv)** | Buffer-local async hook setup | Fails open to global `exec-path` when `.envrc`/venv missing or unallowed (observed in `--batch`: `direnv: denied`) | Per-buffer environment (`envrc-global-mode` updates buffer-local `exec-path`/`process-environment` only) | Re-evaluated on directory entry | verified |
| **`telega` (TDLib client)** | Interactive-only (`M-x telega`) | Loaded on demand | Separate TDLib daemon process | Handled by TDLib | verified |
| **GitHub Actions (`update-packages.yml`, `update-flake.yml`)** | Workflow timeouts (`90m` packages, `60m` flake) + Nix tarball TTL | `concurrency` `cancel-in-progress: true` per workflow/ref | Separate workflows for package lock vs root flake (`GITHUB_TOKEN` auth added in Phase 7 to avoid 60 req/h limit) | Next scheduled monthly cron (`workflow_dispatch` manual rerun) | hardened (Phase 7) |

## Query & Resource Findings
- **Event buffer memory (`eglot`):** Default Emacs `(:size 2000000 :format full)` retains up to 2 MB of raw JSON-RPC logs per LSP server. Bounded in Phase 7 to `:size 0` (`short` format) during normal sessions and `:size 200000` (`full` format) under `--debug-init`.
- **Save-hook / open-hook CPU & I/O (`vulpea` + `recentf`):** Moved `bmg/vulpea-project-update-tag` off `find-file-hook` and replaced AST parsing with a `0.02 ms` regex scan in Phase 5; switched `bmg/vulpea-project-files` from `LIKE` substring scan to exact `(= tag "org-roam-agenda")` and kept `recentf-auto-cleanup 'never` with `recentf-max-saved-items 500` in Phase 6 so offline/remote mounts never stall startup or exit.
- **Font setup re-entrancy (`daemonp`):** Guarded `after-make-frame-functions` font initialization with `kl/fonts-initialized` so rapid `emacsclient -c` frame creation does not repeat fontset mutations.

## Health Checks & Metrics
- **Deep offline verification (`tests/characterization-test.el` + `just test`):** Exercises clean isolated startup (`--init-directory`, fresh `HOME` & `XDG_CACHE_HOME`), all 5 `kl-*-prefix-map`s, Org/Vulpea tag logic, Tree-sitter grammar loading, data-layer invariants, and simulated `org-wiki-memory` workspace error isolation (`kl-test-phase7-reliability-hardening`).
- **Symptom indicators (Emacs runtime):**
  - Startup feature/timing message logged on `emacs-startup-hook` (`Loaded N Features in X.Xs`).
  - `org-wiki-digest-last-error` exposes digest ACP failures without blocking editing.
  - `org-wiki-qmd-status` (`C-c n w d`) checks `qmd` collection readiness on demand.
  - `*Warnings*` (`org-wiki-memory` `:warning` if any local MCP workspace fails to enable; zero warnings expected on clean startup).

## Deploy vs Release
- **Config deployment (Nix generation):** All Elisp/Nix edits remain uncommitted for manual review & GPG-signed commit (Decision 7A). Users validate locally in an isolated `--init-directory` wrapper via `just check` / `just test` before rebuilding their Home Manager generation.
- **Rollback:** Because Home Manager & Nix generations are atomic and immutable in `/nix/store`, rolling back any Emacs config or Twist package lock regression is instantaneous via Home Manager generation switch or `git revert` on `README.org` / `flake.lock` / `nix/twist/lock/flake.lock`.
