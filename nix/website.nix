{ pkgs, lib, ... }:
let
  inherit (lib.fileset) toSource unions;

  root = ../website;
  repo = ../.;

  # The demonstrations are caffeine itself, so they are compiled from the
  # package beside them. The site says which samples do not compile, and that is
  # checked here too.
  bar = pkgs.buildDartApplication {
    pname = "caffeine-bar";
    version = "0.1.0";
    src = toSource {
      root = repo;
      fileset = unions [
        (repo + "/packages/caffeine")
        (root + "/bar")
      ];
    };
    sourceRoot = "source/website/bar";
    pubspecLock = lib.importJSON (root + "/bar/pubspec.lock.json");
    dontDartInstall = true;
    buildPhase = ''
      runHook preBuild
      dart compile js -O2 --no-source-maps -o bar.js bin/bar.dart
      runHook postBuild
    '';
    doCheck = true;
    checkPhase = ''
      runHook preCheck
      export HOME="$TMPDIR"
      dart analyze --fatal-infos .
      for refused in samples/refused/*.dart; do
        if ! { dart analyze "$refused" || true; } | grep -q '^ *error - '; then
          echo "$refused compiles, and the site says it does not" >&2
          exit 1
        fi
      done
      packageRun test
      runHook postCheck
    '';
    installPhase = ''
      cp bar.js "$out"
      mkdir "$pubcache"
    '';
  };

  src = toSource {
    inherit root;
    fileset = unions [
      (root + "/package.json")
      (root + "/package-lock.json")
      (root + "/tsconfig.json")
      (root + "/vite.config.ts")
      (root + "/index.html")
      (root + "/.oxlintrc.json")
      (root + "/.oxfmtrc.json")
      (root + "/src")
      (root + "/plugins")
      (root + "/content")
      (root + "/bar/samples")
    ];
  };

  nodejs = pkgs.nodejs_24;

  website = pkgs.buildNpmPackage {
    pname = "caffeine-website";
    version = "0.1.0";
    inherit src nodejs;
    npmDeps = pkgs.fetchNpmDeps {
      inherit src;
      name = "caffeine-website-npm-deps";
      hash = "sha256-cYrmuIlh76dUtgBseJl/llA6JcLV2I14n5O990xP+9s=";
    };
    npmBuildScript = "build";
    dontNpmInstall = true;
    nativeBuildInputs = lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.patchelf;
    preBuild = ''
      export HOME="$TMPDIR"
      mkdir -p src/gen
      cp ${bar} src/gen/bar.js
    ''
    # The linter for types comes as a program that looks for the loader of an ordinary Linux.
    + lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
      for program in node_modules/@oxlint-tsgolint/*/tsgolint; do
        if patchelf --print-interpreter "$program" >/dev/null 2>&1; then
          chmod u+w "$program"
          patchelf --set-interpreter "$(cat "$NIX_CC/nix-support/dynamic-linker")" "$program"
        fi
      done
    ''
    + ''
      npm run check
      npm run lint
      npm run fmt:check
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -r dist/. "$out/"
      runHook postInstall
    '';
  };
in
{
  flake.packages.website = website;

  tasks.website-dev = {
    description = "Run the website's Vite dev server";
    body = ''
      cd "$(${pkgs.git}/bin/git rev-parse --show-toplevel)/website"
      HOME="$(mktemp -d)"
      export HOME
      mkdir -p src/gen
      install -m 644 ${bar} src/gen/bar.js
      ${nodejs}/bin/npm ci --no-fund --no-audit
      ${nodejs}/bin/npm run dev
    '';
  };
}
