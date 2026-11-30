# OpenCode V2 places servers under mcp.servers, uses one command array,
# `environment` instead of `env`, "local"/"remote" types and `disabled`.
{ pkgs }:
let
  inherit (import ../lib) evalModule mkConfig;
  testConfig = mkConfig pkgs {
    flavor = "opencode";
    fileName = "opencode.json";

    programs = {
      filesystem = {
        enable = true;
        args = [ "/test/path" ];
        env.TOKEN = "secret";
      };
      fetch.enable = true;
    };

    settings.servers = {
      remote-canonical = {
        url = "https://example.com/mcp";
        headers.Authorization = "Bearer {env:TOKEN}";
      };
      native-local = {
        type = "local";
        command = [
          "npx"
          "server"
        ];
        environment.KEY = "value";
        timeout.startup = 5000;
      };
      native-remote = {
        type = "remote";
        url = "https://example.com/mcp";
        oauth = false;
      };
      v1-disabled = {
        command = "foo";
        enabled = false;
      };
    };
  };

  rejects =
    server:
    !(builtins.tryEval (
      builtins.readFile
        (evalModule pkgs {
          flavor = "opencode";
          settings.servers.conflict = server;
        }).config.configFile
    )).success;
in
{
  test-opencode-format =
    assert rejects {
      command = "foo";
      env.A = "1";
      environment.B = "2";
    };
    assert rejects {
      command = "foo";
      enabled = true;
      disabled = true;
    };
    pkgs.runCommand "test-opencode-format" { nativeBuildInputs = [ pkgs.jq ]; } ''
      c=${testConfig}
      check() { jq -e "$1" $c > /dev/null || (echo "FAIL: $2" && exit 1); }

      check '.mcp | keys == ["servers"]' "servers should live under mcp.servers"
      check '.mcpServers == null' "mcpServers should not be emitted"

      check '.mcp.servers.filesystem.type == "local"' "stdio server should be local"
      check '.mcp.servers.filesystem.command[-1] == "/test/path"' "args should be appended to the command array"
      check '.mcp.servers.filesystem.environment == {"TOKEN": "secret"}' "env should be emitted as environment"
      check '[.mcp.servers[] | has("enabled") or has("env") or has("args")] | any | not' "V1 and canonical keys should not be emitted"
      check '.mcp.servers.fetch.headers == null' "empty headers should be dropped"

      check '.mcp.servers."remote-canonical" == {"type": "remote", "url": "https://example.com/mcp", "headers": {"Authorization": "Bearer {env:TOKEN}"}}' "url-only server should be remote"

      check '.mcp.servers."native-local" == {"type": "local", "command": ["npx", "server"], "environment": {"KEY": "value"}, "timeout": {"startup": 5000}}' "native local entry should pass through"
      check '.mcp.servers."native-remote".oauth == false' "native keys should pass through"
      check '.mcp.servers."v1-disabled".disabled == true' "enabled = false should become disabled = true"

      touch $out
    '';
}
