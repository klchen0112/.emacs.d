# SPDX-FileCopyrightText: 2025 Carson Henrich <carson03henrich@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later

{
  inputs,
  Readme,
  lib,
}:
let
  ob = inputs.org-babel.lib;
  earlySelector = ob.selectHeadlines (ob.tag "early");
  earlyFilter = ob.excludeHeadlines (ob.tag "early");
  archiveFilter = ob.excludeHeadlines (ob.tag "ARCHIVE");
  featureFilter =
    features: ob.excludeHeadlines (s: (ob.tag "@.*" s && !lib.any (tag: ob.tag "@${tag}" s) features));
  filterReadme =
    filters:
    ob.tangleOrgBabel { transformLines = lines: lib.pipe lines filters; } (builtins.readFile Readme);
in
{
  inherit
    earlySelector
    earlyFilter
    archiveFilter
    featureFilter
    filterReadme
    ;
  makeConfig =
    {
      pkgs,
      features ? [ ],
      prependToInitFile ? null,
      nativeCompileAheadDefault ? true,
      emacsPackage ? pkgs.emacsPlus,
      initFile ? (
        pkgs.writeText "init.el" (filterReadme [
          archiveFilter
          earlyFilter
          (featureFilter features)
        ])
      ),
      initFiles ?
        (lib.optional (prependToInitFile != null) (pkgs.writeText "init.el" prependToInitFile))
        ++ [
          initFile
        ],
    }:
    (inputs.twist.lib.makeEnv {
      inherit pkgs;
      inherit emacsPackage;
      inherit initFiles;
      inherit nativeCompileAheadDefault;
      exportManifest = true;
      extraPackages = [ "setup" ];
      initParser = inputs.twist.lib.parseSetup { inherit lib; } { };
      configurationRevision = with builtins; "${substring 0 7 (hashFile "sha256" Readme)}";
      lockDir = ../twist/lock;
      inputOverrides = import ../twist/input-overrides.nix { inherit inputs pkgs; };
      registries = import ../twist/registries.nix { inherit inputs pkgs emacsPackage; };
      extraSiteStartElisp =
        let
          treesitterPackage = emacsPackage.pkgs.treesit-grammars.with-grammars (
            p:
            with p;
            [
              tree-sitter-bash
              tree-sitter-c
              tree-sitter-cmake
              tree-sitter-cpp
              tree-sitter-css
              tree-sitter-dockerfile
              tree-sitter-elisp
              tree-sitter-go
              tree-sitter-gomod
              tree-sitter-gowork
              tree-sitter-html
              tree-sitter-java
              tree-sitter-javascript
              tree-sitter-jsdoc
              tree-sitter-json
              tree-sitter-kotlin
              tree-sitter-lua
              tree-sitter-make
              tree-sitter-markdown
              tree-sitter-markdown-inline
              tree-sitter-nix
              tree-sitter-nu
              tree-sitter-python
              tree-sitter-rust
              tree-sitter-toml
              tree-sitter-tsx
              tree-sitter-typescript
              tree-sitter-yaml
              tree-sitter-zig
            ]
          );
        in
        ''
          (add-to-list 'treesit-extra-load-path "${treesitterPackage}/lib")
        '';
    }).overrideScope
      (
        lib.composeExtensions inputs.twist-overrides.overlays.twistScope (
          _tself: tsuper: {
            elispPackages = tsuper.elispPackages.overrideScope (
              import ../twist/package-overrides.nix {
                inherit pkgs lib emacsPackage;
              }
            );
          }
        )
      );
}
