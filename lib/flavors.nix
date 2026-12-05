{ lib }:
let
  # toString would render true as "1", which clients read as a different value
  scalarToString =
    v:
    if lib.isBool v then
      lib.boolToString v
    else if lib.isInt v || lib.isFloat v then
      toString v
    else
      v;

  normalizeServer =
    server:
    server
    // lib.optionalAttrs ((server.url or null) != null && (server.type or null) == null) {
      type = "http";
    }
    // lib.optionalAttrs (server ? args && lib.isList server.args) {
      args = map scalarToString server.args;
    }
    // lib.optionalAttrs (server ? env && lib.isAttrs server.env) {
      env = lib.mapAttrs (_: scalarToString) server.env;
    };

  # Merging a canonical key into the native key it maps to would need a
  # precedence rule per pair (and case-insensitive matching for headers), so an
  # entry that sets both is rejected instead.
  # Module-defined servers always carry `headers = { }` and `env = { }`
  # defaults, so an empty value must count as unset.
  isSet =
    server: key:
    server ? ${key}
    && !lib.elem server.${key} [
      null
      { }
      [ ]
    ];

  conflictAssertions =
    name: server: pairs:
    map (
      { canonical, native }:
      {
        assertion = !(isSet server canonical && isSet server native);
        message = "mcp-servers: server '${name}' sets both '${canonical}' and '${native}', which configure the same setting; use only one.";
      }
    ) pairs;

  passthrough = keys: {
    inherit keys;
    renderServer = _name: server: {
      inherit server;
      warnings = [ ];
      assertions = [ ];
    };
  };

  renderClaudeDesktopServer = name: server: {
    inherit server;
    warnings =
      lib.optional
        (lib.elem (server.type or null) [
          "http"
          "sse"
        ])
        "mcp-servers: ${name}: claude_desktop_config.json only supports local (stdio) servers; add remote servers in Claude Desktop under Settings > Connectors instead.";
    assertions = [ ];
  };

  renderCodexServer =
    name: server:
    let
      unexpanded = lib.attrNames (
        lib.filterAttrs (_: v: lib.isString v && lib.hasInfix "\${" v) (server.headers or { })
      );
    in
    {
      server =
        lib.removeAttrs server [
          "headers"
          "type"
        ]
        // lib.optionalAttrs (isSet server "headers") { http_headers = server.headers; };
      warnings =
        lib.optional ((server.type or null) == "sse") (
          "mcp-servers: ${name}: Codex has no SSE transport; the server will be contacted over Streamable HTTP."
        )
        ++ map (
          h:
          "mcp-servers: ${name}: Codex does not expand variables in header '${h}'; use env_http_headers or bearer_token_env_var instead."
        ) unexpanded;
      assertions = conflictAssertions name server [
        {
          canonical = "headers";
          native = "http_headers";
        }
      ];
    };

  # OpenCode V2 shape: command is one array, env is `environment`, transport
  # is "local"/"remote", and servers are enabled unless `disabled` is set.
  renderOpenCodeServer =
    name: server:
    let
      type = server.type or null;
      isRemote = lib.elem type [
        "remote"
        "http"
        "sse"
      ];
      command =
        if lib.isList (server.command or null) then
          server.command ++ (server.args or [ ])
        else if (server.command or null) != null then
          [ server.command ] ++ (server.args or [ ])
        else
          null;
      native = lib.removeAttrs server [
        "type"
        "command"
        "args"
        "env"
        "enabled"
      ];
    in
    {
      server =
        lib.filterAttrs
          (
            _: v:
            !lib.elem v [
              null
              { }
              [ ]
            ]
          )
          (
            native
            // {
              type = if isRemote then "remote" else "local";
            }
            // lib.optionalAttrs (!isRemote) { inherit command; }
            // lib.optionalAttrs (isSet server "env") { environment = server.env; }
            // lib.optionalAttrs (server ? enabled) { disabled = !server.enabled; }
          );
      warnings = [ ];
      assertions = conflictAssertions name server [
        {
          canonical = "env";
          native = "environment";
        }
        {
          canonical = "enabled";
          native = "disabled";
        }
      ];
    };

in
{
  inherit normalizeServer;

  flavors = {
    claude = {
      keys = [ "mcpServers" ];
      renderServer = renderClaudeDesktopServer;
    };
    claude-code = passthrough [ "mcpServers" ];
    codex = {
      keys = [ "mcp_servers" ];
      renderServer = renderCodexServer;
    };
    opencode = {
      keys = [
        "mcp"
        "servers"
      ];
      renderServer = renderOpenCodeServer;
    };
    vscode = passthrough [ "servers" ];
    vscode-workspace = passthrough [ "servers" ];
    zed = passthrough [ "context_servers" ];
  };
}
