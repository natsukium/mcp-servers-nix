{ fetchFromGitHub }:
rec {
  version = "2.10.0";
  src = fetchFromGitHub {
    owner = "modelcontextprotocol";
    repo = "servers";
    tag = "v${version}";
    hash = "sha256-xdsJ3ZchcHDJv9+Cv0s1zWLU00VgXtIPndLUzSJzZTI=";
  };
  # Kept next to src so that nix-update, pointed at this file, updates it too.
  npmDepsHash = "sha256-Nqr7/sal9c1CJJ12Ir7pEsFloSHFmMDqEGnr54Z++EQ=";
}
