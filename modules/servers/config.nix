{
  config,
  pkgs,
  lib,
  ...
}:
let
  inherit (import ../../lib/flavors.nix { inherit lib; }) flavors normalizeServer;
in
{
  options = {
    format = lib.mkOption {
      type = lib.types.enum [
        "json"
        "yaml"
        "toml"
        "toml-inline"
      ];
      default = "json";
      description = ''
        Configuration file format.
      '';
    };
    flavor = lib.mkOption {
      type = lib.types.enum (lib.attrNames flavors);
      default = "claude";
      description = ''
        Configuration file type.
        - "claude": Standard Claude Desktop configuration format using "mcpServers" key
        - "claude-code": Claude Code configuration format using "mcpServers" key
        - "codex": Codex CLI configuration format using "mcp_servers" key
        - "opencode": OpenCode configuration format using "mcp.servers" keys with command as array
        - "vscode": VSCode user profile mcp.json format with top-level "servers" key
        - "vscode-workspace": VSCode workspace configuration format with top-level "servers" key,
        - "zed": Zed configuration format with top-level "context_servers" key,
      '';
    };
    fileName = lib.mkOption {
      type = lib.types.str;
      default = "claude_desktop_config.json";
      description = ''
        Configuration file name.
      '';
    };
    configFile = lib.mkOption {
      type = lib.types.path;
      readOnly = true;
      description = ''
        Generated config file derived from the settings.
      '';
    };
    settings = lib.mkOption {
      default = { };
      type = lib.types.submodule {
        freeformType = (pkgs.formats.json { }).type;
      };
    };
  };

  config =
    let
      renderer = flavors.${config.flavor};
      rendered = lib.mapAttrs (
        name: server: renderer.renderServer name (normalizeServer server)
      ) config.settings.servers;
      serverConfig = lib.mapAttrs (_: r: r.server) rendered;
    in
    {
      warnings = lib.concatMap (r: r.warnings) (lib.attrValues rendered);
      assertions = lib.concatMap (r: r.assertions) (lib.attrValues rendered);

      configFile =
        let
          extraConfig = lib.removeAttrs config.settings [ "servers" ];
          format = pkgs.formats.${config.format} { };
          generated = format.generate config.fileName (
            lib.recursiveUpdate (lib.setAttrByPath renderer.keys serverConfig) extraConfig
          );
        in
        lib.asserts.checkAssertWarn config.assertions config.warnings generated;
    };
}
