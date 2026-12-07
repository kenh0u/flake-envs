# flake-envs

A collection of Nix flake build environments. Each environment combines:

- **Daemonless OCI**: the vendor's official toolchain container image, pinned by digest, run through `bubblewrap` — no Docker daemon, no root.
- **Fixed-output SDK sources**: SDK source trees (west workspaces) produced by a fixed-output derivation, pinned by hash.

This repository consolidates the former single-purpose repositories
`nix-build-oci-env`, `nix-build-zephyr-env`, `nix-build-ncs-env`, and
`nix-build-esp-idf-env` into one flake. The per-environment implementations
are carried over unchanged; only their location moved.

## Exports

| Function | Former repo | Purpose |
|---|---|---|
| `lib.buildOCIEnv` | nix-build-oci-env | Any OCI image as a daemonless FHS shell (`oci-shell`) |
| `lib.buildZephyrEnv` | nix-build-zephyr-env | Vanilla Zephyr RTOS (west FOD + `west` wrapper) |
| `lib.buildNCSEnv` | nix-build-ncs-env | Nordic nRF Connect SDK (west FOD + `west` wrapper) |
| `lib.buildESPIDFEnv` | nix-build-esp-idf-env | ESP-IDF (`idf.py` wrapper) |

All functions keep their original signatures: they are first applied to
`{ pkgs }`, then to the environment's own argument set (versions, hashes,
toolchain image pins), exactly as in the former repositories.

## Migration from the nix-build-*-env repositories

Replace the input and the attribute prefix; nothing else changes.

```diff
   inputs = {
     nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
-    nix-build-zephyr-env.url = "github:kenh0u/nix-build-zephyr-env";
+    flake-envs.url = "github:kenh0u/flake-envs";
   };

-  outputs = { self, nixpkgs, nix-build-zephyr-env }: let
+  outputs = { self, nixpkgs, flake-envs }: let
     pkgs = import nixpkgs { system = "x86_64-linux"; };
   in {
-    devShells.x86_64-linux.default = nix-build-zephyr-env.lib.buildZephyrEnv {
+    devShells.x86_64-linux.default = flake-envs.lib.buildZephyrEnv {
       inherit pkgs;
     } {
       zephyrVersion = "v4.4.1";
       zephyrHash = "sha256-AJaf5zod5jhc5p/lkwnjOR2gY2jLfyyDNnwE+6qqLKI=";
       # … remaining arguments unchanged …
     };
   };
```

The same two-line change applies to `buildNCSEnv`, `buildESPIDFEnv`, and
`buildOCIEnv` consumers.

## Layout

```
flake.nix        # lib.buildOCIEnv / buildZephyrEnv / buildNCSEnv / buildESPIDFEnv
lib/oci/         # OCI rootfs + oci-shell (bubblewrap)
lib/zephyr/      # Zephyr west FOD + west wrapper (+ inject-modules.py)
lib/ncs/         # NCS west FOD + west wrapper
lib/esp-idf/     # ESP-IDF idf.py wrapper
```
