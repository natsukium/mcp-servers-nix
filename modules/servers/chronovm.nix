{ lib, config, ... }:
let
  cfg = config.programs.chronovm;
in
{
  options.programs.chronovm = {
    enable = lib.mkEnableOption "chronovm";

    url = lib.mkOption {
      type = lib.types.str;
      default = "https://chronovm.com/mcp";
      description = ''
        URL of the ChronoVM Streamable HTTP MCP server.
      '';
    };

    headers = lib.mkOption {
      type = with lib.types; attrsOf str;
      default = { };
      description = ''
        HTTP headers for authentication. Discovery, benchmark, and trial-key
        tools work without headers; full KVM microVM sandboxes use a Bearer
        API key from https://chronovm.com/studio.
        For security reasons, do not hardcode credentials in headers.
        Use the client's variable expansion syntax (e.g., ''${VAR} for Claude Code;
        see docs/configuration-reference.md for other clients).
        Set environment variables before launching the client instead.
      '';
      example = lib.literalExpression ''
        { Authorization = "Bearer \''${CHRONOVM_API_KEY}"; }
      '';
    };
  };

  config.settings.servers = lib.mkIf cfg.enable {
    chronovm = {
      type = "http";
      inherit (cfg) url headers;
    };
  };
}
