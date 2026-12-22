{
  lib,
  fetchFromGitHub,
  buildNpmPackage,
}:

buildNpmPackage (finalAttrs: {
  pname = "esa-mcp-server";
  version = "0.15.4";

  src = fetchFromGitHub {
    owner = "esaio";
    repo = "esa-mcp-server";
    tag = "v${finalAttrs.version}";
    hash = "sha256-SMxeskE918M9+8WR+Bmz0hcOEwXawLuoYnY/DIJbZCQ=";
  };

  npmDepsHash = "sha256-QIfZsmUCyuHnApOAYUDaD1+t+aDqwDQi3N/p9nyfMwA=";

  meta = {
    description = "Official MCP server for esa.io";
    homepage = "https://github.com/esaio/esa-mcp-server";
    license = lib.licenses.mit;
    maintainers = [ ];
    mainProgram = "esa-mcp-server";
  };
})
