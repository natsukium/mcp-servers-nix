{
  lib,
  fetchFromGitHub,
  buildNpmPackage,
}:

buildNpmPackage (finalAttrs: {
  pname = "deepl-mcp-server";
  version = "1.4.1";

  src = fetchFromGitHub {
    owner = "DeepLcom";
    repo = "deepl-mcp-server";
    tag = "v${finalAttrs.version}";
    hash = "sha256-78BKdaIJZ6jRDUfW813WZkV/Q1cAgJl0zAPifeE7FT0=";
  };

  npmDepsHash = "sha256-xeFC9rsL1Pt661c+TtrIsD1wNqaqJ2d1yRAFIdQgCW8=";

  dontNpmBuild = true;

  meta = {
    description = "MCP server for DeepL translation API";
    homepage = "https://github.com/DeepLcom/deepl-mcp-server";
    license = lib.licenses.mit;
    maintainers = [ ];
    mainProgram = "deepl-mcp-server";
  };
})
