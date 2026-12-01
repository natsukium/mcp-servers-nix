{ lib, config, ... }:
let
  cfg = config.programs.slack;
in
{
  options.programs.slack = {
    enable = lib.mkEnableOption "Slack's hosted MCP server";

    url = lib.mkOption {
      type = lib.types.str;
      default = "https://mcp.slack.com/mcp";
      description = ''
        URL of the Slack MCP server.
      '';
    };

    oauth = import ../../lib/oauth-option.nix { inherit lib; };
  };

  config = {
    # Slack's authorization server has no dynamic client registration; this is
    # the client Slack publishes for MCP hosts, registered for a redirect on
    # port 3118.
    programs.slack.oauth = {
      clientId = lib.mkDefault "1601185624273.8899143856786";
      callbackPort = lib.mkDefault 3118;
    };

    settings.servers = lib.mkIf cfg.enable {
      slack = {
        type = "http";
        inherit (cfg) url;
        oauth = lib.filterAttrs (_: v: v != null && v != [ ]) cfg.oauth;
      };
    };
  };
}
