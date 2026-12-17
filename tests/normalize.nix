{ pkgs }:
let
  inherit (import ../lib) mkConfig;
  claudeCodeConfig = mkConfig pkgs {
    flavor = "claude-code";
    fileName = ".mcp.json";
    settings.servers = {
      remote-without-type.url = "https://example.com/mcp";
      remote-sse = {
        type = "sse";
        url = "https://example.com/sse";
      };
      scalars = {
        command = "foo";
        args = [
          true
          false
          42
          "plain"
        ];
        env = {
          FLAG = true;
          COUNT = 3;
        };
      };
    };
  };
in
{
  test-normalize-server =
    pkgs.runCommand "test-normalize-server" { nativeBuildInputs = [ pkgs.jq ]; }
      ''
        config=${claudeCodeConfig}

        jq -e '.mcpServers."remote-without-type".type == "http"' $config > /dev/null \
          || (echo "FAIL: url without type should be inferred as http" && exit 1)
        jq -e '.mcpServers."remote-sse".type == "sse"' $config > /dev/null \
          || (echo "FAIL: explicit type should be kept" && exit 1)
        jq -e '.mcpServers.scalars.args == ["true", "false", "42", "plain"]' $config > /dev/null \
          || (echo "FAIL: args should be stringified with booleans as true/false" && exit 1)
        jq -e '.mcpServers.scalars.env == {"FLAG": "true", "COUNT": "3"}' $config > /dev/null \
          || (echo "FAIL: env values should be stringified with booleans as true/false" && exit 1)

        touch $out
      '';
}
