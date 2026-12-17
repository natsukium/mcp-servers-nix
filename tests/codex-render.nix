{ pkgs }:
let
  inherit (import ../lib) evalModule;
  evaluated = evalModule pkgs {
    flavor = "codex";
    format = "toml";
    fileName = "config.toml";
    settings.servers = {
      remote = {
        url = "https://example.com/mcp";
        headers.Authorization = "Bearer token";
        env_http_headers.X-Api-Key = "API_KEY";
      };
      expanded = {
        url = "https://example.com/mcp";
        headers.Authorization = "Bearer \${TOKEN}";
      };
      legacy-sse = {
        type = "sse";
        url = "https://example.com/sse";
      };
    };
  };
  inherit (evaluated.config) configFile warnings;

  conflicting = evalModule pkgs {
    flavor = "codex";
    format = "toml";
    settings.servers.both = {
      url = "https://example.com/mcp";
      headers.A = "1";
      http_headers.B = "2";
    };
  };
  conflictRejected = !(builtins.tryEval (builtins.readFile conflicting.config.configFile)).success;
  hasWarning = needle: builtins.any (pkgs.lib.hasInfix needle) warnings;
in
{
  test-codex-render =
    assert conflictRejected;
    assert hasWarning "legacy-sse: Codex has no SSE transport";
    assert hasWarning "expanded: Codex does not expand variables in header 'Authorization'";
    pkgs.runCommand "test-codex-render"
      {
        nativeBuildInputs = [
          pkgs.remarshal
          pkgs.jq
        ];
      }
      ''
        toml2json ${configFile} > config.json

        jq -e '.mcp_servers.remote.http_headers == {"Authorization": "Bearer token"}' config.json > /dev/null \
          || (echo "FAIL: headers should be emitted as http_headers" && exit 1)
        jq -e '.mcp_servers.remote.env_http_headers == {"X-Api-Key": "API_KEY"}' config.json > /dev/null \
          || (echo "FAIL: native Codex keys should pass through unchanged" && exit 1)
        jq -e '[.mcp_servers[] | has("headers") or has("type")] | any | not' config.json > /dev/null \
          || (echo "FAIL: headers and type are not Codex keys and should not be emitted" && exit 1)

        touch $out
      '';
}
