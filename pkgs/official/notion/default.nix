{
  lib,
  fetchFromGitHub,
  buildNpmPackage,
}:

buildNpmPackage (finalAttrs: {
  pname = "notion-mcp-server";
  version = "2.7.0";

  src = fetchFromGitHub {
    owner = "makenotion";
    repo = "notion-mcp-server";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ojTxuC5VGOD3lZ01i5PMI6956TStZjs2VhBXE58RVSU=";
  };

  npmDepsHash = "sha256-LbYBizzsr6O8GxfqWOM2ca1+Qg3Zdx0x49dpyv//a0A=";

  meta = {
    description = "Official Notion MCP Server";
    homepage = "https://github.com/makenotion/notion-mcp-server";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ natsukium ];
    mainProgram = "notion-mcp-server";
  };
})
