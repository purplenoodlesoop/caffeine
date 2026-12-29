{
  description = "Caffeine — a reactive microstore for Dart and Flutter.";

  inputs.core-flake.url = "github:purplenoodlesoop/core-flake";

  outputs =
    inputs:
    inputs.core-flake.lib.project {
      inherit inputs;
      parts = [
        ./nix/packages.nix
        ./nix/website.nix
      ];
      ci.branch = "master";
    };
}
