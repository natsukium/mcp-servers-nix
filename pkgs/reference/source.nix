{ fetchFromGitHub }:
rec {
  version = "2.9.0";
  src = fetchFromGitHub {
    owner = "modelcontextprotocol";
    repo = "servers";
    tag = "v${version}";
    hash = "sha256-3P4WN6PTG/rRmLlijoP5uvgKIy6mJ2NYBnIuRxGJkp8=";
  };
  # Kept next to src so that nix-update, pointed at this file, updates it too.
  npmDepsHash = "sha256-+pOyNx6WNRvWxHgvAB7yRByKKTXc+ie51Kfd2S8Eo8A=";
}
