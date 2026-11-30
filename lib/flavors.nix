{ lib }:
let
  passthrough = keys: {
    inherit keys;
    renderServer = _name: server: server;
  };

  # OpenCode uses: command (array), environment (not env), type "local"/"remote", enabled
  renderOpenCodeServer =
    _name: server:
    let
      serverType = server.type or null;
      commandArray =
        if server ? command && server.command != null then
          [ server.command ] ++ (server.args or [ ])
        else
          [ ];
      opencodeType = if serverType == "stdio" || serverType == null then "local" else "remote";
      isRemote = serverType == "http" || serverType == "sse";
      serverEnv = server.env or { };
    in
    lib.filterAttrs (k: v: v != null && v != { } && v != [ ]) (
      {
        type = opencodeType;
        enabled = true;
      }
      // (
        if isRemote then
          {
            url = server.url or null;
            headers = server.headers or { };
          }
        else
          {
            command = commandArray;
          }
      )
      // lib.optionalAttrs (serverEnv != { }) {
        environment = serverEnv;
      }
    );
in
{
  claude = passthrough [ "mcpServers" ];
  claude-code = passthrough [ "mcpServers" ];
  codex = passthrough [ "mcp_servers" ];
  opencode = {
    keys = [ "mcp" ];
    renderServer = renderOpenCodeServer;
  };
  vscode = passthrough [
    "mcp"
    "servers"
  ];
  vscode-workspace = passthrough [ "servers" ];
  zed = passthrough [ "context_servers" ];
}
