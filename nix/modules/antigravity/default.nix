# Antigravity CLI Home Manager module (ADR 0013)
#
# Installs the Antigravity CLI from the llm-agents.nix flake input and links
# the Antigravity-rendered skill tree (dist/skills/antigravity) into the
# global skill store Antigravity reads in the app, CLI, IDE and inside T3
# Code: ~/.gemini/config/skills/<name>. Antigravity follows store symlinks
# there. Workspace skills under .agents/skills/ must be real files: symlinks
# resolving outside the workspace root are ignored.
#
# Usage in your home-manager config:
#   imports = [ engineering-agents.homeManagerModules.antigravity ];
#   engineering-agents.antigravity.enable = true;
#
# Set installPackage = false when another module already provides `agy`
# (two derivations installing the same binary collide).
{ self, llmAgents }:

{ config, lib, pkgs, ... }:

let
  cfg = config.engineering-agents.antigravity;

  skillTree = "${self}/dist/skills/antigravity";

  # One store symlink per rendered skill directory. The renderer already
  # applied harness visibility (disable-model-invocation) and dropped the
  # skills restricted to other harnesses.
  skillNames = builtins.attrNames
    (lib.filterAttrs (_: type: type == "directory") (builtins.readDir skillTree));

  skillLinks = builtins.listToAttrs (map (name:
    lib.nameValuePair ".gemini/config/skills/${name}" {
      source = "${skillTree}/${name}";
    }
  ) skillNames);
in
{
  options.engineering-agents.antigravity = {
    enable = lib.mkEnableOption "Antigravity CLI and Frontier Pipeline skills";

    package = lib.mkOption {
      type = lib.types.package;
      default = llmAgents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli;
      defaultText = lib.literalExpression "llmAgents.packages.\${pkgs.stdenv.hostPlatform.system}.antigravity-cli";
      description = "Antigravity CLI package to install.";
    };

    installPackage = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to add the Antigravity CLI to home.packages.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = lib.optional cfg.installPackage cfg.package;
    home.file = skillLinks;
  };
}
