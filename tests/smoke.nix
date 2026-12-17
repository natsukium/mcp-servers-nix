{ pkgs }:
let
  inherit (import ../lib) mkConfig;

  mkClientConfig =
    flavor: extra:
    mkConfig pkgs (
      {
        inherit flavor;
        programs.memory.enable = true;
        settings.servers.remote = {
          url = "https://example.invalid/mcp";
          headers.X-Test = "1";
        };
      }
      // extra
    );
in
{
  test-smoke-claude-code =
    pkgs.runCommand "test-smoke-claude-code"
      {
        nativeBuildInputs = [ pkgs.claude-code ];
      }
      ''
        export HOME=$(mktemp -d)
        mkdir -p $HOME/.claude project
        echo '{"enableAllProjectMcpServers": true}' > $HOME/.claude/settings.json
        cp ${mkClientConfig "claude-code" { }} project/.mcp.json
        cd project

        timeout 120 claude mcp list > list.txt 2>&1 || true
        cat list.txt

        grep -q '^memory: .*Connected' list.txt \
          || (echo "FAIL: Claude Code should start the stdio server and complete the handshake" && exit 1)
        grep -q '^remote: https://example.invalid/mcp (HTTP)' list.txt \
          || (echo "FAIL: Claude Code should read the remote server as HTTP" && exit 1)

        touch $out
      '';

  test-smoke-codex =
    pkgs.runCommand "test-smoke-codex"
      {
        nativeBuildInputs = [
          pkgs.codex
          pkgs.jq
        ];
      }
      ''
        export CODEX_HOME=$(mktemp -d)
        cp ${
          mkClientConfig "codex" {
            format = "toml";
            fileName = "config.toml";
          }
        } $CODEX_HOME/config.toml

        codex mcp list --json > list.json
        cat list.json

        jq -e '.[] | select(.name == "memory") | .transport.type == "stdio"' list.json > /dev/null \
          || (echo "FAIL: Codex should read memory as a stdio server" && exit 1)
        jq -e '.[] | select(.name == "remote") | .transport == (.transport + {type: "streamable_http", http_headers: {"X-Test": "1"}})' list.json > /dev/null \
          || (echo "FAIL: Codex should read remote as streamable HTTP with its headers" && exit 1)

        touch $out
      '';

  test-smoke-opencode =
    pkgs.runCommand "test-smoke-opencode"
      {
        nativeBuildInputs = [ pkgs.opencode ];
        __darwinAllowLocalNetworking = true;
      }
      ''
        export HOME=$(mktemp -d)
        export OPENCODE_SERVER_PASSWORD=smoke
        mkdir project
        cp ${mkClientConfig "opencode" { }} project/opencode.json
        cd project

        opencode serve --port 0 > serve.log 2>&1 &
        server=$!
        trap 'kill $server 2>/dev/null || true' EXIT
        for _ in $(seq 30); do
          url=$(grep -o 'http://127.0.0.1:[0-9]*' serve.log || true)
          [ -n "$url" ] && break
          sleep 1
        done

        # The server answers before its MCP clients have started, so an early list is empty.
        for _ in $(seq 60); do
          opencode mcp list --server $url > list.txt 2>&1 || true
          grep -q 'memory.*connected' list.txt && break
          sleep 1
        done
        cat list.txt

        grep -q 'memory.*connected' list.txt \
          || (cat serve.log; echo "FAIL: opencode should start the stdio server from mcp.servers" && exit 1)
        grep -q 'remote' list.txt \
          || (echo "FAIL: opencode should read the remote server from mcp.servers" && exit 1)

        touch $out
      '';
}
