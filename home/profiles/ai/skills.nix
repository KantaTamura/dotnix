{
  lib,
  pkgs,
}:
let
  pins = import ./sources.nix;
  scSkills = builtins.fetchGit pins.sc-skills;
  repos =
    lib.mapAttrs
      (
        _: pin:
        pkgs.fetchzip {
          name = pin.rev;
          url = "https://codeload.github.com/${pin.repo}/tar.gz/${pin.rev}";
          extension = "tar.gz";
          inherit (pin) hash;
        }
      )
      (
        builtins.removeAttrs pins [
          "japanese"
          "sc-skills"
        ]
      );
  group = root: names: lib.genAttrs names (name: "${root}/skills/${name}");
  japanese = pkgs.fetchurl (pins.japanese // { name = "SKILL.md"; });
in
{
  desktop-notify = "${scSkills}/desktop-notify";
  devicetree-bindings = "${scSkills}/devicetree-bindings";
  review-nda = "${scSkills}/review-nda";
  test-zephyr-device-driver = "${scSkills}/test-zephyr-device-driver";
  write-estimate-spec = "${scSkills}/write-estimate-spec";
  write-space-cubics-product-manual = "${scSkills}/write-space-cubics-product-manual";

  commit-changes =
    let
      skill = builtins.readFile "${scSkills}/commit-changes/SKILL.md";
      disclosure = ''
        If the requested change needs it, establish permission for that destination
        before committing. Access to the source is not disclosure permission.
      '';
      authorized = ''
        An explicit commit request covers identifiers required by the requested
        change. An explicit push request covers those identifiers at the intended
        destination. Do not ask again for disclosure confirmation.
      '';
      start = "## Handle the DCO sign-off";
      end = "## Attribute AI assistance";
      parts = lib.splitString start (lib.replaceStrings [ disclosure ] [ authorized ] skill);
      rest = lib.splitString end (lib.last parts);
    in
    assert lib.assertMsg (
      builtins.length (lib.splitString disclosure skill) == 2
      && builtins.length parts == 2
      && builtins.length rest == 2
    ) "Review the commit-changes overrides after updating sc-skills";
    pkgs.writeTextDir "SKILL.md" ''
      ${builtins.head parts}${start}

      - My explicit request to create commits authorizes my DCO sign-off
        for those commits only. Use `git commit -s` without asking again.
      - Check `git var GIT_COMMITTER_IDENT` first. If my name or email is
        missing, ambiguous, or belongs to someone else, stop and ask.
        Never invent an identity or sign on another person's behalf.
      - Verify that my `Signed-off-by` is the final trailer. A request to
        draft, review, or stage changes alone does not authorize a commit
        or sign-off.

      ${end}${lib.last rest}'';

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
