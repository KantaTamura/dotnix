{
  name,
  spec,
  fetchurl,
  stdenvNoCC,
  buildNpmPackage,
  lib,
  jq,
}:
let
  id = spec.id or name;
  hasDeps = spec ? npmDepsHash;
  builder = if hasDeps then buildNpmPackage else stdenvNoCC.mkDerivation;
in
builder (
  {
    name = "paseo-${name}";
    src = fetchurl {
      inherit (spec) url hash;
      name = "${name}.tar.gz";
    };
    nativeBuildInputs = [ jq ];
    unpackPhase = ''
      mkdir source
      tar -xzf "$src" -C source --strip-components=1
      cd source/${spec.subdir or "."}
    '';
    dontConfigure = true;
    dontBuild = true;
    installPhase = ''
      ${lib.optionalString (name == "better-paseo") ''
        # Match Paseo's staging layout so the upstream installer bundles the
        # highlighter and strips development files and node_modules.
        stage="$TMPDIR/plugins/.staging/00000000-0000-0000-0000-000000000000/checkout"
        mkdir -p "$stage"
        cp -R . "$stage/"
        cd "$stage"
        node scripts/build-client.mjs --install
      ''}
      jq -e --arg id ${lib.escapeShellArg id} '.id == $id' paseo-plugin.json
      mkdir -p "$out"
      cp -R . "$out/"
    '';
  }
  // lib.optionalAttrs hasDeps {
    inherit (spec) npmDepsHash;
    npmFlags = [
      "--ignore-scripts"
      "--omit=dev"
    ];
  }
)
