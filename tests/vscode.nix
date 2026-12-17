{ pkgs }:
let
  inherit (import ../lib) mkConfig;
  mkVscodeConfig =
    flavor:
    mkConfig pkgs {
      inherit flavor;
      fileName = "mcp.json";
      programs.fetch = {
        enable = true;
        envFile = ./textlint/default.nix;
      };
      settings.inputs = [
        {
          type = "promptString";
          id = "token";
        }
      ];
    };
in
{
  test-vscode-mcp-json =
    pkgs.runCommand "test-vscode-mcp-json" { nativeBuildInputs = [ pkgs.jq ]; }
      ''
        for c in ${mkVscodeConfig "vscode"} ${mkVscodeConfig "vscode-workspace"}; do
          jq -e 'keys == ["inputs", "servers"]' $c > /dev/null \
            || (echo "FAIL: mcp.json should have top-level servers and inputs only" && exit 1)
          jq -e '.servers.fetch.envFile | endswith("default.nix")' $c > /dev/null \
            || (echo "FAIL: envFile should be passed to VS Code instead of wrapping" && exit 1)
          jq -e '.servers.fetch.command | endswith("/bin/mcp-server-fetch")' $c > /dev/null \
            || (echo "FAIL: command should be the unwrapped package" && exit 1)
        done
        touch $out
      '';
}
