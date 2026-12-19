{ pkgs, ... }:

{
  programs.zed-editor = {
    enable = true;

    # Install extensions on startup.
    extensions = [
      "nix"
    ];

    # Configure user settings.
    userSettings = {
      # Cursor animations.
      cursor_animation.enabled = true;
      # Terminal font and cursor.
      terminal = {
        font_family = "Lilex";
        font_size = 14;
        cursor_shape = "underline";
        # Copy on select; fix mac option+arrow + nano keybindings.
        copy_on_select = true;
        option_as_meta = true;
      };
      # Panel layout.
      project_panel.dock = "left";
      outline_panel.dock = "left";
      collaboration_panel.dock = "left";
      git_panel.dock = "left";
      agent.dock = "right";
      # Collapse edit and terminal cards in agent threads.
      agent.expand_edit_card = false;
      agent.expand_terminal_card = false;
      # Disable telemetry.
      telemetry = {
        diagnostics = false;
        metrics = false;
        anthropic_retention = false;
      };
      # Configure Claude agent.
      agent_servers.claude-acp.type = "registry";
    };
  };

  # Install language server for nix.
  home.packages = with pkgs; [
    nil
    nixd
  ];
}
