{
  description = "Engineering Agents — Autonomous coding agent process, skills, agents, and Nix-managed Pi installation";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pin the audited llm-agents snapshot (Pi 1.7.0, t3code 0.1.13,
    # t3code-desktop) for standalone development and managed-package
    # compatibility; flake.lock also pins its dependencies.
    # Review temporary overlays before future Pi bumps:
    # `rg -n "PI-VERSION-OVERLAY" .`
    llmAgents = {
      url = "github:numtide/llm-agents.nix/e9bd83900ed60d13f70c85a69de5d7e39d2fe2bd";
    };

    # docent: software design/architecture models, tours, and sequence diagrams for the Frontier Pipeline.
    # Keeps its own nixpkgs pin (matching llmAgents above) so its pnpm fetcherVersion stays compatible.
    docent = {
      url = "github:smantzavinos/docent";
    };

    # Visual Explainer skill (external, non-flake source)
    visualExplainer = {
      url = "github:nicobailon/visual-explainer";
      flake = false;
    };

    # agent-kit: Pi extensions (direnv, ast-grep) + ast-grep skill (external, non-flake source)
    agentKit = {
      url = "github:aldoborrero/agent-kit/16b100a70195852b291720e7213eed51c714d230";
      flake = false;
    };

  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, llmAgents, docent, visualExplainer, agentKit }:
    let
      # System types to support
      supportedSystems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];

      forAllSystems = fn: nixpkgs.lib.genAttrs supportedSystems (system: fn {
        inherit system;
        pkgs = nixpkgs.legacyPackages.${system};
        pkgs-unstable = nixpkgs-unstable.legacyPackages.${system};
      });
    in
    {
      # ============================================================
      # Home Manager Modules
      # ============================================================
      # Import these in your home-manager config:
      #   imports = [ engineering-agents.homeManagerModules.pi ];
      #
      # Or use the unified module:
      #   imports = [ engineering-agents.homeManagerModules.default ];
      # ============================================================
      homeManagerModules = {
        # Unified module that imports Pi, T3 Code, Claude Code, and Antigravity
        default = { ... }: {
          imports = [
            self.homeManagerModules.pi
            self.homeManagerModules.t3-code
            self.homeManagerModules.claude-code
            self.homeManagerModules.antigravity
          ];
        };

        # Pi coding agent module (bundles docent by default)
        pi = import ./nix/modules/pi { inherit self llmAgents visualExplainer agentKit docent; };

        # T3 Code CLI + optional Electron desktop app module
        t3-code = import ./nix/modules/t3-code { inherit llmAgents; };

        # Claude Code CLI module
        claude-code = import ./nix/modules/claude-code { inherit self llmAgents; };

        # Antigravity CLI + rendered skill tree in ~/.gemini/config/skills (ADR 0013)
        antigravity = import ./nix/modules/antigravity { inherit self llmAgents; };
      };

      # ============================================================
      # NixOS Modules (for system service users without Home Manager)
      # ============================================================
      nixosModules = {
        # Pi config + managed package delivery for system users via activation
        # script (hermes agent profiles). Consumes the same build-time
        # managed-packages derivation as homeManagerModules.pi.
        pi-for-user = import ./nix/modules/pi/nixos-user.nix { inherit self llmAgents visualExplainer agentKit docent; };
      };

      # ============================================================
      # Overlays
      # ============================================================
      overlays.default = final: prev: {
        engineering-agents-scripts = final.runCommand "engineering-agents-scripts" { } ''
          mkdir -p $out/bin
          cp ${./scripts/check-updates.sh} $out/bin/check-updates
          cp ${./scripts/pi-launch-wrapper.sh} $out/bin/pi-launch-wrapper
          chmod +x $out/bin/check-updates $out/bin/pi-launch-wrapper
        '';
      };

      # ============================================================
      # Library functions (for external consumers to build custom configs)
      # ============================================================
      lib = forAllSystems ({ pkgs, ... }: {
        inherit (import ./nix/modules/pi/config.nix {
          lib = pkgs.lib;
          inherit pkgs self;
        }) makePiConfig makePiManagedPackages;
      });

      # ============================================================
      # Packages
      # ============================================================
      packages = forAllSystems ({ system, pkgs, ... }: {
        default = self.packages.${system}.engineering-agents-docs;

        # Build-time managed Pi packages (vendor tree + facades + install
        # state). Same derivation the HM module and pi-for-user deliver.
        pi-managed-packages = self.lib.${system}.makePiManagedPackages { };

        # Pre-built default Pi static agent tree for inspection/testing.
        # See nix/modules/pi/config.nix for the makePiConfig function.
        pi-agent-config-default = self.lib.${system}.makePiConfig { };

        # Frontier Pipeline architecture-model & sequence-diagram CLI
        docent = docent.packages.${system}.default;
        c4ish = docent.packages.${system}.default;

        # Documentation bundle
        engineering-agents-docs = pkgs.runCommand "engineering-agents-docs" { } ''
          mkdir -p $out/share/doc/engineering-agents
          cp -r ${./docs} $out/share/doc/engineering-agents/docs
          cp -r ${./skills} $out/share/doc/engineering-agents/skills
          cp -r ${./agents} $out/share/doc/engineering-agents/agents
          cp ${./README.md} $out/share/doc/engineering-agents/README.md
        '';

        check-updates = pkgs.writeShellScriptBin "check-updates" ''
          export PI_UPDATE_CHECKER_HELPER="''${PI_UPDATE_CHECKER_HELPER:-${self}/nix/modules/pi/check-managed-package-status.mjs}"
          export PI_UPDATE_CHECKER_NODE_BIN="''${PI_UPDATE_CHECKER_NODE_BIN:-${pkgs.nodejs}/bin/node}"
          export PI_UPDATE_CHECKER_NPM_BIN="''${PI_UPDATE_CHECKER_NPM_BIN:-${pkgs.nodejs}/bin/npm}"
          export PI_UPDATE_CHECKER_GIT_BIN="''${PI_UPDATE_CHECKER_GIT_BIN:-${pkgs.git}/bin/git}"
          export PI_UPDATE_CHECKER_PYTHON_BIN="''${PI_UPDATE_CHECKER_PYTHON_BIN:-${pkgs.python3}/bin/python3}"
          exec ${self}/scripts/check-updates.sh "$@"
        '';

        pi-launch-wrapper = pkgs.writeShellScriptBin "pi" ''
          export PI_WRAPPER_REAL_PI_BIN="${llmAgents.packages.${system}.pi}/bin/pi"
          export PI_WRAPPER_NODE_BIN="${pkgs.nodejs}/bin/node"
          export PI_WRAPPER_STATUS_HELPER="${self}/nix/modules/pi/check-managed-package-status.mjs"
          export PI_WRAPPER_NPM_BIN="${pkgs.nodejs}/bin/npm"
          export PI_WRAPPER_GIT_BIN="${pkgs.git}/bin/git"
          exec ${self}/scripts/pi-launch-wrapper.sh "$@"
        '';

        # A disposable Home Manager activation package for scripts/pi-dev.sh.
        # The script overrides HOME and skips the generated fixed-home sanity
        # check, so the activation materializes into repo-local .pi-dev/.
        pi-dev-activation = (home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeManagerModules.pi
            {
              home.username = "pi-dev";
              home.homeDirectory = "/pi-dev";
              home.stateVersion = "25.05";
              engineering-agents.pi.enable = true;
              engineering-agents.pi.enableAgentKit = true;
              engineering-agents.pi.enableVisualExplainer = true;
            }
          ];
        }).activationPackage;
      });

      # ============================================================
      # Dev Shell
      # ============================================================
      devShells = forAllSystems ({ pkgs, ... }: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            nodejs
            jq
            git
            python3
          ];
        };
      });

      # ============================================================
      # Templates
      # ============================================================
      templates = {
        default = {
          path = ./templates/default;
          description = "Starter configuration for using engineering-agents with Pi";
        };
      };

      # ============================================================
      # Checks — build-without-apply module instantiation tests
      # ============================================================
      # `nix flake check` builds these. They prove the modules can be
      # imported and instantiated by home-manager without errors, and
      # that the expected files appear in the activation package.
      # ============================================================
      checks = forAllSystems ({ system, pkgs, ... }: let
        testUser = "testuser";
        testHome = "/home/${testUser}";
      in {
        # Pi static agent tree produces the expected file set and settings body
        pi-agent-config-shape = pkgs.runCommand "pi-agent-config-shape-check" {} ''
          cfgd=${self.packages.${system}.pi-agent-config-default}
          ${pkgs.jq}/bin/jq -e '
            (.mcpServers["web-search-prime"].headers.Authorization == "Bearer ''${ZAI_API_KEY}")
            and (.mcpServers["web-reader"].url | startswith("https://api.z.ai/"))
            and (.mcpServers["zai-vision"].enabled == false)
            and (has("settings") | not)
          ' "$cfgd/agent/mcp.json" >/dev/null || { echo "FAIL: built-in MCP z.ai config must use Pi native mcp.json format"; exit 1; }
          test ! -e "$cfgd/agent/mcp-adapter.json" || { echo "FAIL: legacy mcp-adapter.json must not be emitted"; exit 1; }
          for f in settings.json models.json mcp.json keybindings.json guardrails.json \
                   preset.jsonc CLAUDE.md CODEX.md themes/catppuccin-mocha.json \
                   extensions/startup-staleness-warning/index.ts; do
            test -e "$cfgd/agent/$f" || { echo "MISSING: agent/$f"; exit 1; }
          done
          ${pkgs.jq}/bin/jq -e '((.extensions // []) | index("-builtin:mcp")) == null' \
            "$cfgd/agent/settings.json" >/dev/null || { echo "FAIL: settings.json must not disable builtin:mcp"; exit 1; }
          for a in plan-author implementer reviewer helper researcher oracle worker vision; do
            test -f "$cfgd/agent/agents/$a.md" || { echo "MISSING: agents/$a.md"; exit 1; }
          done
          for retired in planner plan-reviewer code-reviewer worker-high worker-low ui-worker; do
            test ! -e "$cfgd/agent/agents/$retired.md" || { echo "FAIL: retired agent still installed: $retired"; exit 1; }
          done
          for s in $(ls ${self}/dist/skills/pi); do
            test -d "$cfgd/agent/skills/$s" || { echo "MISSING: skills/$s"; exit 1; }
          done
          ${pkgs.jq}/bin/jq -e '.defaultProvider == "openai-codex" and .defaultModel == "gpt-6.2-sol"' \
            "$cfgd/agent/settings.json" >/dev/null || { echo "FAIL: default settings body"; exit 1; }
          ${pkgs.jq}/bin/jq -e '(.packages | index("./packages/pi-powerline-footer")) != null' \
            "$cfgd/agent/settings.json" >/dev/null || { echo "FAIL: powerline not in runtime packages"; exit 1; }
          ${pkgs.jq}/bin/jq -e '(.packages | index("./packages/pi-zentui")) == null' \
            "$cfgd/agent/settings.json" >/dev/null || { echo "FAIL: zentui must not be a runtime package by default"; exit 1; }
          for id in glm-5.4 glm-5.3 glm-5.2 glm-5 glm-5-turbo; do
            ${pkgs.jq}/bin/jq -e --arg id "$id" '.providers["zai-coding-plan"].models[] | select(.id == $id)' \
              "$cfgd/agent/models.json" >/dev/null || { echo "FAIL: zai catalog missing $id"; exit 1; }
          done
          touch $out
        '';

        # Home Manager extraModels must reach the generated models.json.
        pi-extra-models =
          let
            configured = zaiEnabled: (self.checks.${system}.pi-module.extendModules {
              modules = [{
                engineering-agents.pi = {
                  zai.enable = zaiEnabled;
                  extraModels.github-copilot = [{ id = "test-copilot-model"; api = "openai-responses"; }];
                  extraModels.zai-coding-plan = [{ id = "test-zai-model"; }];
                };
              }];
            }).config.home.file.".pi/agent/models.json".source;
          in
          pkgs.runCommand "pi-extra-models-check" { nativeBuildInputs = [ pkgs.jq ]; } ''
            for catalog in ${configured true} ${configured false}; do
              jq -e '.providers["github-copilot"] == { models: [{ id: "test-copilot-model", api: "openai-responses" }] }' "$catalog"
            done
            jq -e '.providers["zai-coding-plan"] |
              .apiKey == "$ZAI_API_KEY" and .api == "openai-completions" and
              any(.models[]; .id == "glm-5.3") and any(.models[]; .id == "test-zai-model")' \
              ${configured true}
            jq -e '.providers | has("zai-coding-plan") | not' ${configured false}
            touch $out
          '';

        # Home Manager must not claim home.file.".pi/agent/extensions/guardrails.json":
        # consumers can provide their own out-of-store symlink without lib.mkForce.
        pi-guardrails-override =
          let
            consumer = self.checks.${system}.pi-module.extendModules {
              modules = [({ config, ... }: {
                home.file.".pi/agent/extensions/guardrails.json".source =
                  config.lib.file.mkOutOfStoreSymlink "/tmp/custom-guardrails.json";
              })];
            };
          in
          pkgs.runCommand "pi-guardrails-override-check" {} ''
            link="${consumer.activationPackage}/home-files/.pi/agent/extensions/guardrails.json"
            test -L "$link" || { echo "FAIL: consumer home.file guardrails.json symlink missing"; exit 1; }
            test "$(readlink -m "$link")" = "/tmp/custom-guardrails.json" \
              || { echo "FAIL: consumer guardrails.json symlink target mismatch"; exit 1; }
            touch $out
          '';

        # makePiConfig agentOverrides patch shipped agent frontmatter at build
        # time and subagent settings pass through to settings.json.
        pi-agent-config-agent-overrides = pkgs.runCommand "pi-agent-config-agent-overrides-check" {} ''
          cfgd=${self.lib.${system}.makePiConfig {
            agentOverrides = {
              worker.model = "zai-coding-plan/glm-5.3";
              oracle.thinking = "low";
            };
            subagentDefaultModel = "zai-coding-plan/glm-5";
            subagentOverrides = { researcher.model = "zai-coding-plan/glm-5-turbo"; };
          }}
          # Patched frontmatter: model replaced, thinking patched.
          grep -Fqx 'model: zai-coding-plan/glm-5.3' "$cfgd/agent/agents/worker.md" \
            || { echo "FAIL: worker model patch missing"; exit 1; }
          # fallbackModels is unsupported in agent frontmatter (hard load
          # error): no shipped or patched agent may carry it.
          if grep -l '^fallbackModels:' "$cfgd"/agent/agents/*.md; then
            echo "FAIL: agent frontmatter declares unsupported fallbackModels"; exit 1
          fi
          grep -Fqx 'model: zai-coding-plan/glm-5.3' "$cfgd/agent/agents/reviewer.md" \
            || { echo "FAIL: unspecified fields must use the model set (reviewer)"; exit 1; }
          grep -Fqx 'thinking: low' "$cfgd/agent/agents/oracle.md" \
            || { echo "FAIL: oracle thinking patch missing"; exit 1; }
          grep -Fqx 'model: openai-codex/gpt-6.2-sol' "$cfgd/agent/agents/oracle.md" \
            || { echo "FAIL: a thinking-only override must keep the selected model"; exit 1; }
          grep -Fqx 'model: openai-codex/gpt-6.2-sol' "$cfgd/agent/agents/plan-author.md" \
            || { echo "FAIL: plan-author must use the selected model"; exit 1; }
          # Settings passthrough.
          ${pkgs.jq}/bin/jq -e '.subagents.disableBuiltins == true and .subagents.defaultModel == "zai-coding-plan/glm-5" and .subagents.agentOverrides.researcher.model == "zai-coding-plan/glm-5-turbo"' \
            "$cfgd/agent/settings.json" >/dev/null || { echo "FAIL: subagent settings passthrough"; exit 1; }
          touch $out
        '';

        # Managed packages tree: facades exist, sources resolve, theme is
        # patched, git metadata present, install-state is well-formed.
        pi-managed-packages-shape = pkgs.runCommand "pi-managed-packages-shape-check" {} ''
          tree=${self.packages.${system}.pi-managed-packages}
          for id in pi-subagents pi-checkpoint \
                    pi-web-access pi-powerline-footer pi-zentui \
                    pi-subdir-context pi-ding pi-notify pi-session-autoname pi-ext-leader-key \
                    pi-guardrails pi-preset pi-btw; do
            test -f "$tree/agent/packages/$id/package.json" || { echo "MISSING facade: $id"; exit 1; }
          done
          test ! -e "$tree/agent/packages/pi-gitnexus" || { echo "FAIL: retired pi-gitnexus must be absent"; exit 1; }
          test ! -e "$tree/agent/packages/pi-auto-rename" || { echo "FAIL: replaced pi-auto-rename must be absent"; exit 1; }
          # Removed with team mode / code-mode consolidation or replaced by Pi built-ins; must not come back.
          for id in pi-messenger pi-prompt-template-model pi-ext-review pi-interactive-shell pi-hooks pi-agent-guidance pi-mcp-adapter; do
            test ! -e "$tree/agent/packages/$id" || { echo "FAIL: $id must not be installed"; exit 1; }
          done

          # Facade source links must resolve to reachable files.
          test -f "$tree/agent/packages/pi-subagents/_source/index.js" || { echo "FAIL: pi-subagents _source unreachable"; exit 1; }
          test -f "$tree/agent/packages/pi-checkpoint/_source/extensions/self-compact/self-compact.ts" || { echo "FAIL: pi-checkpoint _source unreachable"; exit 1; }
          test -f "$tree/agent/packages/pi-session-autoname/_source/src/index.ts" || { echo "FAIL: pi-session-autoname _source unreachable"; exit 1; }
          test -f "$tree/agent/packages/pi-powerline-footer/_source/index.ts" || { echo "FAIL: powerline _source unreachable"; exit 1; }

          # Check the shipped facade source, not the vendored input: the nested
          # naming request must allow enough output for reasoning models.
          autoname_source="$tree/agent/packages/pi-session-autoname/_source/src/extension.ts"
          test -f "$autoname_source" || { echo "FAIL: pi-session-autoname extension source unreachable"; exit 1; }
          naming_request=$(sed -n '/const response = await ctx\.modelRegistry\.complete(/,/^[[:space:]]*);/p' "$autoname_source")
          test -n "$naming_request" || { echo "FAIL: pi-session-autoname nested naming request missing"; exit 1; }
          printf '%s\n' "$naming_request" | grep -Eq '^[[:space:]]*maxTokens:[[:space:]]*512,[[:space:]]*$' \
            || { echo "FAIL: pi-session-autoname nested naming request must use maxTokens: 512"; exit 1; }
          if printf '%s\n' "$naming_request" | grep -Eq '^[[:space:]]*maxTokens:[[:space:]]*64,[[:space:]]*$'; then
            echo "FAIL: pi-session-autoname nested naming request still uses maxTokens: 64"
            exit 1
          fi

          # Git sources carry install metadata for the staleness checker.
          test -f "$tree/vendor/node_modules/pi-guardrails/.pi-managed-install.json" || { echo "FAIL: git install metadata missing"; exit 1; }

          # Powerline theme override applied at build time.
          ${pkgs.jq}/bin/jq -e '.colors.model == "#cba6f7"' \
            "$tree/vendor/node_modules/pi-powerline-footer/theme.json" >/dev/null \
            || { echo "FAIL: powerline theme not patched"; exit 1; }

          # Install state covers every declared facade package and no GitNexus.
          count=$(${pkgs.jq}/bin/jq '.sources | map(.packageIds[]) | unique | length' "$tree/agent/managed-packages.install-state.json")
          [ "$count" = "15" ] || { echo "FAIL: install-state covers $count packageIds, expected 15"; exit 1; }
          touch $out
        '';

        # NixOS pi-for-user module instantiates and emits the activation
        # script that materializes config + managed packages into targetDir.
        pi-for-user-module =
          let
            mockBaseModule = { lib, ... }: {
              options.system.activationScripts = lib.mkOption {
                type = lib.types.attrsOf (lib.types.submodule {
                  options.text = lib.mkOption { type = lib.types.str; default = ""; };
                  options.deps = lib.mkOption { type = lib.types.listOf lib.types.str; default = []; };
                });
                default = {};
              };
            };
            eval = overrides: nixpkgs.lib.evalModules {
              modules = [
                mockBaseModule
                self.nixosModules.pi-for-user
                {
                  _module.args.pkgs = pkgs;
                  engineering-agents.pi-for-user = {
                    enable = true;
                    user = "testuser";
                    group = "testgroup";
                    targetDir = "/tmp/test-pi";
                  } // overrides;
                }
              ];
            };
            activation = overrides: (eval overrides).config.system.activationScripts."pi-for-user".text;
            scriptText = activation { };
            copilotScript = activation {
              modelSet = "copilot";
              zai.enable = false;
              args.modelSet = "direct"; # The module option takes precedence.
            };
          in
          pkgs.runCommand "pi-for-user-module-check" {
            inherit scriptText copilotScript;
            nativeBuildInputs = [ pkgs.jq ];
          } ''
            echo "$scriptText" | grep -qF 'agent="/tmp/test-pi/agent"' || {
              echo "FAIL: activation script must target the configured targetDir/agent"
              exit 1
            }
            echo "$scriptText" | grep -qF 'settings.json|guardrails.json|mcp.json) continue' || {
              echo "FAIL: activation script must keep settings.json, guardrails.json, and mcp.json as real files"
              exit 1
            }
            echo "$scriptText" | grep -qF 'cp "$static/guardrails.json" "$agent/extensions/guardrails.json"' || {
              echo "FAIL: activation script must install guardrails.json where Guardrails reads it (agent/extensions/)"
              exit 1
            }
            echo "$scriptText" | grep -qF 'managed/packages' || {
              echo "FAIL: activation script must link managed packages"
              exit 1
            }
            echo "$scriptText" | grep -qF 'managed-packages.install-state.json' || {
              echo "FAIL: activation script must link the install-state manifest"
              exit 1
            }
            echo "$scriptText" | grep -qF 'chown testuser:testgroup' || {
              echo "FAIL: activation script must chown to the configured user/group"
              exit 1
            }

            # Exercise activation in the build sandbox without changing file ownership.
            chown() { :; }
            activate() (
              eval "''${copilotScript//\/tmp\/test-pi/$TMPDIR/test-pi}"
            )
            activateZai() (
              eval "''${scriptText//\/tmp\/test-pi/$TMPDIR/test-pi-zai}"
            )
            agent="$TMPDIR/test-pi/agent"
            mkdir -p "$agent/extensions"
            ln -s /nix/store/old-pi-agent-config/agent/extensions/direnv "$agent/extensions/direnv"
            touch "$agent/mcp-adapter.json"
            printf '%s\n' '{"extensions":["-builtin:mcp","./custom.ts"]}' > "$agent/settings.json"
            printf '%s\n' '{"mcpServers":{"user-kb":{"url":"http://127.0.0.1:9999/mcp"}}}' > "$agent/mcp.json"
            printf '%s\n' '{"workflow":"summary-review","provider":"brave"}' > "$agent/web-search.json"
            activate
            jq -e '.defaultProvider == "github-copilot" and .defaultModel == "claude-sonnet-5.5" and .extensions == ["./custom.ts"]' "$agent/settings.json" >/dev/null
            test ! -e "$agent/mcp-adapter.json"
            test ! -L "$agent/mcp.json"
            jq -e '.mcpServers | keys == ["user-kb"]' "$agent/mcp.json" >/dev/null
            test ! -L "$agent/extensions/direnv"
            grep -qE '/extensions/direnv/direnv\.ts$' "$agent/t3-profile.args"
            for ext in builtin:mcp builtin:codemode builtin:tool-search; do
              grep -Fxq "$ext" "$agent/t3-profile.args" || { echo "FAIL: T3 profile missing $ext"; exit 1; }
            done
            if grep -qF '/pi-mcp-adapter' "$agent/t3-profile.args"; then
              echo 'FAIL: T3 profile must not load retired pi-mcp-adapter'
              exit 1
            fi
            jq -e '.workflow == "none" and .provider == "brave"' "$agent/web-search.json" >/dev/null

            # zai.enable = true merges z.ai servers into writable mcp.json while preserving user servers.
            zaiAgent="$TMPDIR/test-pi-zai/agent"
            mkdir -p "$zaiAgent"
            printf '%s\n' '{"extensions":["-builtin:mcp"]}' > "$zaiAgent/settings.json"
            printf '%s\n' '{"mcpServers":{"user-kb":{"url":"http://127.0.0.1:9999/mcp"}}}' > "$zaiAgent/mcp.json"
            activateZai
            jq -e 'has("extensions") | not' "$zaiAgent/settings.json" >/dev/null
            test -f "$zaiAgent/mcp.json" && test ! -L "$zaiAgent/mcp.json"
            jq -e '(.mcpServers | has("user-kb")) and (.mcpServers | has("web-search-prime"))' "$zaiAgent/mcp.json" >/dev/null

            printf '%s\n' 'not JSON' > invalid.json
            cp invalid.json "$agent/web-search.json"
            activate 2>activation.stderr
            grep -qF 'skipping invalid Pi web-search config' activation.stderr
            cmp invalid.json "$agent/web-search.json"
            touch $out
          '';

        # Pi module builds a valid activation package
        pi-module = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeManagerModules.pi
            {
              home.username = testUser;
              home.homeDirectory = testHome;
              home.stateVersion = "25.05";
              engineering-agents.pi.enable = true;
              engineering-agents.pi.enableAgentKit = true;
              engineering-agents.pi.enableVisualExplainer = true;
            }
          ];
        };

        # Both model sets, including Codex fallbacks when z.ai is disabled.
        pi-copilot-module = self.checks.${system}.pi-module.extendModules {
          modules = [{ engineering-agents.pi = { modelSet = "copilot"; zai.enable = false; }; }];
        };
        pi-direct-no-zai-module = self.checks.${system}.pi-module.extendModules {
          modules = [{ engineering-agents.pi.zai.enable = false; }];
        };

        # Alternate Pi footer profile builds independently and must load only
        # Zentui, never the mutually exclusive Powerline UI extension.
        pi-zentui-module = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeManagerModules.pi
            {
              home.username = testUser;
              home.homeDirectory = testHome;
              home.stateVersion = "25.05";
              engineering-agents.pi.enable = true;
              engineering-agents.pi.footer = "zentui";
              engineering-agents.pi.enableAgentKit = true;
              engineering-agents.pi.enableVisualExplainer = true;
            }
          ];
        };

        # T3 Code module builds a valid activation package (CLI + desktop)
        t3-code-module = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeManagerModules.t3-code
            {
              home.username = testUser;
              home.homeDirectory = testHome;
              home.stateVersion = "25.05";
              engineering-agents.t3-code = {
                enable = true;
                extraWrapperArgs = [ "--set-default" "EXAMPLE_T3_HOOK" "1" ];
              };
            }
          ];
        };

        # Claude Code module builds a valid activation package
        claude-code-module = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeManagerModules.claude-code
            {
              home.username = testUser;
              home.homeDirectory = testHome;
              home.stateVersion = "25.05";
              engineering-agents.claude-code.enable = true;
            }
          ];
        };

        # Antigravity module builds a valid activation package (skills + CLI)
        antigravity-module = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeManagerModules.antigravity
            {
              home.username = testUser;
              home.homeDirectory = testHome;
              home.stateVersion = "25.05";
              engineering-agents.antigravity.enable = true;
            }
          ];
        };

        # Combined Pi + T3 Code + Claude Code + Antigravity default module
        both-modules = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeManagerModules.default
            {
              home.username = testUser;
              home.homeDirectory = testHome;
              home.stateVersion = "25.05";
              engineering-agents.pi.enable = true;
              engineering-agents.pi.enableAgentKit = true;
              engineering-agents.pi.enableVisualExplainer = true;
              engineering-agents.t3-code.enable = true;
              engineering-agents.claude-code.enable = true;
              engineering-agents.antigravity.enable = true;
            }
          ];
        };
      });
    };
}
