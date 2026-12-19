# Architecture Optimization Plan

## Context
- **Date started:** 2026-12-16
- **System:** Nix Flake (`flake-parts` + `emacs-twist` + `org-babel`) literate Emacs configuration ([README.org](file:///home/klchen/my/.emacs.d/README.org), Linux `emacs-igc-pgtk` / macOS `emacs-igc`)
- **Goal:** Fix all identified defects, clarify Nix/Elisp boundaries and subsystem ownership, optimize measurable startup/runtime/closure performance, and lock in CI regression gates.
- **Hot paths in scope:** Cold startup (`early-init.el` + `init.el`), daemon frame creation & font setup, `prog-mode` & `org-mode`/`org-roam`/`org-wiki` open/save paths, Nix evaluation & closure size
- **Mode:** skills-installed

## Phase Status
| Phase | Skill | Status | Artifact | Date |
|---|---|---|---|---|
| 1 | working-with-legacy-code | done | TESTING.md, TECH-DEBT.md, PERFORMANCE.md | 2026-12-16 |
| 2 | clean-architecture | done | ARCHITECTURE.md | 2026-12-17 |
| 3 | software-design-philosophy | done | TECH-DEBT.md | 2026-12-17 |
| 4 | refactoring-patterns | done | TECH-DEBT.md, TESTING.md | 2026-12-17 |
| 5 | system-design | done | PERFORMANCE.md, ARCHITECTURE.md | 2026-12-17 |
| 6 | ddia-systems | done | ARCHITECTURE.md, PERFORMANCE.md | 2026-12-17 |
| 7 | release-it | done | RELIABILITY.md | 2026-12-17 |
| 8 | pragmatic-programmer | done | PERFORMANCE.md, TECH-DEBT.md, TESTING.md | 2026-12-18 |

Statuses: pending · in-progress · awaiting-evidence · done · deferred: <reason> · skipped: <reason>
A phase parked at `awaiting-evidence` carries a Next Actions row naming the evidence owed, its owner,
and the date — otherwise the next session cannot tell what it is waiting for.

## Key Decisions
| Date | Phase | Decision | Rationale |
|---|---|---|---|
| 2026-12-16 | Intake | **1B — Project management:** Keep `projectile` and rebind `kl-project-prefix-map` (`C-c p`) to `projectile-*`; keep `dashboard-projects-backend 'projectile`. | User-confirmed preference; aligns `C-c p` bindings with `dashboard`'s projectile backend instead of running dual project managers. |
| 2026-12-16 | Intake | **2C — Session management:** Keep `easysession` only and remove `tabspaces`; resolve `C-c s` keybinding conflict with `kl-search-prefix-map` and fix lazy-loading activation. | User-confirmed preference; eliminates dual auto-restoring session systems and prefix conflict. |
| 2026-12-16 | Intake | **3A — Diagnostics:** Standardize on built-in `flymake` (native to `eglot`) with `flyover-checkers '(flymake)`; remove `flycheck`. | User-confirmed preference; integrates `eglot` diagnostics natively without maintaining a separate `flycheck` bridge. |
| 2026-12-16 | Intake | **4A — Tree-sitter grammars:** Replace `pkgs.tree-sitter.allGrammars` in `nix/lib/makeConfig.nix` with an explicit allowlist of languages configured in `README.org`. | User-confirmed preference; avoids building/shipping unused grammars and shrinks the Nix closure. |
| 2026-12-16 | Intake | **5A — Archived/dead components:** Remove unused `reader` override, `pkgs/by-name/render-core`, `nix/twist/recipes/reader`, `flake-module.nix` `render-core` export, and `nix/twist/recipes/eglot-booster`. | User-confirmed preference; removes dead/archived packaging code while preserving `home-module.nix`. |
| 2026-12-16 | Intake | **6A — Startup deferral:** Defer `org-wiki-memory` registration to `after-init-hook`/idle; decide `dashboard` `agenda` item based on Phase 1 `benchmark-init` data. | User-confirmed preference; avoids synchronous startup work before profiling determines exact `dashboard` agenda cost. |
| 2026-12-16 | Intake | **7A — Git commits:** No automated `git commit`; keep changes cleanly verified and ready for user review and GPG-signed commit per `.conform.yaml`. | User-confirmed preference; respects repository GPG signing policy and user review workflow. |
| 2026-12-16 | Phase 1 | **D8 = A — Deprecate `:option`:** Migrate `(:option ...)` forms to Emacs built-in `setopt` during Phases 3–4. | `setup.el` 1.5.1 officially deprecates `:option` in favor of `setopt`; migrating clears deprecation debt cleanly. |
| 2026-12-16 | Phase 1 | **D9 = A — `dashboard` `agenda` item:** Remove `(agenda . 5)` from `dashboard-items` in Phase 5 and measure before/after impact against the `0 ms` deferred `org` budget. | `org` startup cascade consumes `291 ms` (40% of cold startup); keeping `agenda` in `dashboard` would re-trigger `org-agenda` on startup. |

## Next Actions
- [ ] User reviews `git diff` / `git status` and creates GPG-signed Conventional Commits (`refactor(flake)`/`refactor(editor)`/`fix(editor)`/`pref(editor)`/`pref(flake)`/`docs`/`ci` per [.conform.yaml](file:///home/klchen/my/.emacs.d/.conform.yaml) — Decision 7A) (user, 2026-12-18)
