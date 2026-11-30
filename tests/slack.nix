{ pkgs }:
let
  inherit (pkgs) lib;
  inherit (import ../lib) evalModule;
  render =
    flavor: programs:
    lib.importJSON
      (evalModule pkgs {
        inherit flavor programs;
      }).config.configFile;

  defaults = render "claude-code" { slack.enable = true; };
  ownApp = render "claude-code" {
    slack = {
      enable = true;
      oauth.clientId = "my-app";
    };
  };
  opencode = render "opencode" { slack.enable = true; };
in
{
  test-slack-module =
    assert
      defaults.mcpServers.slack == {
        type = "http";
        url = "https://mcp.slack.com/mcp";
        oauth = {
          clientId = "1601185624273.8899143856786";
          callbackPort = 3118;
        };
      };
    # Overriding the client ID alone keeps the published callback port
    assert
      ownApp.mcpServers.slack.oauth == {
        clientId = "my-app";
        callbackPort = 3118;
      };
    assert opencode.mcp.servers.slack.oauth.client_id == "1601185624273.8899143856786";
    pkgs.runCommand "test-slack-module" { } "touch $out";
}
