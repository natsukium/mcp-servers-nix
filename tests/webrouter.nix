{ pkgs }:
let
  mcp-servers = import ../. { inherit pkgs; };
  config = mcp-servers.lib.mkConfig pkgs { programs.webrouter.enable = true; };
in
{
  test-webrouter-module = pkgs.runCommand "test-webrouter-module" { } ''
    command=$(${pkgs.jq}/bin/jq -er '.mcpServers.webrouter.command' ${config})
    test -x "$command"
    test "$command" = "${pkgs.lib.getExe mcp-servers.packages.webrouter-mcp}"
    touch "$out"
  '';
}
