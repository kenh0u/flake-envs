{
  description = "A collection of Nix flake build environments: official toolchain containers via daemonless OCI (bubblewrap) plus fixed-output SDK sources";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }: {
    lib = {
      # Daemonless OCI container environment (formerly nix-build-oci-env)
      buildOCIEnv = { pkgs }: import ./lib/oci { inherit pkgs; };

      # Vanilla Zephyr RTOS environment (formerly nix-build-zephyr-env)
      buildZephyrEnv = { pkgs }: import ./lib/zephyr {
        inherit pkgs;
        buildOCIEnv = self.lib.buildOCIEnv { inherit pkgs; };
      };

      # Nordic nRF Connect SDK environment (formerly nix-build-ncs-env)
      buildNCSEnv = { pkgs }: import ./lib/ncs {
        inherit pkgs;
        buildOCIEnv = self.lib.buildOCIEnv { inherit pkgs; };
      };

      # ESP-IDF environment (formerly nix-build-esp-idf-env)
      buildESPIDFEnv = { pkgs }: import ./lib/esp-idf {
        inherit pkgs;
        buildOCIEnv = self.lib.buildOCIEnv { inherit pkgs; };
      };
    };
  };
}
