{ fetchFromGitHub }:
rec {
  version = "2.8.0";
  src = fetchFromGitHub {
    owner = "modelcontextprotocol";
    repo = "servers";
    tag = "v${version}";
    hash = "sha256-dlzv0oUpbhUb/tv0fdPgaebfly3kX7gg8V/HLrV7obA=";
  };
  # Kept next to src so that nix-update, pointed at this file, updates it too.
  npmDepsHash = "sha256-F7+71UZFDHVhPnw4UN3LvXHoHDeGNMbyrOzYe1V8Jzc=";
}
