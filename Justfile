lock:
    nix run .\#lock --impure -L

# Refresh archives, bump every git package, then re-generate the lock files.
update:
    nix run .#update --impure -L
    nix flake update --flake ./nix/twist/lock
    nix run .#lock --impure -L

run:
    nix run .#emacs-temp-all-features

test:
    #!/usr/bin/env bash
    set -euo pipefail
    wrapper="$(nix build --no-link --print-out-paths --option tarball-ttl 604800 .#emacs-temp-all-features)"
    tmp_home="$(mktemp -d)"
    tmp_cache="$(mktemp -d)"
    trap 'rm -rf "$tmp_home" "$tmp_cache"' EXIT
    HOME="$tmp_home" XDG_CACHE_HOME="$tmp_cache" \
      "$wrapper/bin/emacs-temp" --batch \
      -l "$PWD/tests/characterization-test.el" \
      -f ert-run-tests-batch-and-exit
    HOME="$tmp_home" XDG_CACHE_HOME="$tmp_cache" \
      "$wrapper/bin/emacs-temp" --batch \
      -l "$PWD/tests/characterization-test.el" \
      -f kl-test-byte-compile-report

check:
    bash tests/check.sh

bench:
    #!/usr/bin/env bash
    set -euo pipefail
    wrapper="$(nix build --no-link --print-out-paths --option tarball-ttl 604800 .#emacs-temp-all-features)"
    totals=()
    for i in 1 2 3 4 5; do
      tmp_home="$(mktemp -d)"
      tmp_cache="$(mktemp -d)"
      out="$(HOME="$tmp_home" XDG_CACHE_HOME="$tmp_cache" \
        "$wrapper/bin/emacs-temp" --batch \
        -l "$PWD/tests/bench-startup.el" 2>&1)"
      rm -rf "$tmp_home" "$tmp_cache"
      line="$(printf '%s\n' "$out" | grep '^BENCH_METRICS' | tail -n1)"
      printf 'Run %d: %s\n' "$i" "$line"
      total="$(printf '%s\n' "$line" | sed -n 's/.*total_ms=\([0-9.]*\).*/\1/p')"
      totals+=("$total")
    done
    printf '%s\n' "${totals[@]}" | sort -n | awk '
      { a[NR] = $1 }
      END {
        if (NR > 0) {
          p50_idx = int((NR + 1) / 2)
          p95_idx = int((NR * 95 + 99) / 100)
          if (p95_idx > NR) p95_idx = NR
          printf "SUMMARY runs=%d min=%.2f p50=%.2f p95=%.2f max=%.2f (ms)\n",
                 NR, a[1], a[p50_idx], a[p95_idx], a[NR]
        }
      }'
    tmp_home="$(mktemp -d)"
    tmp_cache="$(mktemp -d)"
    trap 'rm -rf "$tmp_home" "$tmp_cache"' EXIT
    HOME="$tmp_home" XDG_CACHE_HOME="$tmp_cache" \
      "$wrapper/bin/emacs-temp" --batch --debug-init \
      -l "$PWD/tests/bench-startup.el" 2>&1 | grep -v '^Loading ' | grep -v '^+' || true
