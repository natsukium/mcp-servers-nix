{ fetchFromGitHub }:
rec {
  version = "2.11.0";
  src = fetchFromGitHub {
    owner = "modelcontextprotocol";
    repo = "servers";
    tag = "v${version}";
    hash = "sha256-PyeU1YJvCNX5cElmwOyDljVjqybW5DYjKThS6hdYYR0=";
  };
  # Kept next to src so that nix-update, pointed at this file, updates it too.
  npmDepsHash = "sha256-EzYcU/mqoXf0WCh5/VaikTWxfJ3VjqN+JCTB2gIAKGM=";
}
