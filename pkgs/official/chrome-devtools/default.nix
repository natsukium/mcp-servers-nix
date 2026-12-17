{
  lib,
  stdenvNoCC,
  fetchzip,
  makeBinaryWrapper,
  nodejs-slim,
  versionCheckHook,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "chrome-devtools-mcp";
  version = "1.16.0";

  # Building from source needs devtools-frontend's gclient DEPS (Chromium's
  # build/, buildtools, and CIPD-hosted gn, ninja, node and cpython3), which
  # depot_tools downloads at build time. The npm tarball ships the same
  # GN-built output with every runtime dependency already vendored.
  src = fetchzip {
    url = "https://registry.npmjs.org/chrome-devtools-mcp/-/chrome-devtools-mcp-${finalAttrs.version}.tgz";
    hash = "sha256-VeFe66iwIRPcJLBoTnj6T2Mj4oBHZ/FQT1rMqb4QeYE=";
  };

  nativeBuildInputs = [ makeBinaryWrapper ];

  dontConfigure = true;
  dontBuild = true;

  # No browser is shipped: point the server at one at runtime (the module's
  # `executable` option does this via --executable-path).
  #
  # Opt out of upstream's telemetry by default: usage statistics sent to
  # Google and performance-trace URLs sent to the CrUX API. Both stay
  # overridable (yargs is last-wins), e.g. `--usage-statistics` re-enables it.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/chrome-devtools-mcp
    cp -r . $out/lib/chrome-devtools-mcp

    makeWrapper ${lib.getExe nodejs-slim} $out/bin/chrome-devtools-mcp \
      --add-flags "$out/lib/chrome-devtools-mcp/out/Default/gen/src/bin/chrome-devtools-mcp.js" \
      --add-flags "--no-usage-statistics --no-performance-crux" \
      --set-default CHROME_DEVTOOLS_MCP_NO_UPDATE_CHECKS 1

    makeWrapper ${lib.getExe nodejs-slim} $out/bin/chrome-devtools \
      --add-flags "$out/lib/chrome-devtools-mcp/out/Default/gen/src/bin/chrome-devtools.js"

    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgramArg = "--version";

  meta = {
    description = "Chrome DevTools MCP server for debugging web pages in a live Chrome browser";
    homepage = "https://github.com/ChromeDevTools/chrome-devtools-mcp";
    changelog = "https://github.com/ChromeDevTools/chrome-devtools-mcp/releases/tag/chrome-devtools-mcp-v${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = [ ];
    mainProgram = "chrome-devtools-mcp";
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
  };
})
