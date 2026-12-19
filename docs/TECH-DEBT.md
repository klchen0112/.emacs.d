# Technical Debt

## Debt Ledger
| Item | Location | Type | Risk | Effort | Priority | Status |
|---|---|---|---|---|---|---|
| `DEBT-01`: `native-comp-verbose` set to `init-file-debug` (`nil`/`t`) instead of integer (`0`/`3`), breaking `comp-log` `>=` checks | [README.org](file:///home/klchen/my/.emacs.d/README.org) (`navive comp`) | Runtime crash | High | S | P0 | done |
| `DEBT-02`: `next-error` and `previous-error` advised with undefined `quiet-function-advice` (`void-function`) | [README.org](file:///home/klchen/my/.emacs.d/README.org) (`Syntax checker`) | Runtime crash | High | S | P0 | done |
| `DEBT-03`: `corfu-atuo-refix` typo leaves `corfu-auto-prefix` unset; `M-0..M-8` bound while `corfu-indexed-start` is `1` | [README.org](file:///home/klchen/my/.emacs.d/README.org#L978-L1002) | Silent bug | Medium | S | P1 | done |
| `DEBT-04`: Activation/bindings trapped inside `:when-loaded` or `:after-loaded` `:bind` (`visual-replace`, `diff-hl`, `cape`, `easysession`, `meow-tree-sitter`, `switch-window` `C-c w`) | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Dead config | High | M | P0 | done |
| `DEBT-05`: `modus-themes-disable-otehr-themes` typo variable | [README.org](file:///home/klchen/my/.emacs.d/README.org#L406) | Silent bug | Low | S | P2 | done |
| `DEBT-06`: Meow normal binding `"\\"` bound to undefined `qutoed-insert` | [README.org](file:///home/klchen/my/.emacs.d/README.org#L867) | Runtime error | Medium | S | P1 | done |
| `DEBT-07`: Major mode & Citar typos (`"Dockerfie"`, `LaTex-moed`, `citar-notes-paths '(kl/bib-notes)`) | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Silent bug | Medium | S | P1 | done |
| `DEBT-08`: `org-latex-preview` uses `(:hook org-mode)` instead of `(:hook-into org-mode)`, inverting hook | [README.org](file:///home/klchen/my/.emacs.d/README.org#L1575-L1577) | Silent bug | Medium | S | P1 | done |
| `DEBT-09`: `keyfreq-autosavemode` typo variable and `(:option keyfreq-mode 1)` without enabling minor modes | [README.org](file:///home/klchen/my/.emacs.d/README.org#L337-L343) | Silent bug | Low | S | P2 | done |
| `DEBT-10`: `:match-file` runs `wildcard-to-regexp`, corrupting `".h"`, `".pdf"`, `"\\.py\\'"`, `"\\.nix\\'"`, `"\\.rs\\'"`, etc. | [README.org](file:///home/klchen/my/.emacs.d/README.org) (`Major modes`) | Silent bug | High | M | P0 | done |
| `DEBT-11`: Custom `setup` macros defective (`:package` lacks `:repeatable t`/`:shorthand`; `:reformatters` `:documentation` misplaced; `:prefix-map` mutates at macroexpand time; stray `:yes`/`:config`) | [README.org](file:///home/klchen/my/.emacs.d/README.org#L100-L231) | DSL defect | High | M | P1 | done |
| `DEBT-12`: `dape` hooks unquoted with `daep-breakpoint-load` and `kill-emasc-hook` typos | [README.org](file:///home/klchen/my/.emacs.d/README.org#L1488-L1498) | Runtime crash | High | S | P0 | done |
| `DEBT-13`: `sis-ism-lazyman-config` double-quoted `'fcitx5`, `sis-global-inline-mode` not called, `#'meow-insert-exit-hook` sharp-quoted | [README.org](file:///home/klchen/my/.emacs.d/README.org#L2057-L2070) | Silent bug | Medium | S | P1 | done |
| `DEBT-14`: `org-super-agenda-mode` and `citar-org-roam-mode` written as bare symbols in `(:when-loaded ...)` | [README.org](file:///home/klchen/my/.emacs.d/README.org#L1660-L2054) | Dead config | Medium | S | P1 | done |
| `DEBT-15`: Sharp-quoted hook variables (`#'eglot-mode-hook`, `#'completion-at-point-functions`, `#'meow-insert-exit-hook`) and 3 `memql` literal-list byte-compile warnings | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Compiler warning / bug | Medium | S | P1 | done |
| `DEBT-16`: Org `tab-width 2` runtime warning; Emacs 32 `eglot-code-action-indications` / `eglot-confirm-server-edits` `defvaralias` warnings | [README.org](file:///home/klchen/my/.emacs.d/README.org#L717-L1460) | Runtime warning | Low | S | P2 | done |
| `DEBT-17`: `home-module.nix` references non-existent `cfg.settings.extraFeatures` (latent failure once `@feature` tags are used) | [home-module.nix](file:///home/klchen/my/.emacs.d/modules/home-module.nix#L59) | Nix eval defect | High | S | P0 | done |
| `DEBT-18`: `flake-module.nix` duplicates overlay and `initEl-all-features`; `:nixpkgs` font list pollutes `$PATH` instead of `home-module.nix`; dead `reader`/`render-core`/`eglot-booster` artifacts | [flake-module.nix](file:///home/klchen/my/.emacs.d/flake-module.nix#L45-L118) | Architecture / bloat | Medium | M | P1 | done |
| `DEBT-19`: Overlapping subsystems (`project.el` vs `projectile`, `easysession` vs `tabspaces` + `C-c s` conflict, `flycheck` vs `flymake`/`eglot`) | [README.org](file:///home/klchen/my/.emacs.d/README.org#L901-L1306) | Architecture drift | High | M | P0 | done |
| `DEBT-20`: Top-level `(require 'org-wiki-memory)` forces synchronous `org` + `agent-shell` + `org-wiki-qmd` + `(:load-after org)` cascade (`291 ms`) | [README.org](file:///home/klchen/my/.emacs.d/README.org#L1930-L1980) | Perf bottleneck | High | M | P0 | done |
| `DEBT-21`: `setup.el` 1.5.1 deprecates `:option` in favor of `setopt` (plus `59` trailing `'slient` in `early-init.el`) | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Deprecation debt | Low | M | P2 | done |
| `DEBT-22`: `.github/workflows/update-packages.yml` risks 60 req/h anonymous GitHub limit; no PR verification CI workflow | [update-packages.yml](file:///home/klchen/my/.emacs.d/.github/workflows/update-packages.yml#L26-L31), [ci.yml](file:///home/klchen/my/.emacs.d/.github/workflows/ci.yml) | CI reliability | Medium | S | P1 | done |
| `DEBT-23`: `(setup elisp-mode ...)` attaches hooks to `elisp-mode-hook` instead of `emacs-lisp-mode-hook` (`elisp-mode` is the feature name; the major mode is `emacs-lisp-mode`) | [README.org](file:///home/klchen/my/.emacs.d/README.org#L2104-L2107) | Silent bug | Medium | S | P1 | done |

## Smell Inventory
| Smell | Location | Refactoring | Status |
|---|---|---|---|
| Defective custom `setup` macros (`:package`, `:reformatters`, `:nixpkgs`, `:prefix-map`, `:org-babel-language` `memql`) | [README.org](file:///home/klchen/my/.emacs.d/README.org#L100-L231) | Fixed lexical arg naming, added `:repeatable t` / `:shorthand`, moved `:documentation` inside `setup-define`, deferred `define-prefix-command` to runtime, added `:test #'equal` (Phase 3) | done |
| Shallow empty/no-op `(setup ...)` wrappers & dead commented blocks (`load path`, `treesit`, `Ident`, `Coverage`, `Occur`, `compile`, `outline`, `json-navigator`, `bash`, `ruby`, `repl-toggle`, `rime`, `rustic`, `citar-embark`) | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Pruned empty setup shells and stale commented blocks (Phase 3) | done |
| `:bind` / `:when-loaded` trapped activations (`visual-replace`, `diff-hl`, `cape`, `meow-tree-sitter`, `magit`, `switch-window`, `eglot`, `format-all`) | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Switched always-present bindings to `keymap-set` / `define-key` and hooked minor modes directly on `after-init-hook` or autoloaded commands (Phase 4) | done |
| Regex patterns passed to glob-only `:match-file` | [README.org](file:///home/klchen/my/.emacs.d/README.org) (`Major modes`) | Converted all regexps (`\\.py\\'`, `".h"`, etc.) to wildcard globs (`*.py`, `*.h`) and added `go-mod-ts` / `go-work-ts` (Phase 4) | done |
| Unquoted / sharp-quoted hook variables, bare mode symbols, typo symbols, deprecated `(:option ...)` & `'slient`, `org-mode` `tab-width 2`, eager Emacs 32 `eglot` alias assignments | [README.org](file:///home/klchen/my/.emacs.d/README.org) | Migrated all `(:option ...)` to `setopt`, activated minor modes cleanly, fixed all hook quotes/typos, guarded `org-latex-preview` availability, moved `eglot` refactor options into `:when-loaded` (Phase 4) | done |

## Sprout / Wrap Register
- None active (`tests/characterization-test.el` and `tests/bench-startup.el` are permanent safety-net harnesses).

## Debt Budget & Broken-Windows Policy
- **Zero broken-windows baseline:** Every change to [README.org](file:///home/klchen/my/.emacs.d/README.org), `nix/`, or `modules/` must pass `just check` (26+ ERT tests, 0 strict byte-compile warnings, `homeModules.twist` offline eval, and startup/Vulpea budget smoke checks) before review or commit.
- **Per-change debt budget:** Reserve ~15–20% capacity in maintenance/upgrade PRs to clean touched areas (`setup` forms, obsolete symbols, dead package overrides) rather than layering workarounds on top of warnings.
- **Tracking deferred items:** Any intentional shortcut or upstream limitation that cannot be fixed immediately must be logged in `## Debt Ledger` above with owner, risk, priority, and a verification test before merging.
- **Scheduled dependency hygiene:** Monthly automated PRs (`update-flake.yml` and `update-packages.yml`, authenticated via `GITHUB_TOKEN`) run through `.github/workflows/ci.yml` (`checks`) before merge.

## Adopted Conventions
- **`setup.el` option customization:** Use Emacs built-in `setopt` instead of deprecated `(:option ...)`. Exception: upstream options with mismatched `defcustom` `:type` vs expected runtime value (currently `consult-org-roam-buffer-narrow-key` `?r`) use `setq` with a brief inline comment explaining why.
- **Keybindings on `kl-*-prefix-map`s:** Use top-level `keymap-set` (or `define-key` for symbol-named autoloaded keymaps like `org-wiki-command-map`) rather than `:bind` (which runs `:after-loaded` and delays bindings until feature load).
- **`:match-file` patterns:** Pass shell wildcard globs (`*.py`, `Dockerfile`), never Elisp regexps (`\\.py\\'`), because `setup.el` passes arguments through `wildcard-to-regexp`.
- **Hooks & advice:** Always regular-quote hook variables (`'prog-mode-hook`) and sharp-quote callback functions (`#'fn`); express non-trivial inline hooks as named functions when testable.
- **Nix vs Home Manager boundary:** Use `:nixpkgs` inside `README.org` strictly for CLI binaries needed on Emacs `exec-path`; install desktop fonts in [home-module.nix](file:///home/klchen/my/.emacs.d/modules/home-module.nix) `home.packages`.
- **Git & verification:** No automated `git commit` (Decision 7A); `just check` must pass `26/26` ERT tests, `0` strict byte-compile warnings, `homeModules.twist` eval, and budget gates before review and GPG-signed commit per [.conform.yaml](file:///home/klchen/my/.emacs.d/.conform.yaml).
