{ config, pkgs, lib, inputs, ... }:

let
  # Bump pkg to a newer version by substituting it into the existing src url,
  # only while pkg is older. Pins are keyed by system; a missing pin defaults
  # to pkg's own version, which is never older, so pkg is left untouched.
  # Extra attrs (besides version and hash) are passed through to overrideAttrs.
  overrideIfNewer = pkg: pins:
    let
      args = pins.${pkgs.stdenv.hostPlatform.system} or { inherit (pkg) version; };
    in
    if lib.versionOlder pkg.version args.version then
      pkg.overrideAttrs (prev:
        let
          replaceVersion = builtins.replaceStrings [ prev.version ] [ args.version ];
        in
        removeAttrs args [ "hash" ] // {
          src = pkgs.fetchurl {
            name = replaceVersion prev.src.name;
            url = replaceVersion (builtins.head prev.src.urls);
            inherit (args) hash;
          };
        })
    else
      pkg;

  vscodium = overrideIfNewer pkgs.vscodium {
    aarch64-darwin = {
      version = "1.135.06055";
      hash = "sha256-Yf+evDrFVjxjoKnhtHmCJkfn8sMwOwYp8V/v6eKR98w=";
      # chmod: cannot access 'Contents/Resources/app/node_modules/@vscode/ripgrep-universal/bin/darwin-arm64/rg': No such file or directory
      postPatch = "";
    };
  };

  # Extension sources.
  pkgs' = pkgs.appendOverlays [ inputs.nix-vscode-extensions.overlays.default ];
  extensions = pkgs'.nix-vscode-extensions;
  vscode = extensions.vscode-marketplace-release;
  openvsx = extensions.open-vsx-release;

  claude-code = overrideIfNewer vscode.anthropic.claude-code {
    aarch64-darwin = {
      version = "2.1.285";
      hash = "sha256-rOTO8zbsL+YrsrPhj1TN5PhQWp8y6XoJqn7z1ZJh5pw=";
    };
  };
in
{
  programs.vscodium = {
    enable = true;
    package = vscodium;

    # Configure extensions, and let them be immutable.
    mutableExtensionsDir = false;
    profiles.default.extensions = [
      vscode.antfu.icons-carbon
      vscode.azemoh.one-monokai
      vscode.bbenoist.nix
      vscode.foxundermoon.shell-format
      vscode.james-yu.latex-workshop
      vscode.llvm-vs-code-extensions.vscode-clangd
      vscode.ms-python.python
      vscode.pkief.material-icon-theme
      vscode.redhat.vscode-yaml
      vscode.rust-lang.rust-analyzer
      vscode.streetsidesoftware.code-spell-checker
      vscode.tonybaloney.vscode-pets
      vscode.myriad-dreamin.tinymist
      claude-code
      openvsx.jeanp413.open-remote-ssh
    ];

    # Disable update checks.
    profiles.default.enableExtensionUpdateCheck = false;
    profiles.default.enableUpdateCheck = false;

    # Configure user settings.
    profiles.default.userSettings = {
      # Editor font.
      "editor.fontFamily" = "Fira Code";
      "editor.fontWeight" = if pkgs.stdenv.hostPlatform.isDarwin then 400 else 500;
      "editor.fontSize" = 15;
      "editor.fontLigatures" = true;
      # Cursor and scroll animations.
      "editor.cursorBlinking" = "solid";
      "editor.cursorSmoothCaretAnimation" = "on";
      "editor.smoothScrolling" = true;
      # Github Copilot fix.
      "editor.inlineSuggest.enabled" = true;
      # Disable flagging zh-hant unicode symbols.
      "editor.unicodeHighlight.allowedLocales"."zh-hant" = true;
      # Terminal font.
      "terminal.integrated.fontFamily" = "Brass Mono Code";
      "terminal.integrated.fontWeight" = if pkgs.stdenv.hostPlatform.isDarwin then 400 else 500;
      "terminal.integrated.fontSize" = 15;
      "terminal.integrated.fontLigatures" = true;
      "terminal.integrated.cursorStyle" = "underline";
      "terminal.integrated.smoothScrolling" = true;
      # Deny chord keybindings; fix mac option+arrow + nano keybindings.
      "terminal.integrated.allowChords" = false;
      "terminal.integrated.macOptionIsMeta" = true;
      "terminal.integrated.sendKeybindingsToShell" = true;
      # Window appearance.
      "window.titleBarStyle" = "custom";
      "workbench.colorTheme" = "One Monokai";
      "workbench.iconTheme" = "material-icon-theme";
      "workbench.productIconTheme" = "icons-carbon";
      "workbench.list.smoothScrolling" = true;
      # Workspace trust.
      "security.workspace.trust.banner" = "never";
      "security.workspace.trust.startupPrompt" = "never";
      "security.workspace.trust.untrustedFiles" = "newWindow";
      # Disable telemetry.
      "redhat.telemetry.enabled" = false;
      # Disable all updates.
      "update.mode" = "none";
      "extensions.autoUpdate" = "off";
      # Configure Github Copilot.
      "chat.disableAIFeatures" = false;
      "github.copilot.editor.enableAutoCompletions" = true;
      "github.copilot.enable" = {
        "plaintext" = false;
        "scminput" = false;
        "markdown" = true;  # Default is false.
        "*" = true;
      };
      "claudeCode.preferredLocation" = "panel";
      # Fetch plugins and marketplaces over HTTPS, skipping the GitHub SSH probe.
      "claudeCode.environmentVariables" = [
        { name = "CLAUDE_CODE_PLUGIN_PREFER_HTTPS"; value = "1"; }
      ];
      # Configure clangd path.
      "clangd.path" = "${pkgs.clang-tools}/bin/clangd";
      # Configure vscode-pets.
      "vscode-pets.petColor" = "white";
      "vscode-pets.petSize" = "small";
      "vscode-pets.throwBallWithMouse" = true;
      # Configure gitlens.
      "gitlens.showWelcomeOnInstall" = false;
      "gitlens.showWhatsNewAfterUpgrades" = false;
      "gitlens.plusFeatures.enabled" = false;
      "gitlens.launchpad.indicator.enabled" = false;
      # Configure rust-analyzer path.
      "rust-analyzer.server.path" = "${pkgs.rust-analyzer}/bin/rust-analyzer";
      # Enable git blame inline.
      "git.blame.editorDecoration.enabled" = true;
      "workbench.colorCustomizations"."git.blame.editorDecorationForeground" = "#686f7d";
    };
  };

  # Remove directory of vscodium extension symlinks before linking.
  home.activation.resetVSCodium = lib.hm.dag.entryBefore ["linkGeneration"] ''
    $DRY_RUN_CMD rm -rf $VERBOSE_ARG \
        $HOME/.vscode-oss/extensions
  '';
}
