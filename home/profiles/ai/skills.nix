{
  lib,
  pkgs,
}:
let
  pins = import ./sources.nix;
  repos = lib.mapAttrs (
    _: pin:
    pkgs.fetchzip {
      name = pin.rev;
      url = "https://codeload.github.com/${pin.repo}/tar.gz/${pin.rev}";
      extension = "tar.gz";
      inherit (pin) hash;
    }
  ) pins;
  group = root: names: lib.genAttrs names (name: "${root}/skills/${name}");
  japanese = pkgs.fetchurl {
    name = "SKILL.md";
    url = "https://gist.githubusercontent.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d/raw/ea7ea5626ef5ac0afc1d38e9c536f3ae6f48ea5d/SKILL.md";
    hash = "sha256-rTUODm9WMP2U2KuYpq7hlAU7AJb9yUTCPicdbfoJ7mg=";
  };
in
{
  # Codex skips a symlinked SKILL.md inside a symlinked skill directory.
  japanese-tech-writing = pkgs.runCommand "japanese-tech-writing" { } ''
    mkdir -p "$out"
    cp ${japanese} "$out/SKILL.md"
  '';
  gh-address-comments = "${repos.openai}/skills/.curated/gh-address-comments";
  gh-fix-ci = "${repos.openai}/skills/.curated/gh-fix-ci";
}
// group repos.anthropics [ "frontend-design" ]
// group repos.vercel-labs [ "web-design-guidelines" ]
// group repos.github [ "gh-stack" ]
// group repos.obra [
  "systematic-debugging"
  "test-driven-development"
  "verification-before-completion"
]
// group "${repos.trailofbits}/plugins/differential-review" [ "differential-review" ]
// group "${repos.hashicorp}/plugins/terraform" [ "terraform-style-guide" ]
// group repos.cloudflare [
  "cloudflare"
  "agents-sdk"
  "cloudflare-email-service"
  "cloudflare-one"
  "cloudflare-one-migrations"
  "durable-objects"
  "sandbox-stable"
  "turnstile-spin"
  "web-perf"
  "workers-best-practices"
  "wrangler"
]
