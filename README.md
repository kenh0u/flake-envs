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
       zephyrHash = "sha256-zufJzxmE6p4U9N2MaTk9m2D3fOZsFTjrZu/QngJCArw=";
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
lib/zephyr/      # Zephyr environment (west source + west wrapper)
lib/ncs/         # NCS environment (west source + west wrapper)
lib/esp-idf/     # ESP-IDF environment (idf.py wrapper)
lib/internal/
  west-source.nix  # shared fixed-output west workspace derivation
  wrap-in-oci.nix  # shared transparent container command wrapper
```

## Changelog

- Consolidated the west-source fixed-output derivation and the container
  command wrapper into `lib/internal/`, shared by Zephyr, NCS, and ESP-IDF.
  This also brings the NCS source derivation up to the same reproducibility
  hygiene as Zephyr: `__pycache__` scrubbing and mtime determinization are
  now applied to both. Verified by full builds (2026-12-07): the NCS hash
  is unchanged by this, and the refactored Zephyr derivation produces a
  bit-identical source tree to the original implementation.
- Note: the Zephyr v4.4.1 source hash shown in the former
  nix-build-zephyr-env README (`sha256-AJaf5zod…`) no longer matches what
  either implementation produces; the current verified hash is
  `sha256-zufJzxmE6p4U9N2MaTk9m2D3fOZsFTjrZu/QngJCArw=` (used in the
  migration example above). Something in the upstream fetch drifted after
  the original pin was recorded.
