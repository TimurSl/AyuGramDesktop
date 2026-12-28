{
  description = "AyuGram Desktop, fork by TimurSl";

  # Has its own flake.lock on purpose: a nixpkgs update on the PC doesn't
  # recompile Telegram. Run `nix flake update` here when the build needs it.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    inherit (nixpkgs) lib;

    # github: URLs come without submodules, so fetch the same commit again
    # with them. Skipped when the flake was already fetched with ?submodules=1.
    src =
      if builtins.pathExists "${self}/Telegram/lib_ui/CMakeLists.txt"
      then self
      else if self ? rev
      then
        builtins.fetchGit {
          url = "https://github.com/TimurSl/AyuGramDesktop";
          inherit (self) rev;
          submodules = true;
          allRefs = true;
          shallow = true;
        }
      else throw "Commit your changes, or build with `nix build 'git+file:.?submodules=1'`.";

    # "AppVersionStr      7.2.9" -> "7.2.9"
    version = lib.last (lib.splitString " " (
      lib.findFirst (lib.hasPrefix "AppVersionStr ") "AppVersionStr 0"
      (lib.splitString "\n" (builtins.readFile ./Telegram/build/version))
    ));

    ayugram-desktop = pkgs.ayugram-desktop.overrideAttrs (old: {
      unwrapped = old.unwrapped.overrideAttrs {inherit src version;};
    });
  in {
    packages.${system} = {
      inherit ayugram-desktop;
      default = ayugram-desktop;
    };

    hydraJobs = {inherit ayugram-desktop;};
  };
}
