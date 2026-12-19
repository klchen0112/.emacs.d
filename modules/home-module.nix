# Copyright (C) 2023-2025 Akira Komamura
# SPDX-License-Identifier: MIT

# Provide nixpkgs overlay from this config repository
{
  overlays,
  lib-makeConfig,
}:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) types;
  inherit (lib-makeConfig)
    makeConfig
    filterReadme
    archiveFilter
    earlyFilter
    earlySelector
    featureFilter
    ;

  cfg = config.programs.emacs-twist;

  pkgs' = pkgs.extend (lib.composeManyExtensions overlays);
  emacsEdit = if cfg.serviceIntegration.enable then "emacsclient" else "emacs";
in
{
  options = {
    programs.emacs-twist.settings = {
      features = lib.mkOption {
        type = types.listOf types.str;
        description = "list of features";
        default = [ ];
      };
      defaultEditor = {
        enable = lib.mkOption {
          description = "Enable setting of emacs(client) as default editor";
          type = types.bool;
          default = true;
        };
      };
    };
  };
  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      (lib.mkIf cfg.settings.defaultEditor.enable {
        home.sessionVariables.EDITOR = emacsEdit;
      })
      {
        programs.emacs-twist = {
          directory = ".local/share/emacs";
          earlyInitFile = pkgs.writeText "early-init.el" (filterReadme [
            archiveFilter
            earlySelector
            (featureFilter cfg.settings.features)
          ]);
          createManifestFile = true;
          createInitFile = true;

          config = makeConfig {
            inherit (cfg.settings) features;
            pkgs = pkgs';
          };
        };
        services.emacs.client.enable = cfg.serviceIntegration.enable;
        # `home.packages` owns desktop fonts (discovered via fontconfig) and
        # user-facing CLI tools; `:nixpkgs` in README.org is reserved strictly
        # for executables required directly on the Emacs wrapper PATH.
        home.packages =
          with pkgs;
          [
            fd
            ripgrep
            # org mode dot
            graphviz
            imagemagick
            # Font families used in Emacs configuration
            nerd-fonts."m+"
            nerd-fonts.symbols-only
            noto-fonts
            noto-fonts-cjk-sans
            noto-fonts-color-emoji # 彩色的表情符号字体
            twemoji-color-font
            liberation_ttf
            freefont_ttf
          ]
          ++ (lib.optionals pkgs.stdenv.hostPlatform.isDarwin) [
            # pngpaste for org mode download clip
            pngpaste
          ];

      }
    ]
  );
}
