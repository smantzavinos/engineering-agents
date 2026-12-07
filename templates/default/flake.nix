# Example: Using engineering-agents in your own flake
#
# 1. Add this as an input to your flake.nix
# 2. Import the modules in your home-manager config
# 3. Run: home-manager switch --flake .#<hostname>
#
{
  description = "My NixOS configuration with engineering-agents";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";

    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    engineering-agents = {
      url = "github:<your-username>/engineering-agents";
      # For local development:
      # url = "path:/home/you/code/engineering-agents";
    };
  };

  outputs = { self, nixpkgs, home-manager, engineering-agents, ... }:
    let
      system = "x86_64-linux";
      hostname = "myhost";
    in {
      homeConfigurations.${hostname} = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.${system};

        modules = [
          # Import engineering-agents modules (default imports pi, t3-code, and claude-code)
          engineering-agents.homeManagerModules.default

          {
            home.username = "<username>";
            home.homeDirectory = "/home/<username>";
            home.stateVersion = "25.05";

            # Enable Pi with frontier-pipeline skills, role agents, bundled docent, and T3 Code profile
            engineering-agents.pi = {
              enable = true;
              # Choose model set: "direct" (default: OpenAI Codex + z.ai) or "copilot"
              modelSet = "direct";
              # Set zai.enable = false if you do not use z.ai Coding Plan
              # zai.enable = false;
            };

            # Optional: install wrapped T3 Code CLI (`t3`) and desktop app (`t3code-desktop`)
            engineering-agents.t3-code = {
              enable = true;
              # enableDesktop = false; # headless / CLI-only host
            };
          }
        ];
      };
    };
}
