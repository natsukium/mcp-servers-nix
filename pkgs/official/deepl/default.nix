{
  lib,
  fetchFromGitHub,
  buildNpmPackage,
}:

buildNpmPackage (finalAttrs: {
  pname = "deepl-mcp-server";
  version = "1.4.0";

  src = fetchFromGitHub {
    owner = "DeepLcom";
    repo = "deepl-mcp-server";
    tag = "v${finalAttrs.version}";
    hash = "sha256-LAxPWyyFo5m6k8bFS/3Gett8F50abK+dYfLCW1cP/HY=";
  };

  npmDepsHash = "sha256-YmqQzrngY0qjJ9pxhY2ca0ZWW8ZKPadw7T5EAoXIwIQ=";

  dontNpmBuild = true;

  meta = {
    description = "MCP server for DeepL translation API";
    homepage = "https://github.com/DeepLcom/deepl-mcp-server";
    license = lib.licenses.mit;
    maintainers = [ ];
    mainProgram = "deepl-mcp-server";
  };
})
