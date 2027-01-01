{ pkgs }:
let
  mcp-servers = import ../. { inherit pkgs; };
  default-config = mcp-servers.lib.evalModule pkgs {
    flavor = "claude-code";
    programs.chronovm.enable = true;
  };
  auth-config = mcp-servers.lib.evalModule pkgs {
    flavor = "claude-code";
    programs.chronovm = {
      enable = true;
      headers.Authorization = "Bearer \${CHRONOVM_API_KEY}";
    };
  };
in
{
  test-chronovm-module =
    pkgs.runCommand "test-chronovm-module" { nativeBuildInputs = with pkgs; [ jq ]; }
      ''
        touch $out

        test -f ${default-config.config.configFile}
        jq -e '.mcpServers.chronovm.type == "http"' ${default-config.config.configFile}
        jq -e '.mcpServers.chronovm.url == "https://chronovm.com/mcp"' ${default-config.config.configFile}

        test -f ${auth-config.config.configFile}
        jq -e '.mcpServers.chronovm.headers.Authorization == "Bearer ''${CHRONOVM_API_KEY}"' ${auth-config.config.configFile}
      '';
}
