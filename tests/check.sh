#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> [1/4] Building isolated Emacs test wrapper..."
wrapper="$(nix build --no-link --print-out-paths --option tarball-ttl 604800 "${repo_root}#emacs-temp-all-features")"

tmp_home="$(mktemp -d)"
tmp_cache="$(mktemp -d)"
bench_home="$(mktemp -d)"
bench_cache="$(mktemp -d)"
cleanup() {
  rm -rf "$tmp_home" "$tmp_cache" "$bench_home" "$bench_cache"
}
trap cleanup EXIT

echo "==> [2/4] Running isolated ERT characterization & regression suite..."
HOME="$tmp_home" XDG_CACHE_HOME="$tmp_cache" \
  "$wrapper/bin/emacs-temp" --batch \
  -l "$repo_root/tests/characterization-test.el" \
  -f ert-run-tests-batch-and-exit

echo "==> [3/4] Running strict byte-compile gate (not free-vars unresolved)..."
HOME="$tmp_home" XDG_CACHE_HOME="$tmp_cache" \
  "$wrapper/bin/emacs-temp" --batch \
  -l "$repo_root/tests/characterization-test.el" \
  -f kl-test-byte-compile-strict-check

echo "==> [4/4] Evaluating homeModules.twist and checking startup/Vulpea budgets..."
hm_expr="
let
  f = builtins.getFlake \"${repo_root}\";
  pkgs = f.inputs.nixpkgs.legacyPackages.\${builtins.currentSystem};
  lib = pkgs.lib;
  eval = lib.evalModules {
    specialArgs = { inherit pkgs; };
    modules = [
      {
        options = {
          home.packages = lib.mkOption { type = lib.types.listOf lib.types.package; default = []; };
          home.sessionVariables = lib.mkOption { type = lib.types.attrsOf lib.types.str; default = {}; };
          home.file = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = {}; };
          home.activation = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = {}; };
          xdg.configFile = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = {}; };
          xdg.dataFile = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = {}; };
          services.emacs.enable = lib.mkOption { type = lib.types.bool; default = false; };
          services.emacs.package = lib.mkOption { type = lib.types.package; default = pkgs.emacs; };
          services.emacs.defaultEditor = lib.mkOption { type = lib.types.bool; default = false; };
          services.emacs.client.enable = lib.mkOption { type = lib.types.bool; default = false; };
          systemd.user.services = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = {}; };
          launchd.agents = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = {}; };
          warnings = lib.mkOption { type = lib.types.listOf lib.types.str; default = []; };
          assertions = lib.mkOption { type = lib.types.listOf lib.types.attrs; default = []; };
        };
      }
      f.homeModules.twist
      {
        programs.emacs-twist = {
          enable = true;
          settings.features = [ \"note\" ];
        };
      }
    ];
  };
  initText = (builtins.head eval.config.programs.emacs-twist.config.initFiles).text;
in {
  earlyInitLen = builtins.stringLength eval.config.programs.emacs-twist.earlyInitFile.text;
  initContainsPdf = builtins.match \".*pdf-view-mode.*\" (builtins.replaceStrings [\"\\n\"] [\" \"] initText) != null;
  homePkgsCount = builtins.length eval.config.home.packages;
  settingsFeatures = eval.config.programs.emacs-twist.settings.features;
}
"
hm_json="$(nix eval --no-write-lock-file --option tarball-ttl 604800 --impure --json --expr "$hm_expr")"
printf 'homeModules.twist eval: %s\n' "$hm_json"

early_len="$(printf '%s\n' "$hm_json" | sed -n 's/.*"earlyInitLen":\([0-9]*\).*/\1/p')"
home_pkgs="$(printf '%s\n' "$hm_json" | sed -n 's/.*"homePkgsCount":\([0-9]*\).*/\1/p')"
if [[ -z "$early_len" || "$early_len" -le 0 ]]; then
  echo "ERROR: homeModules.twist produced empty earlyInitFile" >&2
  exit 1
fi
if [[ -z "$home_pkgs" || "$home_pkgs" -le 0 ]]; then
  echo "ERROR: homeModules.twist produced empty home.packages" >&2
  exit 1
fi
printf '%s\n' "$hm_json" | grep -qF '"initContainsPdf":true'
printf '%s\n' "$hm_json" | grep -qF '"settingsFeatures":["note"]'

bench_out="$(HOME="$bench_home" XDG_CACHE_HOME="$bench_cache" \
  "$wrapper/bin/emacs-temp" --batch \
  -l "$repo_root/tests/bench-startup.el" 2>&1)"
metrics_line="$(printf '%s\n' "$bench_out" | grep -o 'BENCH_METRICS.*' | tail -n1)"
vulpea_line="$(printf '%s\n' "$bench_out" | grep -o 'BENCH_VULPEA.*' | tail -n1)"
printf '%s\n%s\n' "$metrics_line" "$vulpea_line"

total_ms="$(printf '%s\n' "$metrics_line" | sed -n 's/.*total_ms=\([0-9.]*\).*/\1/p')"
features_cnt="$(printf '%s\n' "$metrics_line" | sed -n 's/.*features=\([0-9]*\).*/\1/p')"
vulpea_ms="$(printf '%s\n' "$vulpea_line" | sed -n 's/.*per_call_ms=\([0-9.]*\).*/\1/p')"

awk -v total="$total_ms" -v feat="$features_cnt" -v vulpea="$vulpea_ms" '
  BEGIN {
    failed = 0
    if (total == "" || total + 0 > 600.0) {
      printf "ERROR: startup total_ms=%s exceeds CI ceiling 600.0 ms\n", total > "/dev/stderr"
      failed = 1
    }
    if (feat == "" || feat + 0 > 450) {
      printf "ERROR: startup features=%s exceeds budget 450\n", feat > "/dev/stderr"
      failed = 1
    }
    if (vulpea == "" || vulpea + 0 > 1.0) {
      printf "ERROR: bmg/vulpea-project-p per_call_ms=%s exceeds budget 1.0 ms\n", vulpea > "/dev/stderr"
      failed = 1
    }
    if (failed) exit 1
  }'

echo "All gates PASSED."
