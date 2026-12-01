# Configuration Reference

## Module Options

For a complete list of all module options (global options, common per-server options, and server-specific options), see the auto-generated [Module Options Reference](module-options.md).

## Security

### Credential Handling

All files in `/nix/store` are world-readable. **Never hardcode credentials** in `env` or `headers` attributes — they will be stored in plain text in the Nix store.

### envFile

Use `envFile` to load environment variables from a file at runtime:

```nix
programs.github = {
  enable = true;
  envFile = /path/to/secrets/.env;
};
```

The `.env` file should contain `KEY=VALUE` pairs, one per line. Lines starting with `#` are treated as comments.

When `flavor` is `"vscode"` or `"vscode-workspace"`, the env file path is passed directly to VS Code as a parameter. For all other flavors, the package is wrapped with a script that exports the variables before launching.

### passwordCommand

Use `passwordCommand` to retrieve secrets from password managers or other tools at runtime.

**String form** — the command should output `KEY=VALUE` lines:

```nix
programs.github = {
  enable = true;
  passwordCommand = "pass mcp/github";
};
```

**Attribute set form** — keys are variable names, values are command lists:

```nix
programs.github = {
  enable = true;
  passwordCommand = {
    GITHUB_PERSONAL_ACCESS_TOKEN = [ "gh" "auth" "token" ];
  };
};
```

`passwordCommand` always wraps the package regardless of flavor.

### Headers with Client-Side Variable Expansion

For `http` and `sse` transport types, use variable expansion syntax supported by the client instead of hardcoding credentials in `headers`:

```nix
programs.some-server = {
  enable = true;
  type = "sse";
  url = "https://api.example.com/mcp";
  headers = {
    Authorization = "Bearer \${API_TOKEN}";
  };
};
```

Set the environment variable (`API_TOKEN` in this case) before launching the client. The expansion syntax depends on the client, and the example above only works for Claude Code:

| Flavor | Syntax in `headers` | Notes |
|--------|---------------------|-------|
| `claude-code` | `${VAR}`, `${VAR:-default}` | |
| `vscode`, `vscode-workspace` | `${env:VAR}`, `${input:id}` | `inputs` prompt once and store the value securely |
| `opencode` | `{env:VAR}`, `{file:path}` | |
| `codex` | none | Use `env_http_headers` (header name to variable name) or `bearer_token_env_var` through `settings.servers.<name>` |
| `zed` | none | |
| `claude` | n/a | Remote servers are added in Claude Desktop's Connectors settings, not in the config file |

Note that `passwordCommand` only works with `stdio` servers since `http`/`sse` servers are not wrapped.

### OAuth Client Settings

Most hosted MCP servers register clients automatically and need nothing beyond `url`. Servers whose authorization server does not (Slack, GitHub, Asana, Box, HubSpot, Google Cloud, Microsoft Entra ID) need a pre-registered client ID, and usually a callback port that matches the redirect URI registered for it:

```nix
programs.some-server = {
  enable = true;
  type = "http";
  url = "https://mcp.example.com/mcp";
  oauth = {
    clientId = "1234.5678";
    callbackPort = 3118;
  };
};
```

The same `oauth` attribute set works in `settings.servers.<name>`. Each client supports a different subset; unsupported settings are dropped with an evaluation warning:

| Flavor | `clientId` | `callbackPort` | `scopes` | `authServerMetadataUrl` |
|--------|:-:|:-:|:-:|:-:|
| `claude-code` | ✓ | ✓ | ✓ | ✓ |
| `opencode` | ✓ | ✓ | ✓ | ✓ |
| `codex` | ✓ | ✓ | ✓ | |
| `vscode`, `vscode-workspace` | ✓ | | | |
| `zed` | ✓ (required) | | | |
| `claude` | | | | |

There is no option for a client secret, because it would be written to the world-readable Nix store. Enter it through the client: `claude mcp add --client-secret` (Claude Code), the "Set Client Secret" CodeLens in `mcp.json` (VS Code), or the prompt Zed shows on first connection. Codex and opencode only read secrets from their config files.

The home-manager and devenv modules do not pass `oauth` through and warn when it is set.

## Flake-Parts Module Options

The [flake-parts](https://flake.parts/) module (`flakeModule`) provides options under `perSystem.mcp-servers`. These are separate from the core module options — they orchestrate multi-flavor configuration and development shell setup.

### programs

```
perSystem.mcp-servers.programs
```

Base MCP server configuration applied to all enabled flavors. Same structure as the core module's `programs`.

```nix
mcp-servers.programs = {
  playwright.enable = true;
  github.enable = true;
};
```

### settings

```
perSystem.mcp-servers.settings
```

Additional freeform configuration applied to all enabled flavors. Use `settings.servers` to add custom MCP servers.

```nix
mcp-servers.settings.servers = {
  obsidian = {
    command = "${pkgs.nodejs}/bin/npx";
    args = [ "-y" "mcp-obsidian" "/path/to/vault" ];
  };
};
```

### addGcRoot

```
perSystem.mcp-servers.addGcRoot
```

**Type:** `bool` **Default:** `true`

Whether to add generated config files to garbage collector roots. Prevents `nix-collect-garbage` from removing configuration files and the MCP server packages they reference.

### flavors.\<name\>

```
perSystem.mcp-servers.flavors.<name>.{enable, programs, settings}
```

Per-flavor configuration. Currently supported flavors: `claude-code` and `vscode-workspace`.

- `enable`: Enable configuration generation for this flavor
- `programs`: Override base programs for this flavor (recursively merged)
- `settings`: Override base settings for this flavor (recursively merged)

```nix
mcp-servers.flavors = {
  claude-code = {
    enable = true;
    programs.filesystem.args = [ "../.." ];
  };
  vscode-workspace = {
    enable = true;
    programs.playwright.env.CUSTOM_SETTING = "vscode-value";
  };
};
```

### Read-Only Outputs

These are computed from the configuration above and can be consumed in your flake:

| Option | Type | Description |
|--------|------|-------------|
| `configs` | `attrsOf package` | Generated configuration files for each enabled flavor |
| `packages` | `listOf package` | All enabled MCP server packages |
| `shellHook` | `str` | Shell hook that creates symlinks for enabled flavor configs |
| `devShell` | `package` | Development shell with MCP server packages and config setup |

```nix
# Use the generated devShell directly
devShells.default = config.mcp-servers.devShell;

# Or compose with your own
devShells.default = pkgs.mkShell {
  buildInputs = [ pkgs.nodejs ] ++ config.mcp-servers.packages;
  shellHook = config.mcp-servers.shellHook + ''
    echo "MCP servers configured!"
  '';
};
```

## devenv Module Options

The devenv module (`devenvModules.default`) provides `mcp-servers.programs` and `mcp-servers.settings` options — the same interface as the [flake-parts module](#flake-parts-module-options). It maps configurations to devenv's native `claude.code.mcpServers`.

## Home Manager Module Options

The home-manager module (`homeManagerModules.default`) provides `mcp-servers.programs` and `mcp-servers.settings` options — the same interface as the [flake-parts module](#flake-parts-module-options). It maps configurations to home-manager's `programs.mcp.servers`, which is the centralized MCP server registry consumed by individual programs via `enableMcpIntegration`. Users must set `programs.mcp.enable = true` separately.
