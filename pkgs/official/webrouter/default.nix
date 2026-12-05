{
  lib,
  coreutils,
  emptyDirectory,
  fetchurl,
  python3Packages,
  writeShellScriptBin,
}:
let
  ps = python3Packages;
  nimble-python = ps.buildPythonPackage {
    pname = "nimble-python";
    version = "1.6.0";
    format = "wheel";
    src = fetchurl {
      url = "https://files.pythonhosted.org/packages/af/2d/e95228afc8b64bfa0a5327978a44ae9d57b16f633caef16b7f7aa49a3260/nimble_python-1.6.0-py3-none-any.whl";
      hash = "sha256-sPBwAjLhnUXlndJP10jFsPm9eWUgqoeOOi7yx++CotE=";
    };
    dependencies = with ps; [
      anyio
      distro
      httpx
      pydantic
      sniffio
      typing-extensions
    ];
  };
  tavily-python = ps.buildPythonPackage {
    pname = "tavily-python";
    version = "0.8.5";
    format = "wheel";
    src = fetchurl {
      url = "https://files.pythonhosted.org/packages/2f/c5/fc13567e2a1d3671f51252d44f580bf3ab3c0a6ec90a6553f5c67ba87208/tavily_python-0.8.5-py3-none-any.whl";
      hash = "sha256-+NKID1qmfPPuLrH3yTNupQ3DMeseQGaIORutsBQFmac=";
    };
    dependencies = with ps; [
      requests
      tiktoken
      httpx
    ];
  };
  server = ps.buildPythonApplication {
    pname = "webrouter";
    version = "0.17.0";
    format = "wheel";
    src = fetchurl {
      url = "https://files.pythonhosted.org/packages/94/6a/a97927fe36a566fd3c6ede5afcaab50f9fc09b452d136792885387128813/webrouter-0.17.0-py3-none-any.whl";
      hash = "sha256-AeZGVkLArSQwNCRyDhNWksq/FSeZsy4XYb6pj9zVTrk=";
    };
    dependencies = with ps; [
      httpx
      pydantic
      typing-extensions
      nimble-python
      tavily-python
      mcp
      python-dotenv
    ];
  };
in
(writeShellScriptBin "web-router-mcp" ''
  cd ${emptyDirectory}
  exec ${coreutils}/bin/env -i \
    HOME=${emptyDirectory} \
    WEB_ROUTER_MCP_TOOLS=search,extract \
    WEB_ROUTER_MCP_CWD_ENV=off \
    WEB_ROUTER_MCP_REMEMBERED_ENV=off \
    WEB_ROUTER_MCP_LOAD_ENV=off \
    ${server}/bin/web-router-mcp "$@"
'').overrideAttrs
  (_: {
    meta = {
      description = "Keyless search and selected-source reading for MCP clients";
      homepage = "https://github.com/Nimbleway/webrouter";
      license = lib.licenses.asl20;
      mainProgram = "web-router-mcp";
    };
  })
