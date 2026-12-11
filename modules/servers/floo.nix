{ lib, config, ... }:
let
  cfg = config.programs.floo;
in
{
  options.programs.floo = {
    enable = lib.mkEnableOption "floo";

    url = lib.mkOption {
      type = lib.types.str;
      default = "https://api.getfloo.com/mcp";
      description = ''
        URL of the Floo MCP server.
      '';
    };

    headers = lib.mkOption {
      type = with lib.types; attrsOf str;
      default = { };
      description = ''
        HTTP headers for authentication. Floo's hosted server uses OAuth
        by default (no headers required); a Floo API key can be supplied
        as a Bearer token instead.
        For security reasons, do not hardcode credentials in headers.
        Use variable expansion syntax (e.g., ''${VAR}) supported by the client.
        Set environment variables before launching the client instead.
      '';
      example = lib.literalExpression ''
        { Authorization = "Bearer \''${FLOO_KEY}"; }
      '';
    };
  };

  config.settings.servers = lib.mkIf cfg.enable {
    floo = {
      type = "http";
      inherit (cfg) url headers;
    };
  };
}
