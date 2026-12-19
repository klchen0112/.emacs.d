# SPDX-FileCopyrightText: 2025 Carson Henrich <carson03henrich@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2024-2025 Akira Komamura
# SPDX-License-Identifier: MIT

{
  lib,
  inputs,
  withSystem,
  ...
}:
let
  lib-makeConfig = import ./nix/lib/makeConfig.nix {
    inherit inputs lib;
    Readme = ./README.org;
  };
  inherit (lib-makeConfig)
    makeConfig
    filterReadme
    archiveFilter
    earlyFilter
    earlySelector
    featureFilter
    ;
  overlays = with inputs; [
    emacs-overlay.overlays.default
    org-babel.overlays.default
    self.overlays.default
  ];
  mkLocalOverlay = config: _final: _prev: {
    inherit (config.packages)
      emacsPlus
      chai-python
      emacs-env-all-features
      emacs-temp-all-features
      ;
    initEl = config.packages.initEl-all-features;
    earlyInitEl = config.packages.earlyInitEl-all-features;
  };
in
{
  flake = {
    homeModules = {
      twist = {
        imports = [
          inputs.twist.homeModules.emacs-twist
          (import ./modules/home-module.nix {
            inherit lib-makeConfig;
            inherit overlays;
          })
        ];
      };
    };
    overlays.default =
      final: prev:
      withSystem prev.stdenv.hostPlatform.system (
        { config, ... }: mkLocalOverlay config final prev
      );
  };

  perSystem =
    {
      lib,
      system,
      pkgs,
      config,
      ...
    }:
    {
      _module.args = {
        inherit makeConfig;
      };
      _module.args.pkgs = import inputs.nixpkgs {
        overlays = [
          inputs.emacs-overlay.overlays.default
          inputs.org-babel.overlays.default
          (mkLocalOverlay config)
        ];
        inherit system;
      };
      pkgsDirectory = ./pkgs/by-name;
      packages = rec {
        initEl-base = pkgs.writeText "init.el" (filterReadme [
          archiveFilter
          earlyFilter
          (featureFilter [ ])
        ]);
        initEl-all-features = pkgs.writeText "init.el" (filterReadme [
          archiveFilter
          earlyFilter
        ]);

        earlyInitEl-base = pkgs.writeText "early-init.el" (filterReadme [
          archiveFilter
          earlySelector
          (featureFilter [ ])
        ]);
        earlyInitEl-all-features = pkgs.writeText "early-init.el" (filterReadme [
          earlySelector
          archiveFilter
        ]);

        emacs-env-base = makeConfig {
          inherit pkgs;
        };
        emacs-env-all-features = makeConfig {
          inherit pkgs;
          initFile = initEl-all-features;
        };

        emacs-temp-base = pkgs.callPackage ./nix/lib/tmpInitDirWrapper.nix { } {
          emacs-env = emacs-env-base;
          earlyInitEl = earlyInitEl-base;
        };
        emacs-temp-all-features = pkgs.callPackage ./nix/lib/tmpInitDirWrapper.nix { } {
          emacs-env = emacs-env-all-features;
          earlyInitEl = earlyInitEl-all-features;
        };

      };
      apps = config.packages.emacs-env-all-features.makeApps { lockDirName = "./nix/twist/lock"; };
    };
}
