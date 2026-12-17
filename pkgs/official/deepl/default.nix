{
  lib,
  fetchFromGitHub,
  buildNpmPackage,
}:

buildNpmPackage (finalAttrs: {
  pname = "deepl-mcp-server";
  version = "1.3.16";

  src = fetchFromGitHub {
    owner = "DeepLcom";
    repo = "deepl-mcp-server";
    tag = "v${finalAttrs.version}";
    hash = "sha256-CzkRFNFH/89hPGFJ6GBhDaFgxT7VY3zDdte5U7BAZJo=";
  };

  npmDepsHash = "sha256-Xd2DKUtVmfnwDORoXLH8FK762ATIkK3BqB3wfErux0Q=";

  dontNpmBuild = true;

  meta = {
    description = "MCP server for DeepL translation API";
    homepage = "https://github.com/DeepLcom/deepl-mcp-server";
    license = lib.licenses.mit;
    maintainers = [ ];
    mainProgram = "deepl-mcp-server";
  };
})
