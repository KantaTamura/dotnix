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
  ) (builtins.removeAttrs pins [ "japanese" ]);
  group = root: names: lib.genAttrs names (name: "${root}/skills/${name}");
  japanese = pkgs.fetchurl (pins.japanese // { name = "SKILL.md"; });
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
// group repos.anthropics [
  "frontend-design"
  "canvas-design"
  "theme-factory"
]
// group repos.slidev [ "slidev" ]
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
