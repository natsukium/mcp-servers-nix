{ pkgs }:
let
  inherit (pkgs) lib;
  inherit (import ../lib) evalModule;

  oauth = {
    clientId = "client-123";
    callbackPort = 3118;
    scopes = [
      "read"
      "write"
    ];
    authServerMetadataUrl = "https://auth.example.com/.well-known/oauth-authorization-server";
  };

  render =
    flavor: servers:
    let
      evaluated = evalModule pkgs {
        inherit flavor;
        format = "json";
        settings.servers = servers;
      };
    in
    {
      config = lib.importJSON evaluated.config.configFile;
      inherit (evaluated.config) warnings;
    };

  rejects =
    flavor: servers:
    !(builtins.tryEval (
      builtins.readFile
        (evalModule pkgs {
          inherit flavor;
          settings.servers = servers;
        }).config.configFile
    )).success;

  remote = {
    url = "https://example.com/mcp";
    inherit oauth;
  };
  warned = r: needle: lib.any (lib.hasInfix needle) r.warnings;

  claudeCode = render "claude-code" { s = remote; };
  codex = render "codex" { s = remote; };
  opencode = render "opencode" {
    s = remote;
    off = {
      url = "https://example.com/mcp";
      oauth = false;
    };
    local-off = {
      command = "foo";
      oauth = false;
    };
  };
  vscode = render "vscode-workspace" { s = remote; };
  vscodePortOnly = render "vscode-workspace" {
    s = {
      url = "https://example.com/mcp";
      oauth.callbackPort = 3118;
    };
  };
  zed = render "zed" { s = remote; };
  zedNoClientId = render "zed" {
    s = {
      url = "https://example.com/mcp";
      oauth.scopes = [ "read" ];
    };
  };
  zedSecretOnly = render "zed" {
    s = {
      url = "https://example.com/mcp";
      oauth.client_secret = "from-keychain";
    };
  };
  claudeDesktop = render "claude" {
    s = {
      url = "https://example.com/mcp";
      oauth.client_id = "native";
    };
  };
  stdio = render "claude-code" {
    s = {
      command = "foo";
      oauth.clientId = "x";
    };
  };
  native = render "codex" {
    s = {
      url = "https://example.com/mcp";
      oauth = {
        clientId = "x";
        callback_url = "https://example.com/cb";
      };
    };
  };

  moduleConfig = evalModule pkgs {
    flavor = "claude-code";
    programs.slite = {
      enable = true;
      oauth.clientId = "slite-client";
    };
  };
  moduleDefaults = evalModule pkgs {
    flavor = "claude-code";
    programs.slite.enable = true;
  };
in
{
  test-oauth-render =
    assert
      claudeCode.config.mcpServers.s.oauth == {
        clientId = "client-123";
        callbackPort = 3118;
        scopes = "read write";
        authServerMetadataUrl = "https://auth.example.com/.well-known/oauth-authorization-server";
      };

    assert
      codex.config.mcp_servers.s.oauth == {
        client_id = "client-123";
        callback_port = 3118;
      };
    assert
      codex.config.mcp_servers.s.scopes == [
        "read"
        "write"
      ];
    assert warned codex "oauth.authServerMetadataUrl is not supported";

    assert
      opencode.config.mcp.servers.s.oauth == {
        client_id = "client-123";
        callback_port = 3118;
        scope = "read write";
        auth_server_metadata_url = "https://auth.example.com/.well-known/oauth-authorization-server";
      };
    assert opencode.config.mcp.servers.off.oauth == false;
    assert !(opencode.config.mcp.servers.local-off ? oauth);
    assert warned opencode "local-off: oauth only applies to remote";

    assert vscode.config.servers.s.oauth == { clientId = "client-123"; };
    assert warned vscode "oauth.callbackPort is not supported";
    assert !(vscodePortOnly.config.servers.s ? oauth);

    assert zed.config.context_servers.s.oauth == { client_id = "client-123"; };
    assert !(zedNoClientId.config.context_servers.s ? oauth);
    assert warned zedNoClientId "oauth.scopes is not supported";
    assert !(zedSecretOnly.config.context_servers.s ? oauth);
    assert warned zedSecretOnly "requires oauth.client_id";

    assert !(claudeDesktop.config.mcpServers.s ? oauth);
    assert warned claudeDesktop "claude_desktop_config.json has no OAuth settings";

    assert !(stdio.config.mcpServers.s ? oauth);
    assert warned stdio "oauth only applies to remote";

    assert
      native.config.mcp_servers.s.oauth == {
        client_id = "x";
        callback_url = "https://example.com/cb";
      };

    assert rejects "codex" {
      s = {
        url = "https://example.com/mcp";
        oauth = {
          clientId = "a";
          client_id = "b";
        };
      };
    };
    assert rejects "codex" {
      s = {
        url = "https://example.com/mcp";
        oauth.scopes = [ "a" ];
        scopes = [ "b" ];
      };
    };

    assert
      (lib.importJSON moduleConfig.config.configFile).mcpServers.slite.oauth == {
        clientId = "slite-client";
      };
    assert !((lib.importJSON moduleDefaults.config.configFile).mcpServers.slite ? oauth);
    pkgs.runCommand "test-oauth-render" { } "touch $out";
}
