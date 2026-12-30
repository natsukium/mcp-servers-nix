{ lib }:
lib.mkOption {
  default = { };
  description = ''
    OAuth client settings for remote (http/sse) servers whose authorization
    server does not support dynamic client registration, such as Slack,
    GitHub, or Microsoft Entra ID. Leave unset for servers that register
    clients automatically.
    Client secrets are not configurable here because the Nix store is
    world-readable; enter them through the client instead (for example
    `claude mcp add --client-secret`).
    Each client supports a different subset of these settings; unsupported
    ones are dropped with a warning.
  '';
  type = lib.types.submodule {
    options = {
      clientId = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Pre-registered OAuth client ID.";
      };
      callbackPort = lib.mkOption {
        type = lib.types.nullOr lib.types.port;
        default = null;
        description = ''
          Fixed loopback port for the OAuth redirect. Must match the redirect
          URI registered for the client ID.
        '';
      };
      scopes = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Scopes to request instead of the ones the server advertises.";
      };
      authServerMetadataUrl = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Authorization server metadata URL, which skips discovery.";
      };
    };
  };
}
