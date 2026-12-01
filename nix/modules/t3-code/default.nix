# T3 Code Home Manager module
#
# Installs the T3 Code CLI (`t3`) and optional Electron desktop app
# (`t3code-desktop`) from the pinned llm-agents.nix snapshot, wrapped with the
# native runtime libraries required on Linux (`stdenv.cc.cc.lib`,
# `vulkan-loader`), opt-in telemetry (disabled by default), and desktop
# launcher path resolution.
#
# Usage in your home-manager config:
#   imports = [ engineering-agents.homeManagerModules.t3-code ];
#   engineering-agents.t3-code.enable = true;
#
{ llmAgents }:

{ config, lib, pkgs, ... }:

let
  cfg = config.engineering-agents.t3-code;

  commonWrapperArgs =
    lib.optionals pkgs.stdenv.isLinux [
      "--prefix" "LD_LIBRARY_PATH" ":"
      (lib.makeLibraryPath [
        pkgs.stdenv.cc.cc.lib
        pkgs.vulkan-loader
      ])
    ]
    ++ lib.optionals (!cfg.telemetry.enable) [
      "--set-default" "T3CODE_TELEMETRY_ENABLED" "false"
      "--set-default" "T3CODE_OTEL_SDK_DISABLED" "true"
    ];

  t3Args = commonWrapperArgs ++ cfg.extraWrapperArgs;

  t3codeWrapped =
    if t3Args == [ ] then
      cfg.package
    else
      pkgs.symlinkJoin {
        name = "t3code-wrapped";
        paths = [ cfg.package ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/t3 ${lib.escapeShellArgs t3Args}
        '';
      };

  t3codeDesktopWrapped = pkgs.symlinkJoin {
    name = "t3code-desktop-wrapped";
    paths = [ cfg.desktopPackage ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/t3code-desktop \
        --set T3CODE_DESKTOP_LAUNCHER_PATH "$out/bin/t3code-desktop" \
        ${lib.escapeShellArgs t3Args}
    '';
  };
in
{
  options.engineering-agents.t3-code = {
    enable = lib.mkEnableOption "T3 Code CLI and optional desktop app";

    enableDesktop = lib.mkOption {
      type = lib.types.bool;
      default = pkgs.stdenv.isLinux;
      defaultText = lib.literalExpression "pkgs.stdenv.isLinux";
      description = ''
        Install the T3 Code Electron desktop app (`t3code-desktop`) alongside
        the `t3` CLI. Set to `false` on headless servers or CLI-only hosts.
      '';
    };

    telemetry.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Allow T3 Code telemetry and OpenTelemetry export. When `false`
        (default), the wrapper sets `T3CODE_TELEMETRY_ENABLED=false` and
        `T3CODE_OTEL_SDK_DISABLED=true` unless overridden in the environment.
      '';
    };

    package = lib.mkOption {
      type = lib.types.package;
      default = llmAgents.packages.${pkgs.system}.t3code;
      defaultText = lib.literalExpression "llmAgents.packages.\${pkgs.system}.t3code";
      description = "Base T3 Code CLI package (`t3`) to wrap and install.";
    };

    desktopPackage = lib.mkOption {
      type = lib.types.package;
      default = llmAgents.packages.${pkgs.system}.t3code-desktop;
      defaultText = lib.literalExpression "llmAgents.packages.\${pkgs.system}.t3code-desktop";
      description = "Base T3 Code desktop package (`t3code-desktop`) to wrap and install when `enableDesktop` is true.";
    };

    extraWrapperArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = ''
        Additional arguments forwarded to `makeWrapper`'s `wrapProgram` for
        both `t3` and `t3code-desktop` (for example, `["--run" "..."]` to load
        host-specific secrets or environment variables).
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages =
      [ t3codeWrapped ]
      ++ lib.optional cfg.enableDesktop t3codeDesktopWrapped;
  };
}
