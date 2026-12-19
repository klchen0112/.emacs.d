# Architecture

## System Context
A literate Emacs configuration built with Nix Flakes (`flake-parts` + `emacs-twist` + `org-babel`). All Emacs configuration originates in [README.org](file:///home/klchen/my/.emacs.d/README.org), which Nix filters and tangles into `early-init.el` and `init.el`, wraps around `emacs-igc-pgtk` (Linux) / `emacs-igc` (macOS), and locks 151 Elisp packages in `nix/twist/lock`. Runtime load characteristics and corpus volumes are tracked in [PERFORMANCE.md](file:///home/klchen/my/.emacs.d/docs/PERFORMANCE.md) `## Load Reality`.

## Layer Map & Dependency Rule
Source dependencies flow inward toward editor policy:

```
Isolated Tests (tests/, Justfile)
  └──► Nix / Twist Composition Root (flake.nix, flake-module.nix, nix/lib/makeConfig.nix, modules/home-module.nix)
         └──► Platform & DSL Adapters (early-init.el setup macros, OS/path guards, :nixpkgs CLI bindings)
                └──► Editor Policy & Workflows (README.org init.el: UI, Meow, Completion, Org/Wiki, Eglot)
```

| Violation | Location | Fix | Status |
|---|---|---|---|
| `home-module.nix` referenced undeclared `cfg.settings.extraFeatures` instead of `cfg.settings.features` (`DEBT-17`) | [home-module.nix](file:///home/klchen/my/.emacs.d/modules/home-module.nix#L59) | Replaced with `cfg.settings.features` and verified offline `homeModules.twist` evaluation | done |
| `flake-module.nix` duplicated local overlay attrs and `initEl-all-features` generation (`DEBT-18`) | [flake-module.nix](file:///home/klchen/my/.emacs.d/flake-module.nix#L26-L118) | Extracted `mkLocalOverlay` helper and reused `initEl-all-features` | done |
| Desktop fonts declared via `:nixpkgs` in `README.org` polluted Emacs `exec-path` and inflated wrapper closure (`4.9 GiB`) | [README.org](file:///home/klchen/my/.emacs.d/README.org) (`** font`), [home-module.nix](file:///home/klchen/my/.emacs.d/modules/home-module.nix) | Moved fonts exclusively to `home-module.nix` `home.packages`; closure dropped to `4.6 GiB` and font `/bin` entries cleared from `exec-path` | done |
| Dead/archived packaging artifacts (`reader`, `render-core`, `eglot-booster`) kept in flake/overrides/recipes | `pkgs/by-name/render-core`, `nix/twist/recipes/{reader,eglot-booster}`, [package-overrides.nix](file:///home/klchen/my/.emacs.d/nix/twist/package-overrides.nix) | Removed archived `render-core`, `reader`, `eglot-booster` recipes/overrides and `:ARCHIVE:` `reader` heading | done |
| Mixed `:early:` heading under `* UI` and missing tangle property drawer on `* Apps` | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Moved `Disable GUI components :early:` under `* Early :early:` and added `:header-args:emacs-lisp: :tangle init.el` to `* Apps` | done |
| Broken Doom `IS-WSL` check and hardcoded macOS/npm paths leaking environment assumptions | [README.org](file:///home/klchen/my/.emacs.d/README.org) (`Constants`, `org-download`, `org-wiki`) | Replaced with `WSL_DISTRO_NAME` check, OS-aware `org-download-image-dir`, and `(executable-find "qmd")` fallback | done |
| Overlapping subsystems (`project.el` vs `projectile`, `tabspaces` vs `easysession` on `C-c s`, `flycheck` vs `flymake`/`eglot`) (`DEBT-19`) | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Standardized on `projectile` (`C-c p`), `easysession` (`C-c S`, removed `tabspaces`), and `flymake` + `flyover` (removed `flycheck`) | done |
| `nix/lib/makeConfig.nix` shipped `pkgs.tree-sitter.allGrammars` (`316.3 MiB`) unconditionally | [makeConfig.nix](file:///home/klchen/my/.emacs.d/nix/lib/makeConfig.nix#L63-L96) | Switched to explicit 29-grammar allowlist (`66.1 MiB` closure, `19.1 MiB` net grammars; total `4.4 GiB`, Phase 5) | done |

## Bounded Contexts & Context Map
- **Nix Packaging & Locking (`nix/`, `flake-module.nix`, `modules/home-module.nix`)**: Tangling `README.org` via `org-babel`, building `emacs-igc*` + Twist package sets, assembling Home Manager font/CLI packages.
- **Emacs Core & UX (`early-init.el`, `Basic setting`, `UI`, `Editor & Keybindings`, `Navigation`)**: `setup.el` DSL, Meow modal editing, Vertico/Orderless/Corfu/Consult/Embark completion, `projectile` project switching, `easysession` persistence.
- **Development & Knowledge (`Development`, `Writing`, `Major modes`, `Apps`)**: `eglot` + `flymake` + `flyover`, `dape`, `org` / `org-roam` / `org-wiki` + `org-wiki-memory` MCP, `chai`, `citar`, `gptel`, `agent-shell`.

## Domain Glossary (Ubiquitous Language)
| Term | Meaning | Code name |
|---|---|---|
| Literate source | Single Org source tangled into `early-init.el` and `init.el` | `README.org` |
| Twist environment | Immutable Nix derivation bundling Emacs + locked Elisp + `site-start.el` | `emacs-env-all-features` |
| Isolated test wrapper | Wrapper creating disposable `--init-directory` per invocation | `emacs-temp-all-features` |
| Prefix map | `C-c <letter>` namespace keymaps for notes/code/search/window/project | `kl-*-prefix-map` |

## Data & Storage Decisions
- **System of record (plain text + Git):**
  - Configuration & package pins: [README.org](file:///home/klchen/my/.emacs.d/README.org), `flake.lock`, and `nix/twist/lock/flake.lock` (all immutable inputs locked in Git; Nix builds reproducibly into `/nix/store`).
  - Notes & knowledge corpus: Org files under `~/org` (`1,496` files), imported highlights under `~/Documents/chai/library/` (inline `[[chai:TYPE][TEXT]]` links and `#+BEGIN_CHAI_COMMENT` blocks), and `~/org/wiki/agent-memory/`. Every derived database can be discarded and regenerated from these files without data loss.
- **Derived indexes & rebuild/invalidation contracts:**
  - **Org-roam / Vulpea SQLite (`~/.local/share/emacs/org-roam.db`):** EmacSQL + SQLite B-tree storing `1,462` nodes and `250` tags (`EXPLAIN QUERY PLAN` confirms `SCAN tags` + primary-key `nodes` lookup, `0.18 ms`). Kept in sync incrementally by `org-roam-db-autosync` and `before-save-hook` (`bmg/vulpea-project-update-tag`, save-only since Phase 5); full rebuild via `org-roam-db-sync`. `bmg/vulpea-project-files` uses exact `(= tag "org-roam-agenda")` (Phase 6) rather than `LIKE`, preventing substring collisions with the coexisting `"roam-agenda"` tag.
  - **Chai side-car SQLite (`~/Documents/chai/index.db`):** Disposable FTS side-car rebuilt on demand from `~/Documents/chai/library/`.
  - **QMD wiki index (`$XDG_CACHE_HOME/org-wiki/qmd/`):** Manually triggered index (`org-wiki-qmd-setup` / `org-wiki-qmd-sync`), shared by XDG cache path across temporary Emacs instances; `org-wiki-search-backend 'auto` falls back to literal title/body matching if unindexed or unavailable.
- **Editor state stores (single-writer local files):**
  - `recentf` saves up to `500` entries (`recentf-max-saved-items 500`, `recentf-max-menu-items 1000`, `recentf-auto-cleanup 'never` so offline/TRAMP paths are not pruned synchronously).
  - `save-place-mode`, `bookmark` (`bookmark-save-flag t`), `easysession` (`600s` auto-save interval), and `keyfreq` (`keyfreq-autosave-mode`) persist local editor session state outside Git (`~/...` / `$XDG_STATE_HOME` / `user-emacs-directory`).

## Decision Log
| Date | Decision | Why | Alternatives rejected |
|---|---|---|---|
| 2026-12-16 | Keep `projectile` (`C-c p`) and `dashboard-projects-backend 'projectile` (`1B`) | Aligns `kl-project-prefix-map` with `dashboard` instead of running two project trackers | Built-in `project.el` only (`1A`) |
| 2026-12-16 | Keep `easysession` on `C-c S`, drop `tabspaces` (`2C`) | Eliminates dual auto-restoring session systems and `C-c s` collision with `kl-search-prefix-map` | Split `tabspaces`+`easysession` (`2A`), `tabspaces` only (`2B`) |
| 2026-12-16 | Standardize on `flymake` + `flyover`, drop `flycheck` (`3A`) | Native integration with `eglot` without maintaining `flycheck-eglot` | `flycheck` + `flycheck-eglot` (`3B`) |
| 2026-12-16 | Replace `allGrammars` with explicit allowlist (`4A`) | Shrinks `316.3 MiB` Tree-sitter grammar closure to used languages | Keep `allGrammars` (`4B`) |
| 2026-12-16 | Remove `reader`, `render-core`, and `eglot-booster` (`5A`) | Removes dead/archived Nix packaging code | Keep archived files (`5B`) |
| 2026-12-16 | Defer `org-wiki-memory` and remove `(agenda . 5)` from `dashboard-items` (`6A`, `D9=A`) | Eliminates `291 ms` synchronous `org` startup cascade | Synchronous startup (`6B`, `D9=B`) |
| 2026-12-16 | Migrate deprecated `:option` to built-in `setopt` (`D8=A`) | `setup.el` 1.5.1 deprecates `:option` | Keep `:option` (`D8=B`) |
| 2026-12-16 | Move desktop fonts strictly to `home.packages` | `:nixpkgs` only extends `$PATH` and added 300 MiB of font derivations to wrapper closure | Keep fonts in `:nixpkgs` |
