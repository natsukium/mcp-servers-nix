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

  # OpenCode uses: command (array), environment (not env), type "local"/"remote", enabled
  renderOpenCodeServer = name: server: {
    server = renderOpenCodeServerV1 name server;
    warnings = [ ];
    assertions = [ ];
  };

  renderOpenCodeServerV1 =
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
  inherit normalizeServer;

  flavors = {
    claude = passthrough [ "mcpServers" ];
    claude-code = passthrough [ "mcpServers" ];
    codex = {
      keys = [ "mcp_servers" ];
      renderServer = renderCodexServer;
    };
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
  };
}
