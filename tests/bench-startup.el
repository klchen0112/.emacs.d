;;; bench-startup.el --- Phase 1 startup and hotspot benchmark -*- lexical-binding: t; -*-

;;; Commentary:
;; Measures cold startup breakdown in isolated HOME / XDG_CACHE_HOME.
;; Pass `--debug-init' to also activate `benchmark-init' and dump the top 25
;; slowest `require'/`load' nodes plus `bmg/vulpea-project-p' parse timing.

;;; Code:

(defvar kl-bench--t0 (current-time))

(unless (boundp 'twist-running-emacs)
  (let ((init-file-user ""))
    (load "site-start" nil 'nomessage)))

(defvar kl-bench--t1 (current-time))

(let ((early (expand-file-name "early-init.el" user-emacs-directory))
      (init (expand-file-name "init.el" user-emacs-directory))
      (t2 nil)
      (t3 nil)
      (t4 nil))
  (when (file-exists-p early)
    (load early nil 'nomessage))
  (setq t2 (current-time))
  (when (file-exists-p init)
    (load init nil 'nomessage))
  (setq t3 (current-time))
  (run-hooks 'after-init-hook)
  (run-hooks 'emacs-startup-hook)
  (setq t4 (current-time))
  (let ((site-ms (* 1000.0 (float-time (time-subtract kl-bench--t1 kl-bench--t0))))
        (early-ms (* 1000.0 (float-time (time-subtract t2 kl-bench--t1))))
        (init-ms (* 1000.0 (float-time (time-subtract t3 t2))))
        (hooks-ms (* 1000.0 (float-time (time-subtract t4 t3))))
        (total-ms (* 1000.0 (float-time (time-subtract t4 kl-bench--t0)))))
    (princ (format "\nBENCH_METRICS site_start_ms=%.2f early_init_ms=%.2f init_ms=%.2f hooks_ms=%.2f total_ms=%.2f features=%d gc_done=%d gc_elapsed_ms=%.2f\n"
                   site-ms early-ms init-ms hooks-ms total-ms
                   (length features) gcs-done (* 1000.0 gc-elapsed))))

  ;; Dump benchmark-init top 25 when --debug-init enabled it
  (when (and init-file-debug (featurep 'benchmark-init))
    (let* ((flat (cdr (benchmark-init/flatten benchmark-init/durations-tree)))
           (sorted (sort flat
                         (lambda (a b)
                           (> (alist-get :duration-adj a)
                              (alist-get :duration-adj b)))))
           (count 0))
      (princ "\n=== BENCHMARK-INIT TOP 25 (by self duration-adj ms) ===\n")
      (princ (format "%-4s %-8s %10s %10s %10s  %s\n"
                     "#" "Type" "Self(ms)" "Total(ms)" "GC(ms)" "Name"))
      (dolist (node sorted)
        (when (< count 25)
          (setq count (1+ count))
          (princ (format "%-4d %-8s %10.2f %10.2f %10.2f  %s\n"
                         count
                         (alist-get :type node)
                         (alist-get :duration-adj node)
                         (alist-get :duration node)
                         (alist-get :gc-duration-adj node)
                         (alist-get :name node)))))))

  ;; Synthetic 500-line Org buffer benchmark for `bmg/vulpea-project-p'
  (when (fboundp 'bmg/vulpea-project-p)
    (require 'org)
    (with-temp-buffer
      (org-mode)
      (insert "#+title: Synthetic Benchmark Note\n\n")
      (dotimes (i 100)
        (insert (format "* %s Heading %d\nBody paragraph text for item %d with [[id:abc][link]] and details.\n\n"
                        (if (= i 99) "TODO" "DONE") i i)))
      (let ((start (current-time)))
        (dotimes (_ 10)
          (bmg/vulpea-project-p))
        (let ((elapsed-ms (* 1000.0 (float-time (time-subtract (current-time) start)))))
          (princ (format "\nBENCH_VULPEA lines=%d iterations=10 total_ms=%.2f per_call_ms=%.2f\n"
                         (count-lines (point-min) (point-max))
                         elapsed-ms (/ elapsed-ms 10.0))))))))

(provide 'bench-startup)
;;; bench-startup.el ends here
