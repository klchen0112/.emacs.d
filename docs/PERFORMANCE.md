# Performance

## Baselines & Budgets
Tool of record: `just bench` (isolated temporary `HOME` / `XDG_CACHE_HOME` running `.#emacs-temp-all-features --batch`), `nix path-info -Sh`, and live `emacsclient` probes.

| Metric (p50/p95, throughput, cost) | Baseline (2026-12-16) | Post-Phase-5 (2026-12-17) | Budget | Gate |
|---|---|---|---|---|
| Cold startup p50 / p95 (`just bench`, 5 runs) | `745.39 ms` / `769.15 ms` (min `728.88`, max `769.15`; pre-P5 `754.94` / `782.75`) | **`360.51 ms` / `370.87 ms`** (min `354.04`) | `<= 350 ms` p50 / `<= 400 ms` p95 (with active UX modes; ~360 ms accepted without stripping interactive UX) | `just check` ([check.sh](file:///home/klchen/my/.emacs.d/tests/check.sh) `total_ms <= 600` CI ceiling) & [ci.yml](file:///home/klchen/my/.emacs.d/.github/workflows/ci.yml) |
| Startup loaded features (`just bench`) | `644` (645 debug; pre-P5 `654`) | **`429`** (`430` debug) | `<= 350` stretch / `<= 450` CI smoke (remaining features belong to intentional startup UX: `dashboard`/`ffap`/`url-vars`, `projectile`/`compile`/`ibuffer`, `diff-hl`/`vc`, `doom-modeline`, `posframe`, `meow`, `ef-themes`, `corfu`, `vertico`) | `just check` ([check.sh](file:///home/klchen/my/.emacs.d/tests/check.sh) `features <= 450`) & [ci.yml](file:///home/klchen/my/.emacs.d/.github/workflows/ci.yml) |
| `org` loaded during cold startup (`--debug-init` `benchmark-init`) | `291.02 ms` (40% of cold startup) | **`0 ms`** (`featurep 'org` = `nil`) | `0 ms` (deferred) | `kl-test-phase5-org-and-package-deferred` (`just check`) |
| `package.el` loaded during cold startup | `28.08 ms` (pre-P5 `9.78 ms`) | **`0 ms`** (`featurep 'package` = `nil`) | `0 ms` (deferred) | `kl-test-phase5-org-and-package-deferred` (`just check`) |
| `bmg/vulpea-project-p` (302-line synthetic Org, `just bench`) | `4.56 ms/call` (pre-P5 `4.18 ms/call`; `find-file` + `before-save`) | **`0.02 ms/call`** (`before-save-hook` only) | `<= 1.0 ms/call` (save-only) | `just check` ([check.sh](file:///home/klchen/my/.emacs.d/tests/check.sh) `per_call_ms <= 1.0`) & [ci.yml](file:///home/klchen/my/.emacs.d/.github/workflows/ci.yml) |
| `emacs-treesit-grammars` closure (`nix path-info -Sh`) | `316.3 MiB` (total `emacs-env-all-features` `4.9 GiB`, post-P2 `4.6 GiB`) | **`66.1 MiB`** (`19.1 MiB` net grammars over `47.0 MiB` shared `glibc`/`gcc-lib` floor; total `4.4 GiB`) | `<= 75 MiB` total (`<= 25 MiB` net grammar delta; updated from `60 MiB` after measuring shared runtime floor) | Phase 5 `nix path-info` |
| Live `my/setup-fonts` / `bmg/vulpea-project-files` (`emacsclient`) | `1.28 ms` / `0.18 ms` | Once/daemon (`kl/fonts-initialized`) / `0.18 ms` | `< 5 ms` / `< 2 ms` | Observe only (not bottlenecks) |

## Load Reality
- **Runtime:** Emacs `32.0.50` (`emacs-igc-pgtk` daemon on Linux; `emacs-igc` on macOS). Live daemon `emacs-init-time`: `0.685137s`, `850` loaded features, active GUI frames `(color t)`.
- **Startup GC:** `gc_done = 0`, `gc_elapsed_ms = 0.00` during cold batch startup under `emacs-igc`.
- **Tangled config size:** `early-init.el` = `194` lines, `init.el` = `1,775` lines (`1,969` lines total).
- **Packages:** `151` Twist-locked Elisp packages loaded via `site-start.el` (`site_start_ms` = `24.75–27.47 ms`).
- **Live corpus (`~/.local/share/emacs/org-roam.db`):** `1,462` nodes, `250` tags, `1,496` files.

## Profile Findings
| Hotspot | Evidence (profiler/APM) | Suspected cause | Fix | Status |
|---|---|---|---|---|
| `org` cascade at startup | `benchmark-init` (`--debug-init`): `org` total `291.02 ms`, `ob-core` `24.29 ms`, `org-agenda` `16.13 ms`, `org-element` `9.69 ms` | Top-level `(require 'org-wiki-memory)` forces `org-wiki-mcp` → `org-wiki` → `org`, triggering all `(:load-after org)` cascades (`org-roam`, `chai`, `vulpea`, etc.) | Deferred `org-wiki-memory` to `after-init-hook` 1s idle timer; removed eager `(:require ...)` from `org-wiki`/`chai`; removed `(agenda . 5)` from `dashboard-items` (D9=A) | done (Phase 5) |
| `agent-shell` & `org-wiki-qmd` at startup | `benchmark-init`: `agent-shell` `54.63 ms` total (`56.65 ms` pre-P5), `mcp-server-lib-commands` `29.86 ms`, `org-wiki-qmd` `27.31 ms` | Pulled in eagerly by top-level `(require 'org-wiki-memory)` and `(setup org-wiki (:require ... org-wiki-qmd org-wiki-digest))` | Deferred via `kl/org-wiki-memory-register-workspaces` and `org-wiki` `:when-loaded`; autoloaded `org-wiki-command-map` via `define-key` | done (Phase 5) |
| `package.el` loaded despite being disabled | `benchmark-init`: `package` `28.08 ms` total (pre-P5 `9.78 ms`) | Runtime `require` trace showed `vulpea` calling `(require 'package)` via `org-roam` -> `org-agenda` cascade | Eliminating synchronous `org`/`org-roam`/`vulpea` cascade reduced startup `package.el` load to `0 ms` | done (Phase 5) |
| `emacs-treesit-grammars` closure | `nix path-info -Sh`: `316.3 MiB` (inside `4.9 GiB` / post-P2 `4.6 GiB` closure) | `nix/lib/makeConfig.nix` used `pkgs.tree-sitter.allGrammars` unconditionally | Replaced with explicit 29-grammar allowlist via `treesit-grammars.with-grammars` (Decision 4A) -> `66.1 MiB` (`4.4 GiB` total) | done (Phase 5) |
| `bmg/vulpea-project-p` full buffer parse | `just bench`: `4.56 ms/call` (pre-P5 `4.18 ms/call`) on 302-line Org buffer | Runs `(org-element-parse-buffer 'headline)` on both `find-file-hook` and `before-save-hook` | Replaced with regex scan over `org-not-done-heading-regexp` skipping source/example blocks; removed `find-file-hook` trigger -> `0.02 ms/call` | done (Phase 5) |
| Disproved suspect: `my/setup-fonts` | Live `emacsclient` GUI frame probe: `1.28 ms` | 25 `set-fontset-font` calls are fast (~1.3ms total), though daemon mode repeated them on every new frame | Guarded daemon `after-make-frame-functions` with `kl/fonts-initialized` (`my/reload-fonts` resets flag) | done (Phase 5) |
| Disproved suspect: `bmg/vulpea-project-files` | Live `emacsclient`: `0.18 ms` (9 files across 250 tags); `EXPLAIN QUERY PLAN`: `SCAN tags` + PK `nodes` lookup | Small `tags` table (250 rows) keeps scan sub-millisecond; note `"roam-agenda"` tag coexists with `"org-roam-agenda"` | Switched `LIKE` to exact `(= tag "org-roam-agenda")` and documented rebuild/invalidation contract in [ARCHITECTURE.md](file:///home/klchen/my/.emacs.d/docs/ARCHITECTURE.md) | done (Phase 6) |

## Optimization Ledger
| Change | Before | After | Verdict (keep/revert) | Date |
|---|---|---|---|---|
| **Move 2.1:** Move desktop fonts out of `:nixpkgs` to `home-module.nix` | `emacs-env-all-features` `4.9 GiB` (15 font `/bin` dirs on `exec-path`) | `4.6 GiB` (0 font dirs on `exec-path`) | keep | 2026-12-17 |
| **Move 5.1:** Defer `org-wiki-memory`, `org-wiki`, `chai`; drop `(agenda . 5)` & redundant `(:load-after nerd-icons)` on `dashboard` | `p50=754.94 ms`, `p95=782.75 ms`, `features=654`, `org=291.00 ms`, `package=9.78 ms` | `p50=369.05 ms`, `p95=370.88 ms` (`min=358.96`), `features=434`, `org=0 ms`, `package=0 ms` | keep | 2026-12-17 |
| **Move 5.2a:** Defer `consult` (`(:autoload-this)` + `keymap-set` on `kl-search-prefix-map` + `consult-xref` `(with-eval-after-load 'xref ...)`) | `p50=369.05 ms`, `p95=370.88 ms`, `features=434` | `p50=368.43 ms`, `p95=370.40 ms` (`min=358.84`), `features=431` | keep | 2026-12-17 |
| **Move 5.2b:** Defer `tempel` (remove `(:load-after corfu)`) & remove redundant `(:load-after modus-themes)` on `ef-themes` | `p50=368.43 ms`, `p95=370.40 ms`, `features=431` | `p50=361.91 ms`, `p95=381.55 ms` (`min=355.01`), `features=429` | keep | 2026-12-17 |
| **Move 5.3:** Replace `bmg/vulpea-project-p` AST parse with regex scan + remove `find-file-hook` | `4.18 ms/call` (`4.56 ms` P1), `find-file` + `before-save`; `p50=361.91 ms` | `0.02 ms/call` (~200x faster), `before-save-hook` only; `p50=360.51 ms`, `p95=370.87 ms` (`min=354.04`), `features=429` | keep | 2026-12-17 |
| **Move 5.4:** Replace `pkgs.tree-sitter.allGrammars` with 29-grammar allowlist in `nix/lib/makeConfig.nix` | `emacs-treesit-grammars=316.3 MiB`, `emacs-env-all-features=4.6 GiB` | `emacs-treesit-grammars=66.1 MiB` (`19.1 MiB` net grammars over `47.0 MiB` `glibc`/`gcc-lib`), `emacs-env-all-features=4.4 GiB` | keep | 2026-12-17 |
| **Move 5.5:** Guard daemon `after-make-frame-functions` font setup with `kl/fonts-initialized` | Re-ran ~25 `set-fontset-font`/face calls (`1.28 ms`) on every `emacsclient -c` frame | Initialized once per daemon graphic session (`my/reload-fonts` resets flag); batch `24/24` green | keep | 2026-12-17 |
