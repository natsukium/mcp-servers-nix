{ pkgs }:
let
  inherit (import ../lib) evalModule;
  evaluated = evalModule pkgs {
    settings.servers = {
      local.command = "foo";
      remote.url = "https://example.com/mcp";
    };
  };
  inherit (evaluated.config) warnings;
in
{
  test-claude-desktop-remote-warning =
    assert builtins.length warnings == 1;
    assert pkgs.lib.hasPrefix "mcp-servers: remote: claude_desktop_config.json only supports local" (
      builtins.head warnings
    );
    pkgs.runCommand "test-claude-desktop-remote-warning" { } "touch $out";
}
