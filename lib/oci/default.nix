{ pkgs }:
{ imageName, imageDigest, sha256 }:

let
  image = pkgs.dockerTools.pullImage {
    inherit imageName imageDigest sha256;
  };

  rootfs = pkgs.stdenv.mkDerivation {
    name = "oci-rootfs";
    src = image;
    nativeBuildInputs = [ pkgs.undocker pkgs.gnutar ];
    phases = [ "unpackPhase" "installPhase" ];
    unpackPhase = ''
      undocker $src rootfs.tar
      mkdir -p $out/rootfs
      tar -xf rootfs.tar -C $out/rootfs --no-same-owner --no-same-permissions || true
      mkdir -p $out/rootfs/nix/store
      mkdir -p $out/rootfs/tmp
      mkdir -p $out/rootfs/run
      mkdir -p $out/rootfs/home
    '';
    installPhase = "true";
  };
in
pkgs.writeShellScriptBin "oci-shell" ''
  exec ${pkgs.bubblewrap}/bin/bwrap \
    --bind ${rootfs}/rootfs / \
    --dev-bind /dev /dev \
    --proc /proc \
    --bind /sys /sys \
    --bind /nix/store /nix/store \
    --tmpfs /home \
    --bind "$HOME" "$HOME" \
    --bind "$PWD" "$PWD" \
    --tmpfs /tmp \
    --unshare-all \
    --share-net \
    --ro-bind-try /etc/resolv.conf /etc/resolv.conf \
    --ro-bind-try /etc/ssl/certs /etc/ssl/certs \
    --die-with-parent \
    --chdir "$PWD" \
    --setenv PATH "/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH" \
    --setenv IN_OCI_SHELL "1" \
    "$@"
''
