{ fetchFromGitHub }:
rec {
  version = "2.7.0";
  src = fetchFromGitHub {
    owner = "modelcontextprotocol";
    repo = "servers";
    tag = "v${version}";
    hash = "sha256-cqwLeXPUvDR/4HMYhJYJG0Ny4kpKKz8G7nJqIGUkPr4=";
  };
  # Kept next to src so that nix-update, pointed at this file, updates it too.
  npmDepsHash = "sha256-OzoW5BLmCaj21oa2HOA3EkEDns3Bm1FWDjilA0pSk2Y=";
}
