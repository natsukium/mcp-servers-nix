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

  renderPassthrough = _name: server: {
    inherit server;
    warnings = [ ];
    assertions = [ ];
  };

  oauthCanonicalKeys = [
    "clientId"
    "callbackPort"
    "scopes"
    "authServerMetadataUrl"
  ];

  joinScopes = lib.concatStringsSep " ";

  # spec maps each canonical key to null (the client cannot express it) or
  # { key; apply ? id; atServer ? false; }, where atServer places the value on
  # the server entry instead of inside `oauth` (Codex scopes).
  renderOAuth =
    {
      spec,
      required ? null,
      allowFalse ? false,
      unsupportedReason ? null,
    }:
    name: server:
    let
      oauth = server.oauth or null;
      isRemote = lib.elem (server.type or null) [
        "http"
        "sse"
        "remote"
      ];
      empty = {
        oauth = null;
        atServer = { };
        warnings = [ ];
        assertions = [ ];
      };
      drop = msg: empty // { warnings = [ "mcp-servers: ${name}: ${msg}" ]; };

      canonical = lib.filterAttrs (k: v: lib.elem k oauthCanonicalKeys && isSet oauth k) oauth;
      native = lib.removeAttrs oauth oauthCanonicalKeys;
      supported = lib.filterAttrs (k: _: spec.${k} != null) canonical;
      unsupported = lib.attrNames (lib.removeAttrs canonical (lib.attrNames supported));
      convert =
        placeAtServer:
        lib.mapAttrs' (k: v: lib.nameValuePair spec.${k}.key ((spec.${k}.apply or lib.id) v)) (
          lib.filterAttrs (k: _: (spec.${k}.atServer or false) == placeAtServer) supported
        );
      inOAuth = convert false;
      atServer = convert true;
      rendered = native // inOAuth;
      emit = rendered != { } && (required == null || rendered ? ${required});
    in
    if oauth == null || oauth == { } then
      empty
    else if unsupportedReason != null then
      drop "${unsupportedReason} oauth was dropped."
    else if !isRemote then
      drop "oauth only applies to remote (http/sse) servers and was dropped."
    else if oauth == false then
      if allowFalse then
        empty // { oauth = false; }
      else
        drop "'oauth = false' is not understood by this client and was dropped."
    else
      {
        oauth = if emit then rendered else null;
        inherit atServer;
        warnings =
          map (
            k: "mcp-servers: ${name}: oauth.${k} is not supported by this client and was dropped."
          ) unsupported
          ++ lib.optional (!emit && rendered != { }) (
            "mcp-servers: ${name}: oauth was omitted because this client requires oauth.${required}."
          );
        assertions =
          lib.mapAttrsToList (k: _: {
            assertion = !(native ? ${spec.${k}.key});
            message = "mcp-servers: server '${name}' sets both 'oauth.${k}' and 'oauth.${spec.${k}.key}', which configure the same setting; use only one.";
          }) (lib.filterAttrs (k: _: !(spec.${k}.atServer or false)) supported)
          ++ lib.mapAttrsToList (key: _: {
            assertion = !(server ? ${key});
            message = "mcp-servers: server '${name}' sets both 'oauth.scopes' and '${key}', which configure the same setting; use only one.";
          }) atServer;
      };

  withOAuth =
    oauthArgs: render: name: server:
    let
      o = renderOAuth oauthArgs name server;
      base = render name (lib.removeAttrs server [ "oauth" ]);
    in
    {
      server = base.server // o.atServer // lib.optionalAttrs (o.oauth != null) { inherit (o) oauth; };
      warnings = base.warnings ++ o.warnings;
      assertions = base.assertions ++ o.assertions;
    };

  oauthSpecs = {
    claude = {
      spec = lib.genAttrs oauthCanonicalKeys (_: null);
      unsupportedReason = "claude_desktop_config.json has no OAuth settings;";
    };
    claude-code.spec = {
      clientId.key = "clientId";
      callbackPort.key = "callbackPort";
      scopes = {
        key = "scopes";
        apply = joinScopes;
      };
      authServerMetadataUrl.key = "authServerMetadataUrl";
    };
    codex.spec = {
      clientId.key = "client_id";
      callbackPort.key = "callback_port";
      scopes = {
        key = "scopes";
        atServer = true;
      };
      authServerMetadataUrl = null;
    };
    opencode = {
      spec = {
        clientId.key = "client_id";
        callbackPort.key = "callback_port";
        scopes = {
          key = "scope";
          apply = joinScopes;
        };
        authServerMetadataUrl.key = "auth_server_metadata_url";
      };
      allowFalse = true;
    };
    vscode.spec = {
      clientId.key = "clientId";
      callbackPort = null;
      scopes = null;
      authServerMetadataUrl = null;
    };
    zed = {
      spec = {
        clientId.key = "client_id";
        callbackPort = null;
        scopes = null;
        authServerMetadataUrl = null;
      };
      required = "client_id";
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
      renderServer = withOAuth oauthSpecs.claude renderClaudeDesktopServer;
    };
    claude-code = {
      keys = [ "mcpServers" ];
      renderServer = withOAuth oauthSpecs.claude-code renderPassthrough;
    };
    codex = {
      keys = [ "mcp_servers" ];
      renderServer = withOAuth oauthSpecs.codex renderCodexServer;
    };
    opencode = {
      keys = [
        "mcp"
        "servers"
      ];
      renderServer = withOAuth oauthSpecs.opencode renderOpenCodeServer;
    };
    vscode = {
      keys = [ "servers" ];
      renderServer = withOAuth oauthSpecs.vscode renderPassthrough;
    };
    vscode-workspace = {
      keys = [ "servers" ];
      renderServer = withOAuth oauthSpecs.vscode renderPassthrough;
    };
    zed = {
      keys = [ "context_servers" ];
      renderServer = withOAuth oauthSpecs.zed renderPassthrough;
    };
  };
}
