;;; characterization-test.el --- Phase 1 characterization safety net -*- lexical-binding: t; -*-

;;; Commentary:
;; Characterization tests for the untouched Emacs configuration.
;; Pins both currently working behavior (so later refactors preserve it)
;; and known bugs/quirks (marked with BUG (DEBT-XX)) as observed at runtime.
;;
;; Must run in an isolated HOME / XDG_CACHE_HOME via `just test'.

;;; Code:

(require 'ert)

;; Under `--batch', `init-file-user' is nil, so Twist's `site-start.el' skips
;; loading the 151 package *-autoloads.el files.  Activate them identically to
;; interactive startup before loading `early-init.el' and `init.el'.
(unless (boundp 'twist-running-emacs)
  (let ((init-file-user ""))
    (load "site-start" nil 'nomessage)))

(defvar kl-test--startup-error nil
  "Error signaled while loading early-init.el / init.el, if any.")

(defvar kl-test--startup-loaded nil
  "Non-nil once the target configuration has been loaded.")

(defun kl-test--load-config-once ()
  "Load `early-init.el', `init.el', and startup hooks once."
  (unless kl-test--startup-loaded
    (setq kl-test--startup-loaded t)
    (condition-case err
        (let ((early (expand-file-name "early-init.el" user-emacs-directory))
              (init (expand-file-name "init.el" user-emacs-directory)))
          (when (file-exists-p early)
            (load early nil 'nomessage))
          (when (file-exists-p init)
            (load init nil 'nomessage))
          (run-hooks 'after-init-hook)
          (run-hooks 'emacs-startup-hook))
      (error
       (setq kl-test--startup-error err)))))

(kl-test--load-config-once)

(defvar kl-test--eglot-r-at-startup (keymap-lookup kl-code-prefix-map "R")
  "Snapshot of `kl-code-prefix-map' \"R\" immediately after startup.")

(defvar kl-test--format-all-f-at-startup (keymap-lookup kl-code-prefix-map "f")
  "Snapshot of `kl-code-prefix-map' \"f\" immediately after startup.")

(defvar kl-test--org-loaded-at-startup (featurep 'org)
  "Non-nil if `org' was loaded synchronously during startup.")

(defvar kl-test--package-loaded-at-startup (featurep 'package)
  "Non-nil if `package' was loaded synchronously during startup.")

;;; ----------------------------------------------------------------------------
;;; 1. Startup & Currently Working Behaviors (Regression Guardrails)
;;; ----------------------------------------------------------------------------

(ert-deftest kl-test-startup-no-fatal-error ()
  "Config loads and runs init/startup hooks without a fatal error."
  (should-not kl-test--startup-error))

(ert-deftest kl-test-prefix-keymaps-bound ()
  "Core C-c prefix maps exist, define commands, and are bound by symbol under `mode-specific-map'."
  (dolist (entry '(("n" . kl-notes-prefix-map)
                   ("z" . kl-code-prefix-map)
                   ("s" . kl-search-prefix-map)
                   ("w" . kl-window-prefix-map)
                   ("p" . kl-project-prefix-map)))
    (should (keymapp (symbol-value (cdr entry))))
    (should (eq (keymap-lookup mode-specific-map (car entry))
                (cdr entry)))
    (should (eq (symbol-function (cdr entry))
                (symbol-value (cdr entry))))))

(ert-deftest kl-test-core-global-and-prefix-bindings ()
  "Working global and prefix keybindings remain intact."
  (should (eq (keymap-global-lookup "C-x b") 'consult-buffer))
  (should (eq (keymap-global-lookup "C-x 4 b") 'consult-buffer-other-window))
  (should (eq (keymap-global-lookup "C-x 5 b") 'consult-buffer-other-frame))
  (should (eq (keymap-global-lookup "C-x r b") 'consult-bookmark))
  (should (eq (keymap-global-lookup "M-g g") 'consult-goto-line))
  (should (eq (keymap-global-lookup "M-g i") 'consult-imenu))
  (should (eq (keymap-global-lookup "C-x C-d") 'consult-dir))
  (should (eq (keymap-global-lookup "C-x g") 'magit-status))
  (should (eq (keymap-global-lookup "C-h f") 'helpful-callable))
  (should (eq (keymap-global-lookup "C-h v") 'helpful-variable))
  (should (eq (keymap-global-lookup "C-h k") 'helpful-key))
  (should (eq (keymap-global-lookup "C-h x") 'helpful-command))
  (should (eq (keymap-global-lookup "C-h F") 'helpful-function))
  (should (eq (keymap-lookup kl-search-prefix-map "b") 'consult-line))
  (should (eq (keymap-lookup kl-search-prefix-map "B") 'consult-line-multi))
  (should (eq (keymap-lookup kl-search-prefix-map "p") 'consult-ripgrep))
  (should (eq (keymap-lookup kl-search-prefix-map "f") 'consult-fd))
  (should (eq (keymap-lookup kl-search-prefix-map "F") 'consult-recent-file))
  (should (eq (keymap-lookup kl-notes-prefix-map "f") 'org-roam-node-find))
  (should (eq (keymap-lookup kl-notes-prefix-map "l") 'chai-library-open))
  (should (eq (keymap-lookup kl-notes-prefix-map "b") 'chai-library-open-book))
  (should (eq (keymap-lookup kl-notes-prefix-map "i") 'chai-library-import))
  (should (eq (keymap-lookup kl-notes-prefix-map "u") 'kl/chai-unfill-imported))
  (should (eq (keymap-lookup kl-notes-prefix-map "w") 'org-wiki-command-map))
  (should (eq (keymap-lookup kl-window-prefix-map "o") 'switch-window))
  (should (eq (keymap-lookup kl-window-prefix-map "1") 'switch-window-then-maximize))
  (should (eq (keymap-lookup kl-window-prefix-map "2") 'switch-window-split-below))
  (should (eq (keymap-lookup kl-window-prefix-map "3") 'switch-window-split-right))
  (should (eq (keymap-lookup kl-window-prefix-map "4") 'switch-window-then-delete))
  (should (eq (keymap-lookup kl-code-prefix-map "R") 'eglot-rename))
  (should (eq (keymap-lookup kl-code-prefix-map "d") 'eglot-find-typeDefinition))
  (should (eq (keymap-lookup kl-code-prefix-map "r") 'xref-find-references))
  (should (eq (keymap-lookup kl-code-prefix-map "j") 'xref-find-declaration))
  (should (eq (keymap-lookup kl-code-prefix-map "i") 'eglot-find-implementation))
  (should (eq (keymap-lookup kl-code-prefix-map "f") 'format-all-buffer))
  (should (eq (keymap-lookup kl-code-prefix-map "t") 'hs-toggle-hiding))
  (should (eq (keymap-lookup kl-code-prefix-map "h") 'hs-hide-block))
  (should (eq (keymap-lookup kl-code-prefix-map "s") 'hs-show-block))
  (should (eq (keymap-lookup kl-code-prefix-map "l") 'hs-hide-level))
  (should (eq (keymap-lookup kl-code-prefix-map "H") 'hs-hide-all))
  (should (eq (keymap-lookup kl-code-prefix-map "S") 'hs-show-all)))

(ert-deftest kl-test-core-modes-and-options-active ()
  "Working global modes and options are active after startup."
  (should (bound-and-true-p global-auto-revert-mode))
  (should (bound-and-true-p meow-global-mode))
  (should (bound-and-true-p global-corfu-mode))
  (should (bound-and-true-p vertico-mode))
  (should (bound-and-true-p marginalia-mode))
  (should (bound-and-true-p recentf-mode))
  (should (bound-and-true-p save-place-mode))
  (should (bound-and-true-p auto-save-visited-mode))
  (should (bound-and-true-p envrc-global-mode))
  (should (bound-and-true-p which-key-mode))
  (should (bound-and-true-p doom-modeline-mode))
  (should (bound-and-true-p projectile-mode))
  (should (equal completion-styles '(orderless initials basic))))

(ert-deftest kl-test-local-lisp-load-path ()
  "`kl/add-local-lisp-to-load-path' prepends real package dirs safely and idempotently."
  (let* ((root (make-temp-file "kl-local-lisp-" t))
         (external-pkg (make-temp-file "kl-ext-pkg-" t))
         (pkg-direct (expand-file-name "pkg-direct" root))
         (pkg-symlink (expand-file-name "pkg-symlink" root))
         (pkg-nested (expand-file-name "pkg-nested" root))
         (pkg-nested-lisp (expand-file-name "lisp" pkg-nested))
         (pkg-node-modules (expand-file-name "node_modules/deep" pkg-nested))
         (pkg-ignored (expand-file-name "pkg-ignored" root))
         (pkg-hidden (expand-file-name ".hidden" root))
         (broken-link (expand-file-name "broken-link" root))
         (missing-root (expand-file-name "does-not-exist" root)))
    (unwind-protect
        (progn
          (make-directory pkg-direct t)
          (make-symbolic-link external-pkg pkg-symlink)
          (make-directory pkg-nested-lisp t)
          (make-directory pkg-node-modules t)
          (make-directory pkg-ignored t)
          (write-region "" nil (expand-file-name ".nosearch" pkg-ignored))
          (make-directory pkg-hidden t)
          (make-symbolic-link (expand-file-name "nonexistent-target" root) broken-link)
          (let* ((load-path (copy-sequence load-path))
                 (orig-head (car load-path))
                 (expected (mapcar (lambda (p) (directory-file-name (file-truename p)))
                                   (list root pkg-direct external-pkg pkg-nested pkg-nested-lisp))))
            (kl/add-local-lisp-to-load-path root)
            (kl/add-local-lisp-to-load-path root)
            (let* ((orig-pos (cl-position orig-head load-path :test #'equal))
                   (added-prefix (cl-subseq load-path 0 orig-pos)))
              (should orig-pos)
              (dolist (path expected)
                (should (member path added-prefix))
                (should (= (cl-count path load-path :test #'equal) 1))))
            (dolist (excluded (list pkg-node-modules
                                    (expand-file-name "node_modules" pkg-nested)
                                    pkg-ignored
                                    pkg-hidden
                                    broken-link))
              (should-not (member excluded load-path))
              (should-not (member (directory-file-name (file-truename excluded)) load-path)))
            (let ((before (copy-sequence load-path)))
              (kl/add-local-lisp-to-load-path missing-root)
              (should (equal load-path before)))))
      (delete-directory root t)
      (delete-directory external-pkg t))))

(ert-deftest kl-test-vulpea-project-p-behavior ()
  "Pin `bmg/vulpea-project-p' behavior on synthetic Org buffers."
  (require 'org)
  (with-temp-buffer
    (org-mode)
    (insert "* TODO Open task\n* DONE Finished task\n")
    (should (bmg/vulpea-project-p)))
  (with-temp-buffer
    (org-mode)
    (insert "* DONE Finished task\n* Plain heading\n")
    (should-not (bmg/vulpea-project-p)))
  (with-temp-buffer
    (org-mode)
    (insert "Plain text only\n")
    (should-not (bmg/vulpea-project-p)))
  (with-temp-buffer
    (org-mode)
    (insert "* DONE Finished task\n#+begin_src org\n* TODO Fake heading inside block\n#+end_src\n")
    (should-not (bmg/vulpea-project-p)))
  (require 'vulpea)
  (should (memq #'bmg/vulpea-project-update-tag before-save-hook))
  (should-not (memq #'bmg/vulpea-project-update-tag find-file-hook)))

(ert-deftest kl-test-chai-unfill-imported-behavior ()
  "Pin `kl/chai-unfill-imported' joining wrapped lines in paragraphs."
  (require 'org)
  (with-temp-buffer
    (org-mode)
    (insert "* Chapter 1\n\nFirst wrapped line\nsecond line\nthird line.\n\n- list item\n")
    (kl/chai-unfill-imported)
    (should (string-match-p
             (regexp-quote "First wrapped line second line third line.")
             (buffer-string)))))

(ert-deftest kl-test-phase2-project-boundary ()
  "Phase 2 (1B): `kl-project-prefix-map' binds `projectile-*' commands."
  (should (eq (keymap-lookup kl-project-prefix-map "p") 'projectile-switch-project))
  (should (eq (keymap-lookup kl-project-prefix-map "d") 'projectile-find-dir))
  (should (eq (keymap-lookup kl-project-prefix-map "f") 'projectile-find-file)))

(ert-deftest kl-test-phase2-session-boundary ()
  "Phase 2 (2C): `easysession' replaces `tabspaces' and binds under `C-c S' without colliding with `C-c s'."
  (should-not (featurep 'tabspaces))
  (should (eq (keymap-lookup mode-specific-map "s") 'kl-search-prefix-map))
  (should (eq (keymap-global-lookup "C-c S l") 'easysession-switch-to))
  (should (eq (keymap-global-lookup "C-c S s") 'easysession-save))
  (should (eq (keymap-global-lookup "C-c S L") 'easysession-switch-to-and-restore-geometry))
  (should (eq (keymap-global-lookup "C-c S r") 'easysession-rename))
  (should (eq (keymap-global-lookup "C-c S R") 'easysession-reset))
  (should (eq (keymap-global-lookup "C-c S u") 'easysession-unload))
  (should (eq (keymap-global-lookup "C-c S d") 'easysession-delete)))

(ert-deftest kl-test-phase2-diagnostics-boundary ()
  "Phase 2 (3A): `flymake' + `flyover' replace `flycheck'."
  (should-not (memq 'flycheck-mode (bound-and-true-p prog-mode-hook)))
  (should-not (memq 'flycheck-mode (bound-and-true-p text-mode-hook)))
  (should (memq 'flymake-mode (bound-and-true-p prog-mode-hook)))
  (should (memq 'flyover-mode (bound-and-true-p flymake-mode-hook)))
  (should (equal (bound-and-true-p flyover-checkers) '(flymake))))

(ert-deftest kl-test-phase2-platform-and-path-boundary ()
  "Phase 2: `IS-WSL', `org-download-image-dir', and font-free `exec-path' boundary hold."
  (should (booleanp IS-WSL))
  (when IS-LINUX
    (should-not (string-match-p "Library/Mobile Documents" org-download-image-dir)))
  (let ((font-re (regexp-opt '("noto-fonts" "twemoji" "font-awesome" "lmodern"
                               "hanazono" "overpass" "freefont" "cm-unicode"
                               "material-design-icons" "nerd-fonts"))))
    (should-not (cl-some (lambda (dir) (string-match-p font-re dir)) exec-path))))

;;; ----------------------------------------------------------------------------
;;; 2. Fixed Defects Verification (Flipped from Phase 1 Pins in Phase 4)
;;; ----------------------------------------------------------------------------

(ert-deftest kl-test-debt-01-native-comp-verbose-type ()
  "Phase 4 (DEBT-01): `native-comp-verbose' is an integer (`0' or `3')."
  (should (integerp native-comp-verbose)))

(ert-deftest kl-test-debt-02-quiet-function-advice ()
  "Phase 4 (DEBT-02): `next-error'/`previous-error' use defined `kl/quiet-function-advice'."
  (should (fboundp 'kl/quiet-function-advice))
  (should (advice-member-p #'kl/quiet-function-advice 'next-error))
  (should (advice-member-p #'kl/quiet-function-advice 'previous-error))
  (should-not (advice-member-p #'quiet-function-advice 'next-error)))

(ert-deftest kl-test-debt-03-corfu-prefix-and-index-bindings ()
  "Phase 4 (DEBT-03): `corfu-auto-prefix' is 2 and M-1..M-9 are bound."
  (should (equal corfu-auto-prefix 2))
  (should-not (boundp 'corfu-atuo-refix))
  (should-not (keymap-lookup corfu-mode-map "M-0"))
  (dotimes (i 9)
    (let ((n (1+ i)))
      (should (equal (keymap-lookup corfu-mode-map (format "M-%d" n))
                     (kbd (format "C-%d <tab>" n)))))))

(ert-deftest kl-test-debt-04-startup-activations-and-bindings ()
  "Phase 4 (DEBT-04): Previously trapped modes, capfs, and bindings are active at startup."
  (should (bound-and-true-p visual-replace-global-mode))
  (should (bound-and-true-p global-diff-hl-mode))
  (dolist (capf '(cape-dabbrev cape-file cape-dict cape-elisp-block))
    (should (memq capf (default-value 'completion-at-point-functions))))
  (should (eq (keymap-lookup kl-window-prefix-map "o") 'switch-window))
  (should (eq kl-test--eglot-r-at-startup 'eglot-rename))
  (should (eq kl-test--format-all-f-at-startup 'format-all-buffer))
  (should (featurep 'meow-tree-sitter)))

(ert-deftest kl-test-debt-05-modus-themes-fixed ()
  "Phase 4 (DEBT-05): `modus-themes-disable-other-themes' is set without typo."
  (should (bound-and-true-p modus-themes-disable-other-themes))
  (should-not (boundp 'modus-themes-disable-otehr-themes)))

(ert-deftest kl-test-debt-06-meow-quoted-insert-fixed ()
  "Phase 4 (DEBT-06): Meow normal state binds backslash to `quoted-insert'."
  (let ((cmd (keymap-lookup meow-normal-state-keymap "\\")))
    (should (eq cmd 'quoted-insert))
    (should (fboundp cmd))))

(ert-deftest kl-test-debt-07-major-mode-and-citar-fixed ()
  "Phase 4 (DEBT-07): Dockerfile, LaTeX-mode, and `citar-notes-paths' strings fixed."
  (should (eq (assoc-default "Dockerfile" auto-mode-alist #'string-match-p) 'dockerfile-ts-mode))
  (should (eq (assoc-default "app.dockerfile" auto-mode-alist #'string-match-p) 'dockerfile-ts-mode))
  (should (memq 'citar-capf-setup (bound-and-true-p LaTeX-mode-hook)))
  (should-not (boundp 'LaTex-moed-hook))
  (should (equal citar-bibliography (list kl/bib)))
  (should (equal citar-notes-paths (list kl/bib-notes))))

(ert-deftest kl-test-debt-08-org-latex-preview-hook-fixed ()
  "Phase 4 (DEBT-08): `org-latex-preview-mode' hooks into `org-mode-hook' only when available."
  (should-not (memq 'org-mode (bound-and-true-p org-latex-preview-mode-hook)))
  (if (fboundp 'org-latex-preview-mode)
      (should (memq 'org-latex-preview-mode (bound-and-true-p org-mode-hook)))
    (should-not (memq 'org-latex-preview-mode (bound-and-true-p org-mode-hook)))))

(ert-deftest kl-test-debt-09-keyfreq-modes-active ()
  "Phase 4 (DEBT-09): `keyfreq-mode' and `keyfreq-autosave-mode' are active."
  (should (bound-and-true-p keyfreq-mode))
  (should (bound-and-true-p keyfreq-autosave-mode))
  (should-not (boundp 'keyfreq-autosavemode)))

(ert-deftest kl-test-debt-10-match-file-globs-fixed ()
  "Phase 4 (DEBT-10): `:match-file' glob patterns match intended file names."
  (should (eq (assoc-default "foo.h" auto-mode-alist #'string-match-p) 'c-or-c++-mode))
  (should (eq (assoc-default "foo.pdf" auto-mode-alist #'string-match-p) 'pdf-view-mode))
  (should (eq (assoc-default "foo.py" auto-mode-alist #'string-match-p) 'python-ts-mode))
  (should (eq (assoc-default "foo.nix" auto-mode-alist #'string-match-p) 'nix-ts-mode))
  (should (eq (assoc-default "foo.rs" auto-mode-alist #'string-match-p) 'rust-ts-mode))
  (should (eq (assoc-default "go.mod" auto-mode-alist #'string-match-p) 'go-mod-ts-mode))
  (should (eq (assoc-default "go.work" auto-mode-alist #'string-match-p) 'go-work-ts-mode))
  (should (eq (assoc-default "foo.toml" auto-mode-alist #'string-match-p) 'toml-ts-mode))
  (should (memq (assoc-default "foo.md" auto-mode-alist #'string-match-p)
                '(markdown-mode markdown-ts-mode))))

(ert-deftest kl-test-debt-11-custom-setup-package-macro ()
  "Phase 3: Custom `:package' has `:shorthand' and `:reformatters' has docstring."
  (should (functionp (get :package 'setup-shorthand)))
  (should (stringp (get :reformatters 'setup-documentation))))

(ert-deftest kl-test-debt-12-to-23-phase4-fixes ()
  "Phase 4 (DEBT-12..16, DEBT-21, DEBT-23): dape, sis, hooks, warnings, and setopt."
  ;; DEBT-12: dape loads without typo hooks
  (require 'dape)
  (should (memq #'dape-breakpoint-save kill-emacs-hook))
  (should (memq #'kill-buffer dape-compile-hook))
  (should-not (boundp 'kill-emasc-hook))
  ;; DEBT-13: sis loads cleanly and registers meow-insert-exit-hook
  (require 'sis)
  (should (memq #'sis-set-english (bound-and-true-p meow-insert-exit-hook)))
  ;; DEBT-14: org-super-agenda & citar-org-roam call their mode functions
  (require 'org-super-agenda)
  (should (bound-and-true-p org-super-agenda-mode))
  (require 'citar-org-roam)
  (should (bound-and-true-p citar-org-roam-mode))
  ;; DEBT-21: zero deprecated `(:option ...)' left in tangled init.el
  (with-temp-buffer
    (insert-file-contents (expand-file-name "init.el" user-emacs-directory))
    (should-not (re-search-forward "(:option\\_>" nil t)))
  ;; DEBT-23: emacs-lisp-mode-hook receives flymake/outline/indent-bars
  (dolist (fn '(flymake-mode outline-minor-mode indent-bars-mode))
    (should (memq fn emacs-lisp-mode-hook))))

(ert-deftest kl-test-phase5-org-and-package-deferred ()
  "Phase 5 (6A/D9): `org' and `package' do not load synchronously at startup."
  (should-not kl-test--org-loaded-at-startup)
  (should-not kl-test--package-loaded-at-startup)
  (should (fboundp 'kl/org-wiki-memory-register-workspaces))
  (should-not (assq 'agenda dashboard-items))
  (require 'org-wiki-commands)
  (should (eq (keymap-lookup org-wiki-command-map "i") 'org-wiki-index))
  (should (eq (keymap-lookup org-wiki-command-map "I") 'org-wiki-index-refresh))
  (should (eq (keymap-lookup org-wiki-command-map "a") 'org-wiki-ask))
  (should (eq (keymap-lookup org-wiki-command-map "c") 'org-wiki-chat))
  (should (eq (keymap-lookup org-wiki-command-map "S") 'org-wiki-qmd-setup))
  (should (eq (keymap-lookup org-wiki-command-map "r") 'org-wiki-digest-refresh))
  (should (eq org-wiki-acp-agent-config-function #'agent-shell-pi-make-agent-config)))

(ert-deftest kl-test-phase5-treesit-grammars-available ()
  "Phase 5 (4A): Explicit allowlist provides all configured Tree-sitter grammars."
  (dolist (lang '(bash c cpp dockerfile go gomod gowork java javascript jsdoc json
                  lua markdown markdown-inline nix nu python rust toml tsx
                  typescript yaml zig))
    (should (treesit-language-available-p lang))))

(ert-deftest kl-test-phase6-data-layer ()
  "Phase 6: `recentf' persists 500+ items and `bmg/vulpea-project-files' uses exact tag equality."
  (should (>= recentf-max-saved-items 500))
  (with-temp-buffer
    (insert-file-contents (expand-file-name "init.el" user-emacs-directory))
    (should (re-search-forward "(defun bmg/vulpea-project-files" nil t))
    (should (re-search-forward "(= tag \"org-roam-agenda\")" nil t))
    (goto-char (point-min))
    (should-not (re-search-forward "(like tag" nil t))))

(ert-deftest kl-test-phase7-reliability-hardening ()
  "Phase 7: `eglot' bounds, `org-wiki' fallback/timeout, and workspace failure isolation."
  (should (equal eglot-connect-timeout 15))
  (should (equal (plist-get eglot-events-buffer-config :size)
                 (if init-file-debug 200000 0)))
  (should (eq org-wiki-search-backend 'auto))
  (should (and (stringp org-wiki-qmd-program)
               (> (length org-wiki-qmd-program) 0)))
  (require 'org-wiki-index)
  (require 'org-wiki-acp)
  (should (fboundp 'org-wiki-qmd-autosync-mode))
  (should (fboundp 'org-wiki-index-autosync-mode))
  (require 'org-wiki-digest)
  (should (and (numberp org-wiki-digest-agent-timeout)
               (> org-wiki-digest-agent-timeout 0)))
  (let ((tmp (make-temp-file "kl-ws-" t))
        (warned nil))
    (unwind-protect
        (let ((kl/org-wiki-memory-workspaces (list (cons "test-ws" tmp))))
          (cl-letf (((symbol-function 'org-wiki-memory-enable)
                     (lambda (_id _dir) (error "simulated mcp error")))
                    ((symbol-function 'display-warning)
                     (lambda (type msg &optional _level _buf)
                       (push (list type msg) warned))))
            (kl/org-wiki-memory-register-workspaces)
            (should (= (length warned) 1))
            (should (eq (caar warned) 'org-wiki-memory))))
      (delete-directory tmp t))))

;;; ----------------------------------------------------------------------------
;;; 3. Byte-Compile Diagnostic Report & Strict Gate
;;; ----------------------------------------------------------------------------

(defun kl-test--byte-compile-run (warnings-spec)
  "Byte-compile `early-init.el' and `init.el' in a temp dir with WARNINGS-SPEC.
Return a plist with `:early-ok', `:init-ok', `:warnings', and `:compile-log'."
  (let* ((tmp (make-temp-file "kl-bc-" t))
         (early-src (expand-file-name "early-init.el" user-emacs-directory))
         (init-src (expand-file-name "init.el" user-emacs-directory))
         (early-dst (expand-file-name "early-init.el" tmp))
         (init-dst (expand-file-name "init.el" tmp))
         (warnings '())
         (byte-compile-warnings warnings-spec))
    (unwind-protect
        (cl-letf (((symbol-function 'display-warning)
                   (lambda (type message &optional level _buffer-name)
                     (push (format "[warning %s/%s] %s" level type message) warnings))))
          (copy-file early-src early-dst t)
          (copy-file init-src init-dst t)
          (let ((inhibit-message t))
            (when (get-buffer "*Compile-Log*")
              (kill-buffer "*Compile-Log*"))
            (let ((res-early (byte-compile-file early-dst))
                  (res-init (byte-compile-file init-dst))
                  (log-str (when (get-buffer "*Compile-Log*")
                             (with-current-buffer "*Compile-Log*"
                               (buffer-string)))))
              (list :early-ok res-early
                    :init-ok res-init
                    :warnings (nreverse warnings)
                    :compile-log log-str))))
      (delete-directory tmp t))))

(defun kl-test--print-byte-compile-result (title result)
  "Print TITLE and formatted RESULT returned by `kl-test--byte-compile-run'."
  (princ (format "\n=== %s ===\n" title))
  (princ (format "early-init.el result: %s\n" (plist-get result :early-ok)))
  (princ (format "init.el result:       %s\n" (plist-get result :init-ok)))
  (let ((warnings (plist-get result :warnings))
        (log-str (plist-get result :compile-log)))
    (princ (format "Captured display-warning count: %d\n" (length warnings)))
    (dolist (w warnings)
      (princ (format "  %s\n" w)))
    (if log-str
        (progn
          (princ "--- *Compile-Log* ---\n")
          (princ log-str)
          (princ "\n--- end *Compile-Log* ---\n"))
      (princ "No *Compile-Log* buffer produced.\n"))))

(defun kl-test-byte-compile-report ()
  "Byte-compile `early-init.el' and `init.el' in a temp dir and print report."
  (kl-test--print-byte-compile-result
   "BYTE-COMPILE REPORT"
   (kl-test--byte-compile-run t)))

(defun kl-test-byte-compile-strict-check ()
  "Fail with non-zero exit status on compile failure or non-deferred warnings."
  (let* ((res (kl-test--byte-compile-run '(not free-vars unresolved)))
         (log-str (plist-get res :compile-log)))
    (kl-test--print-byte-compile-result "BYTE-COMPILE STRICT GATE" res)
    (when (or (not (plist-get res :early-ok))
              (not (plist-get res :init-ok))
              (plist-get res :warnings)
              (and log-str (string-match-p "Warning\\|Error" log-str)))
      (princ "ERROR: Strict byte-compile gate failed.\n")
      (kill-emacs 1))))

(provide 'characterization-test)
;;; characterization-test.el ends here
