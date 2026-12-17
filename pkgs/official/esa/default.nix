{
  lib,
  fetchFromGitHub,
  buildNpmPackage,
}:

buildNpmPackage (finalAttrs: {
  pname = "esa-mcp-server";
  version = "0.15.3";

  src = fetchFromGitHub {
    owner = "esaio";
    repo = "esa-mcp-server";
    tag = "v${finalAttrs.version}";
    hash = "sha256-LUBbu4kFEc53ph1342N6cuuqd3Bshg2XTFGAm/6BsLM=";
  };

  npmDepsHash = "sha256-eiqNejnsIw2aX20/ld7Ff8baeRWbEMsIzuWk5uIt+rI=";

  meta = {
    description = "Official MCP server for esa.io";
    homepage = "https://github.com/esaio/esa-mcp-server";
    license = lib.licenses.mit;
    maintainers = [ ];
    mainProgram = "esa-mcp-server";
  };
})
