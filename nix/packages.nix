# The two packages, which share one lock file at the root. Each is analysed and tested as it is published.
{
  committed,
  task,
  pkgs,
  lib,
  ...
}:
let
  mkCheck = pkgs.callPackage ./mk-check.nix { };

  # Nix reads JSON alone.
  lock = pkgs.runCommandLocal "pubspec.lock.json" { nativeBuildInputs = [ pkgs.yq-go ]; } ''
    yq -o=json . ${../pubspec.lock} > "$out"
  '';
in
{
  caffeine = pkgs.callPackage ./caffeine-check.nix { inherit mkCheck; };

  lock-file = committed { "pubspec.lock.json" = lock; };

  lock = task {
    about = "Bring pubspec.lock up to date with the packages";
    tools = [ pkgs.flutter ];
    run = "flutter pub get";
  };
}
# buildFlutterApplication builds for Linux alone.
// lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
  flutter-caffeine = pkgs.callPackage ./flutter-caffeine-check.nix { inherit mkCheck; };
}
