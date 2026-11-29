{ fetchFromGitHub }:
rec {
  version = "2.6.0";
  src = fetchFromGitHub {
    owner = "modelcontextprotocol";
    repo = "servers";
    tag = "v${version}";
    hash = "sha256-fX12VKFA4fdEaUVCnLjgHtPlReTGIoIUZtxE4NNA5uc=";
  };
  # Kept next to src so that nix-update, pointed at this file, updates it too.
  npmDepsHash = "sha256-dALyXyz2Y9ITCal2Za3VjP7VmneXqz44/K6wEXIUq3A=";
}
